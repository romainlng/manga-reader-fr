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
from server.mobile.reference import beam_search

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


# ---------------------------------------------------------------- pas de décodeur

STEP_INPUTS = ["token", "pos", "beam_idx", "self_k", "self_v", "cross_k", "cross_v"]
STEP_OUTPUTS = ["top_logp", "top_ids", "new_self_k", "new_self_v"]


def _export_step(step, layers, heads, head_dim, max_len, start, cross_k, cross_v, path,
                 cross_dynamic) -> Path:
    """Exporte un pas de décodeur avec un nombre de phrases variable :
    B (phrases de ce pas) et P (phrases du pas d'avant, 1 au premier pas).
    On trace avec B = 2 et P = 1 pour que ces tailles ne soient pas figées."""
    self_k, self_v = empty_memory(layers, heads, max_len, head_dim)
    args = (torch.tensor([[start], [start]]), torch.tensor([0]), torch.tensor([0, 0]),
            self_k, self_v, cross_k, cross_v)
    dynamic = {"token": {0: "b"}, "beam_idx": {0: "b"}, "self_k": {1: "p"},
               "self_v": {1: "p"}, "top_logp": {0: "b"}, "top_ids": {0: "b"},
               "new_self_k": {1: "b"}, "new_self_v": {1: "b"}, **cross_dynamic}
    return _export(step, args, path, STEP_INPUTS, STEP_OUTPUTS, dynamic=dynamic)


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
    _export_step(step, layers, heads, head_dim, max_len, 2, cross_k, cross_v,
                 out / "ocr_decoder.fp32.onnx", cross_dynamic={})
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
    _export_step(step, layers, heads, head_dim, max_len, cfg.decoder_start_token_id,
                 cross_k, cross_v, out / "mt_decoder.fp32.onnx",
                 cross_dynamic={"cross_k": {3: "n"}, "cross_v": {3: "n"}})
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


def ort_generate(encoder_sess, decoder_sess, encoder_input: dict, start: int, eos: int,
                 info: dict, search: dict) -> list[int]:
    """La même boucle que l'appli Dart (recherche en faisceau), avec ONNX
    Runtime en Python."""
    cross_k, cross_v = encoder_sess.run(None, encoder_input)
    shape = (info["layers"], 1, info["heads"], info["max_len"], info["head_dim"])
    memory = [np.zeros(shape, np.float32), np.zeros(shape, np.float32)]

    def run(tokens, pos, beam_idx):
        logp, ids, memory[0], memory[1] = decoder_sess.run(None, {
            "token": np.array([[t] for t in tokens], np.int64),
            "pos": np.array([pos], np.int64), "beam_idx": np.array(beam_idx, np.int64),
            "self_k": memory[0], "self_v": memory[1], "cross_k": cross_k, "cross_v": cross_v,
        })
        return logp.tolist(), ids.tolist()

    return beam_search(run, start, eos, info["max_len"], search)


def search_settings(model, **overrides) -> dict:
    """Réglages de recherche de model.generate (generation_config du modèle,
    plus ceux que l'appel ajoute), écrits dans ocr.json / mt.json pour que
    l'appli cherche exactement comme l'original."""
    g = model.generation_config
    out = {
        "num_beams": g.num_beams or 1,
        "no_repeat_ngram_size": g.no_repeat_ngram_size or 0,
        "length_penalty": float(g.length_penalty if g.length_penalty is not None else 1.0),
        "early_stopping": g.early_stopping is True,
        "max_length": g.max_length,
        "forced_eos": g.forced_eos_token_id is not None,
    }
    out.update(overrides)
    return out
