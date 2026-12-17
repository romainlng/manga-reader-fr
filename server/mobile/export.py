"""Export ONNX et quantification int8 (utilisé par scripts/export_mobile.py).

Demande torch, onnx, onnxruntime et onnxscript (extra « mobile » du
pyproject). Rien ici ne télécharge de modèle : on reçoit des modèles
transformers déjà chargés, ce qui permet aux tests d'utiliser de tout petits
modèles aux poids aléatoires.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
import torch

from server.mobile.decoders import (
    MarianDecoderStep, MarianEncoder, OcrDecoderStep, OcrEncoder, empty_memory,
)

OPSET = 18


def _export(module, args, path: Path, inputs, outputs, dynamic=None) -> Path:
    """torch -> un seul fichier .onnx (poids compris, pas de fichier .data à côté)."""
    module.eval()
    path.parent.mkdir(parents=True, exist_ok=True)
    with torch.inference_mode():
        torch.onnx.export(
            module, args, str(path), input_names=inputs, output_names=outputs,
            opset_version=OPSET, dynamo=False, dynamic_axes=dynamic,
        )
    return path


def quantize_int8(src: Path, dst: Path) -> Path:
    """Quantification dynamique : les poids des produits matriciels passent de
    float32 (4 octets) à int8 (1 octet), avec une échelle par tenseur.

    « Dynamique » = les activations restent en float et sont quantifiées à la
    volée pendant le calcul : aucune image de calibration n'est nécessaire.
    C'est la méthode la plus simple ; elle sert de BASE DE MESURE (taille,
    vitesse, erreurs) avant d'essayer mieux (distillation, quantification
    statique, int4…).
    """
    from onnxruntime.quantization import QuantType, quantize_dynamic

    quantize_dynamic(
        str(src), str(dst), weight_type=QuantType.QInt8,
        op_types_to_quantize=["MatMul", "Gemm", "Gather"],
        # Ne quantifie que les produits « activation × poids fixes », pas
        # « requête × clé » de l'attention (deux activations).
        extra_options={"MatMulConstBOnly": True},
    )
    return dst


# ---------------------------------------------------------------- manga-ocr


def export_ocr(model, mean, std, out: Path, max_len: int, image_size: int = 224) -> dict:
    """Exporte l'encodeur et le pas de décodeur de manga-ocr. Renvoie les
    dimensions dont l'appli a besoin (écrites dans ocr.json)."""
    dec = model.decoder.config
    layers, heads = dec.num_hidden_layers, dec.num_attention_heads
    head_dim = dec.hidden_size // heads
    enc = OcrEncoder(model, mean, std)
    pixels = torch.rand(1, 3, image_size, image_size)
    _export(enc, (pixels,), out / "ocr_encoder.fp32.onnx", ["pixels"], ["cross_k", "cross_v"])
    with torch.inference_mode():
        cross_k, cross_v = enc(pixels)
    step = OcrDecoderStep(model, max_len)
    self_k, self_v = empty_memory(layers, heads, max_len, head_dim)
    _export(step, (torch.tensor([[2]]), torch.tensor([0]), self_k, self_v, cross_k, cross_v),
            out / "ocr_decoder.fp32.onnx",
            ["token", "pos", "self_k", "self_v", "cross_k", "cross_v"],
            ["next_token", "new_self_k", "new_self_v"])
    return {"layers": layers, "heads": heads, "head_dim": head_dim, "max_len": max_len,
            "image_size": image_size, "encoder_len": int(cross_k.shape[3])}


# ---------------------------------------------------------------- opus-mt


def export_marian(model, out: Path, max_len: int) -> dict:
    """Exporte l'encodeur (longueur de phrase variable) et le pas de décodeur."""
    cfg = model.config
    layers, heads = cfg.decoder_layers, cfg.decoder_attention_heads
    head_dim = cfg.d_model // heads
    enc = MarianEncoder(model)
    ids = torch.tensor([[5, 6, 7, 8, cfg.eos_token_id]])
    _export(enc, (ids,), out / "mt_encoder.fp32.onnx", ["input_ids"], ["cross_k", "cross_v"],
            dynamic={"input_ids": {1: "n"}, "cross_k": {3: "n"}, "cross_v": {3: "n"}})
    with torch.inference_mode():
        cross_k, cross_v = enc(ids)
    step = MarianDecoderStep(model, max_len)
    self_k, self_v = empty_memory(layers, heads, max_len, head_dim)
    start = cfg.decoder_start_token_id
    _export(step, (torch.tensor([[start]]), torch.tensor([0]), self_k, self_v, cross_k, cross_v),
            out / "mt_decoder.fp32.onnx",
            ["token", "pos", "self_k", "self_v", "cross_k", "cross_v"],
            ["next_token", "new_self_k", "new_self_v"],
            dynamic={"cross_k": {3: "n"}, "cross_v": {3: "n"}})
    return {"layers": layers, "heads": heads, "head_dim": head_dim, "max_len": max_len}


# ---------------------------------------------------------------- détecteur


class DetectorWrapper(torch.nn.Module):
    """Page 640 x 640 (valeurs de 0 à 1) -> scores et cadres bruts de RT-DETR.

    La normalisation éventuelle du processeur d'images est faite dans le graphe.
    """

    def __init__(self, model, mean=None, std=None):
        super().__init__()
        self.model = model
        self.normalize = mean is not None
        if self.normalize:
            self.register_buffer("mean", torch.tensor(mean, dtype=torch.float32).view(1, 3, 1, 1))
            self.register_buffer("std", torch.tensor(std, dtype=torch.float32).view(1, 3, 1, 1))

    def forward(self, pixels):
        if self.normalize:
            pixels = (pixels - self.mean) / self.std
        out = self.model(pixel_values=pixels)
        # logits : [1, 300 requêtes, 3 classes] ; pred_boxes : [1, 300, 4] en
        # (centre x, centre y, largeur, hauteur), fractions de l'image.
        return out.logits, out.pred_boxes


def export_detector(model, out: Path, size: int, mean=None, std=None) -> dict:
    wrapper = DetectorWrapper(model, mean, std)
    _export(wrapper, (torch.rand(1, 3, size, size),), out / "detector.fp32.onnx",
            ["pixels"], ["logits", "boxes"])
    return {"size": size}


# ---------------------------------------------------------------- boucle ONNX Runtime


def ort_greedy(encoder_sess, decoder_sess, encoder_input: dict, start: int, eos: int,
               info: dict) -> list[int]:
    """La même boucle que l'appli Dart, avec ONNX Runtime en Python."""
    cross_k, cross_v = encoder_sess.run(None, encoder_input)
    shape = (info["layers"], 1, info["heads"], info["max_len"], info["head_dim"])
    self_k = np.zeros(shape, np.float32)
    self_v = np.zeros(shape, np.float32)
    token, out = start, []
    for pos in range(info["max_len"]):
        nxt, self_k, self_v = decoder_sess.run(None, {
            "token": np.array([[token]], np.int64), "pos": np.array([pos], np.int64),
            "self_k": self_k, "self_v": self_v, "cross_k": cross_k, "cross_v": cross_v,
        })
        token = int(nxt[0])
        if token == eos:
            break
        out.append(token)
    return out
