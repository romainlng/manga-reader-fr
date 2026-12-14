"""Mesure le taux d'erreur par caractère (CER) de manga-ocr.

    python scripts/eval_ocr.py data/eval/synth
    python scripts/eval_ocr.py data/eval/mes_bulles

Le dossier contient des paires image + texte attendu : 001.png et 001.txt.
Pour tes propres bulles : recadre une bulle par image (capture d'écran de ton
manga numérique, ou photo de ton manga papier), tape son texte dans le .txt.
Ce dossier reste sur ton PC (data/ n'est pas versionné).

Affiche le CER, le taux de bulles lues sans aucune faute, le temps moyen par
bulle et les 5 pires bulles.
"""

from __future__ import annotations

import argparse
import sys
import time
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # pour « import server »

from server.metrics import cer, levenshtein  # noqa: E402
from server.ocr import load_manga_ocr  # noqa: E402

IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp"}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("folder", type=Path)
    ap.add_argument("--cpu", action="store_true", help="forcer le processeur (pas de GPU)")
    args = ap.parse_args()

    pairs = sorted(
        (p, p.with_suffix(".txt")) for p in args.folder.iterdir()
        if p.suffix.lower() in IMAGE_EXT and p.with_suffix(".txt").exists()
    )
    if not pairs:
        sys.exit(f"Aucune paire image + .txt dans {args.folder}")

    # manga-ocr normalise sa sortie (… -> ．．．, lettres latines en pleine
    # chasse) : on applique la même normalisation au texte attendu.
    from manga_ocr.ocr import post_process

    ocr = load_manga_ocr(force_cpu=args.cpu)
    preds, refs, times = [], [], []
    for img_path, txt_path in pairs:
        ref = post_process(txt_path.read_text(encoding="utf-8"))
        t0 = time.perf_counter()
        preds.append(ocr(Image.open(img_path)))
        times.append(time.perf_counter() - t0)
        refs.append(ref)

    exact = sum(p == r for p, r in zip(preds, refs)) / len(refs)
    print(f"{len(refs)} bulles, {sum(map(len, refs))} caractères")
    print(f"CER            : {cer(preds, refs):.2%}")
    print(f"Bulles exactes : {exact:.0%}")
    print(f"Temps moyen    : {1000 * sum(times) / len(times):.0f} ms par bulle")
    worst = sorted(zip(pairs, preds, refs), key=lambda t: -levenshtein(t[1], t[2]))[:5]
    print("\nPires bulles (attendu -> lu) :")
    for (img_path, _), p, r in worst:
        if p != r:
            print(f"  {img_path.name}: {r} -> {p}")


if __name__ == "__main__":
    main()
