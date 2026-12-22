"""Génère l'icône de Yonde et toutes ses tailles Android.

L'anneau de révision de l'appli, aux trois quarts plein (idée de Romain), et
よ, la première lettre de よんで (« lis ! »).

Usage (depuis app/) :  python icon/make_icon.py [--preview DOSSIER] 
Dépendance : Pillow. Tout est dessiné à 4x puis réduit (anti-crénelage).
"""

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

APP = Path(__file__).resolve().parent.parent
FONT = APP / "assets/fonts/MPLUSRounded1c-ExtraBold.ttf"
RES = APP / "android/app/src/main/res"

INK = (42, 42, 53)
WHITE = (255, 255, 255)
BG = (168, 221, 245)  # Pastel.sky
ACCENT = (255, 150, 185)  # le rose de l'appli, un peu plus vif pour un petit format
SHADE = (61, 155, 209)
PROGRESS = 0.72  # part de l'anneau déjà remplie

SS = 4  # sur-échantillonnage


def blob_points(cx, cy, r, until=1.0, n=240):
    """La forme de l'anneau de révision (même formule que blobPath dans
    lib/ui/blob_ring.dart), depuis le haut, jusqu'à la fraction [until]."""
    pts = []
    for i in range(int(n * until) + 1):
        a = -math.pi / 2 + 2 * math.pi * i / n
        k = 0.9 + 0.09 * math.sin(2 * a + 0.6) + 0.07 * math.sin(3 * a + 2.1) + 0.03 * math.sin(5 * a)
        pts.append((cx + r * k * math.cos(a), cy + r * k * math.sin(a)))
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


def draw_foreground(size, scale=0.65, mono=False):
    """L'anneau et よ, centrés, réduits à [scale] (zone sûre de l'icône
    adaptative : Android peut couper tout ce qui dépasse le centre 72/108)."""
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    u = S / 108 * scale  # une unité de la grille 108 x 108
    c = S / 2
    ring = blob_points(c, c, 38 * u)
    done = blob_points(c, c, 38 * u, until=PROGRESS)
    clear = (0, 0, 0, 0)
    line = WHITE if mono else INK
    d.polygon(ring, fill=clear if mono else WHITE)
    stroke(d, ring, 13 * u, line)
    stroke(d, ring, 8.6 * u, clear if mono else WHITE)
    stroke(d, done, 8.6 * u, line if mono else ACCENT)
    # よ, imprimé comme les kanji de la collection : couleur décalée, puis encre.
    font = ImageFont.truetype(str(FONT), round(37 * u))
    x, y = c + u, c - u
    if not mono:
        d.text((x + 2 * u, y + 1.7 * u), "よ", font=font, fill=SHADE, anchor="mm")
    d.text((x, y), "よ", font=font, fill=line, anchor="mm")
    return img.resize((size, size), Image.LANCZOS)


def draw_background(size):
    return Image.new("RGB", (size, size), BG)


def legacy(size):
    """Icône classique (avant Android 8) : fond + anneau, coins arrondis."""
    big = 432
    bg = draw_background(big).convert("RGBA")
    bg.alpha_composite(draw_foreground(big, scale=0.94))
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
