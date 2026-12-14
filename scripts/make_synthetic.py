"""Fabrique des images de bulles synthétiques à partir de phrases connues.

    python scripts/make_synthetic.py --font C:/Windows/Fonts/YuGothM.ttc

Pour chaque phrase de tests/data/phrases.txt, deux images (texte horizontal et
vertical, comme dans un manga) dans data/eval/synth/, avec à côté un fichier
.txt contenant le texte attendu. eval_ocr.py compare ensuite la lecture de
manga-ocr à ce texte.

Limite : une police d'ordinateur sur fond blanc est bien plus facile qu'une
vraie bulle. Le chiffre obtenu est un plancher ; la vraie mesure se fait sur tes
propres bulles (voir eval_ocr.py).
"""

from __future__ import annotations

import argparse
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

PHRASES = Path("tests/data/phrases.txt")


def load_phrases(path: Path = PHRASES) -> list[str]:
    lines = path.read_text(encoding="utf-8").splitlines()
    return [line.strip() for line in lines if line.strip() and not line.startswith("#")]


# En vertical, ces signes sont tournés d'un quart de tour (ー devient |).
_ROTATED = set("ー…～")


def _draw_char(img: Image.Image, xy: tuple[int, int], ch: str, font) -> None:
    if ch not in _ROTATED:
        ImageDraw.Draw(img).text(xy, ch, font=font, fill=0)
        return
    tile = Image.new("L", (font.size, font.size), 255)
    ImageDraw.Draw(tile).text((0, 0), ch, font=font, fill=0)
    img.paste(tile.rotate(-90), xy)


def render(text: str, font: ImageFont.FreeTypeFont, vertical: bool, rng: random.Random) -> Image.Image:
    size = font.size
    pad = size
    if vertical:
        # Une colonne de 8 caractères maximum, colonnes de droite à gauche.
        cols = [text[i:i + 8] for i in range(0, len(text), 8)]
        w, h = len(cols) * int(size * 1.3) + 2 * pad, 8 * size + 2 * pad
        img = Image.new("L", (w, h), 255)
        for c, col in enumerate(cols):
            x = w - pad - (c + 1) * int(size * 1.3)
            for r, ch in enumerate(col):
                _draw_char(img, (x, pad + r * size), ch, font)
    else:
        w = int(font.getlength(text)) + 2 * pad
        img = Image.new("L", (w, size + 2 * pad), 255)
        ImageDraw.Draw(img).text((pad, pad), text, font=font, fill=0)
    # Un peu de flou et de bruit, pour imiter une photo de page.
    img = img.filter(ImageFilter.GaussianBlur(rng.uniform(0, 0.8)))
    noise = Image.effect_noise(img.size, rng.uniform(5, 20))
    return Image.blend(img, noise, 0.08)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--font", required=True, help="police japonaise .ttf/.ttc")
    ap.add_argument("--out", type=Path, default=Path("data/eval/synth"))
    ap.add_argument("--size", type=int, default=36)
    ap.add_argument("--seed", type=int, default=0)
    args = ap.parse_args()

    rng = random.Random(args.seed)  # même graine -> mêmes images
    font = ImageFont.truetype(args.font, args.size)
    args.out.mkdir(parents=True, exist_ok=True)
    phrases = load_phrases()
    for i, text in enumerate(phrases):
        for vertical in (False, True):
            name = f"{i:03d}_{'v' if vertical else 'h'}"
            render(text, font, vertical, rng).save(args.out / f"{name}.png")
            (args.out / f"{name}.txt").write_text(text, encoding="utf-8")
    print(f"{2 * len(phrases)} images dans {args.out}")


if __name__ == "__main__":
    main()
