"""Mesure la détection des bulles sur TES pages (jamais versionnées).

Deux étapes, sans logiciel d'annotation :

1) Dessiner les cadres trouvés et mesurer le temps :

       python scripts/eval_detect.py draw data\\pages

   Le dossier peut contenir des photos (.jpg, .png…) et des PDF (scans de
   tomes numériques achetés) : chaque page de PDF est traitée comme une image.
   Options pour les PDF : --debut 5 (sauter la couverture et le sommaire),
   --pages 20 (nombre de pages gardées par PDF).

   Pour chaque page, écrit dans data\\eval\\detect\\ une copie avec les cadres
   numérotés dans l'ordre de lecture, et un fichier comptes.csv.

2) Ouvrir chaque image, remplir deux colonnes de comptes.csv, puis :

       python scripts/eval_detect.py score data\\eval\\detect\\comptes.csv

   - « correctes » : cadres qui entourent un texte entier, et un seul ;
   - « manquees »  : textes (bulles ou narration) sans cadre.
   On ignore les onomatopées dessinées et les furigana seuls.

Chiffres affichés :
   précision = correctes / détectées   (les cadres trouvés sont-ils bons ?)
   rappel    = correctes / (correctes + manquées)   (a-t-on tout trouvé ?)
"""

from __future__ import annotations

import argparse
import csv
import statistics
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # pour « import server »
from server.bubbles import load_detector, postprocess  # noqa: E402

IMAGE_EXT = {".jpg", ".jpeg", ".png", ".webp"}
PDF_DPI = 150  # résolution de rendu des PDF : une page fait ~1300 px de haut


def iter_pages(folder: Path, start: int = 1, count: int = 20):
    """Donne (nom, image) pour chaque photo du dossier et chaque page de PDF.

    Pour un PDF, on garde `count` pages à partir de la page `start` (comptée
    à partir de 1), pour éviter couverture, sommaire et pages de pub.
    """
    for path in sorted(folder.iterdir()):
        suffix = path.suffix.lower()
        if suffix in IMAGE_EXT:
            yield path.name, ImageOps.exif_transpose(Image.open(path)).convert("RGB")
        elif suffix == ".pdf":
            import pypdfium2 as pdfium  # lit les PDF sans logiciel externe (Apache-2.0 / BSD-3)

            pdf = pdfium.PdfDocument(path)
            for i in range(start - 1, min(len(pdf), start - 1 + count)):
                image = pdf[i].render(scale=PDF_DPI / 72).to_pil().convert("RGB")
                yield f"{path.stem}_p{i + 1:03d}.png", image
            pdf.close()


def draw(folder: Path, out: Path, start: int = 1, count: int = 20) -> None:
    out.mkdir(parents=True, exist_ok=True)
    detector = load_detector()
    font = ImageFont.load_default(size=40)
    rows, times = [], []
    for name, img in iter_pages(folder, start, count):
        t0 = time.perf_counter()
        boxes = postprocess(detector(img), img.width, img.height)
        times.append(1000 * (time.perf_counter() - t0))
        pen = ImageDraw.Draw(img)
        for i, b in enumerate(boxes, start=1):
            color = "red" if b.kind == "text_bubble" else "blue"
            pen.rectangle((b.x0, b.y0, b.x1, b.y1), outline=color, width=5)
            pen.text((b.x0 + 4, b.y0 + 2), str(i), fill=color, font=font)
        img.save(out / f"{Path(name).stem}_cadres.jpg", quality=85)
        rows.append({"image": name, "detectees": len(boxes), "correctes": "", "manquees": ""})
        print(f"{name} : {len(boxes)} cadres, {times[-1]:.0f} ms")

    with open(out / "comptes.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["image", "detectees", "correctes", "manquees"])
        w.writeheader()
        w.writerows(rows)
    # La 1re image paie le « préchauffage » du modèle : on l'écarte si possible.
    t = times[1:] or times
    print(f"\n{len(rows)} images. Temps de détection : médiane {statistics.median(t):.0f} ms")
    print(f"Remplis {out / 'comptes.csv'}, puis lance la commande « score ».")


def score(path: Path) -> None:
    detected = correct = missed = 0
    with open(path, encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if not row["correctes"].strip():
                print(f"{row['image']} : pas encore rempli, ignoré")
                continue
            if int(row["correctes"]) > int(row["detectees"]):
                sys.exit(f"{row['image']} : plus de cadres corrects que de cadres détectés ?")
            detected += int(row["detectees"])
            correct += int(row["correctes"])
            missed += int(row["manquees"] or 0)
    if detected == 0:
        print("Aucune ligne remplie.")
        return
    print(f"Précision : {correct / detected:.1%}  ({correct}/{detected} cadres justes)")
    print(f"Rappel    : {correct / (correct + missed):.1%}  ({correct}/{correct + missed} textes trouvés)")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    d = sub.add_parser("draw", help="dessine les cadres et mesure le temps")
    d.add_argument("folder", type=Path)
    d.add_argument("--out", type=Path, default=Path("data/eval/detect"))
    d.add_argument("--debut", type=int, default=1, help="PDF : 1re page gardée (défaut 1)")
    d.add_argument("--pages", type=int, default=20, help="PDF : pages gardées par fichier (défaut 20)")
    s = sub.add_parser("score", help="calcule précision et rappel depuis comptes.csv")
    s.add_argument("csv", type=Path)
    args = ap.parse_args()
    if args.cmd == "draw":
        draw(args.folder, args.out, args.debut, args.pages)
    else:
        score(args.csv)


if __name__ == "__main__":
    main()
