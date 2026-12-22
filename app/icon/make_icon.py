"""Génère l'icône de Yonde et toutes ses tailles Android.

Un seul trait rose sur le bleu de l'appli, d'après un croquis de Romain : la
boucle et la barre de よ (よんで, « lis ! ») fondues dans la forme arrondie de
l'anneau de révision. Le même tracé est dans lib/ui/logo.dart.

Usage (depuis app/) :  python icon/make_icon.py [--preview DOSSIER]
Dépendance : Pillow. Tout est dessiné à 4x puis réduit (anti-crénelage).
"""

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw

APP = Path(__file__).resolve().parent.parent
RES = APP / "android/app/src/main/res"

WHITE = (255, 255, 255)
BG = (168, 221, 245)  # Pastel.sky
# Léger dégradé, du haut à droite (clair) au bas à gauche (vif).
LIGHT = (255, 194, 214)
DEEP = (255, 122, 168)

SS = 4  # sur-échantillonnage

# Le tracé : un départ, puis des courbes de Bézier (2 points de contrôle, arrivée).
BODY = [
    (27, 60),
    ((27, 46), (20, 34), (22, 18)),
    ((24, 2), (41, -2), (47, 14)),
    ((51, 26), (48, 38), (62, 41)),
    ((73, 43), (84, 41), (93, 51)),
    ((105, 65), (94, 84), (72, 86)),
    ((50, 88), (42, 72), (30, 62)),
    ((20, 54), (-5, 50), (-5, 69)),
    ((-5, 80), (4, 86), (12, 84)),
    ((23, 81), (27, 72), (27, 60)),
]
BAR = [(48, 18), ((59, 21), (70, 16), (80, 3))]
WIDTH = 14.4  # épaisseur du trait, dans la même unité


def curve(path, n=60):
    """Les points du tracé [path]."""
    p0 = path[0]
    pts = [p0]
    for a, b, c in path[1:]:
        for i in range(1, n + 1):
            t = i / n
            m = 1 - t
            pts.append(tuple(m**3 * p0[k] + 3 * m * m * t * a[k] + 3 * m * t * t * b[k] + t**3 * c[k] for k in (0, 1)))
        p0 = c
    return pts


def stroke(d, pts, width, fill):
    """Trait épais à bouts ronds : un disque tous les petits pas (les
    raccords de ImageDraw.line laissent des fentes dans les courbes)."""
    r = width / 2
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / (width * 0.06)))
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def gradient(size, span):
    """Le dégradé en diagonale, étalé sur la partie centrale [span] de l'image."""
    n = 256  # calculé en petit puis agrandi : un dégradé n'a pas de détail
    img = Image.new("RGB", (n, n))
    for y in range(n):
        for x in range(n):
            t = 0.5 + ((y - x) / n) / (2 * span)
            t = min(1, max(0, t))
            img.putpixel((x, y), tuple(round(a + (b - a) * t) for a, b in zip(LIGHT, DEEP)))
    return img.resize((size, size), Image.BICUBIC)


def draw_foreground(size, span=46, mono=False):
    """Le symbole, centré, large de [span] sur 108 (zone sûre de l'icône
    adaptative : Android peut couper tout ce qui dépasse le centre 72/108)."""
    S = size * SS
    shape = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(shape)
    lines = [curve(BODY), curve(BAR)]
    xs, ys = zip(*(p for line in lines for p in line))
    k = S / 108 * span / (max(xs) - min(xs))
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    for line in lines:
        pts = [(S / 2 + (x - cx) * k, S / 2 + (y - cy) * k) for x, y in line]
        stroke(d, pts, WIDTH * k, 255)
    img = Image.new("RGB", (S, S), WHITE) if mono else gradient(S, span / 108)
    img.putalpha(shape)
    return img.resize((size, size), Image.LANCZOS)


def draw_background(size):
    return Image.new("RGB", (size, size), BG)


def legacy(size):
    """Icône classique (avant Android 8) : fond + symbole, coins arrondis."""
    big = 432
    bg = draw_background(big).convert("RGBA")
    bg.alpha_composite(draw_foreground(big, span=66))
    mask = Image.new("L", (big * SS, big * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big * SS - 1, big * SS - 1], radius=big * SS * 0.22, fill=255)
    bg.putalpha(mask.resize((big, big), Image.LANCZOS))
    return bg.resize((size, size), Image.LANCZOS)


DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="écrit seulement un aperçu 512 px dans ce dossier")
    args = ap.parse_args()
    if args.preview:
        legacy(512).save(Path(args.preview) / "icone-512.png")
        return
    for name, k in DENSITIES.items():
        out = RES / f"mipmap-{name}"
        n = round(108 * k)
        draw_foreground(n).save(out / "ic_launcher_foreground.png")
        draw_background(n).save(out / "ic_launcher_background.png")
        draw_foreground(n, mono=True).save(out / "ic_launcher_monochrome.png")
        legacy(round(48 * k)).save(out / "ic_launcher.png")
    legacy(512).save(APP / "icon/icone-512.png")


if __name__ == "__main__":
    main()
