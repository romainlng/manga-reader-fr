"""Explorer l'encodeur ViT de manga-ocr : ta porte d'entrée pour expérimenter.

    python scripts/vit_inspect.py                       # architecture et tailles
    python scripts/vit_inspect.py data/eval/synth/005_v.png   # + cartes d'attention

Avec une image, écrit dans data/eval/vit/ :
- cls_attention.png : où regarde le jeton [CLS] de la dernière couche du ViT
  (moyenne des têtes), superposé à l'image vue par le modèle (224 x 224) ;
- char_XX_<c>.png : pour chaque caractère écrit par le décodeur, sur quels
  carrés de l'image porte son attention croisée (moyenne des couches et têtes).
  C'est la façon la plus parlante de voir « le modèle lit la colonne de droite
  d'abord ».
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import torch
from PIL import Image

MODEL = "kha-white/manga-ocr-base"
OUT = Path("data/eval/vit")


def heatmap(weights: torch.Tensor, grid: int, base: Image.Image) -> Image.Image:
    """Transforme un vecteur d'attention (grid*grid carrés) en image superposée."""
    w = weights.reshape(grid, grid)
    w = (w - w.min()) / (w.max() - w.min() + 1e-8)
    heat = Image.fromarray((w.numpy() * 255).astype("uint8"), mode="L")
    heat = heat.resize(base.size, Image.NEAREST)  # un carré = 16 x 16 pixels
    red = Image.merge("RGB", (heat, Image.new("L", base.size, 0), Image.new("L", base.size, 0)))
    return Image.blend(base.convert("RGB"), red, 0.5)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("image", type=Path, nargs="?")
    args = ap.parse_args()

    from manga_ocr.ocr import MangaOcrModel, post_process
    from transformers import AutoTokenizer, ViTImageProcessor

    # « eager » : calcul de l'attention pas à pas, seul mode qui renvoie les poids.
    model = MangaOcrModel.from_pretrained(MODEL, attn_implementation="eager").eval()
    enc = model.config.encoder
    grid = enc.image_size // enc.patch_size
    n_enc = sum(p.numel() for p in model.encoder.parameters())
    n_dec = sum(p.numel() for p in model.decoder.parameters())
    print(f"Encodeur : {enc.model_type}, image {enc.image_size}x{enc.image_size}, "
          f"carrés {enc.patch_size}x{enc.patch_size} -> {grid}x{grid} = {grid * grid} jetons")
    print(f"           {enc.num_hidden_layers} couches, {enc.num_attention_heads} têtes, "
          f"vecteurs de taille {enc.hidden_size}, {n_enc / 1e6:.1f} M paramètres")
    dec = model.config.decoder
    print(f"Décodeur : {dec.model_type}, {dec.num_hidden_layers} couches, "
          f"vocabulaire {dec.vocab_size} caractères, {n_dec / 1e6:.1f} M paramètres")
    if args.image is None:
        return

    processor = ViTImageProcessor.from_pretrained(MODEL)
    tokenizer = AutoTokenizer.from_pretrained(MODEL, tokenizer_type="bert-japanese")
    img = Image.open(args.image).convert("L").convert("RGB")
    pixels = processor(img, return_tensors="pt").pixel_values
    seen = img.resize((enc.image_size, enc.image_size))  # ce que « voit » le ViT

    OUT.mkdir(parents=True, exist_ok=True)
    with torch.no_grad():
        out = model.encoder(pixel_values=pixels, output_attentions=True)
        last = out.attentions[-1][0]  # (têtes, jetons, jetons)
        extra = last.shape[-1] - grid * grid  # [CLS] (+ jeton de distillation pour DeiT)
        heatmap(last[:, 0, extra:].mean(0), grid, seen).save(OUT / "cls_attention.png")

        gen = model.generate(pixels, max_length=300, output_attentions=True,
                             return_dict_in_generate=True)
    ids = gen.sequences[0, 1:]  # sans le jeton de début
    for step, tok in enumerate(ids):
        char = tokenizer.decode([tok], skip_special_tokens=True).strip()
        if not char or step >= len(gen.cross_attentions):
            continue
        # cross_attentions[step] : une entrée par couche, (1, têtes, 1, jetons)
        att = torch.stack([layer[0, :, -1, extra:] for layer in gen.cross_attentions[step]])
        heatmap(att.mean((0, 1)), grid, seen).save(OUT / f"char_{step:02d}_{char}.png")
    text = post_process(tokenizer.decode(gen.sequences[0], skip_special_tokens=True))
    print(f"Lu : {text}\nCartes d'attention dans {OUT}/")


if __name__ == "__main__":
    sys.exit(main())
