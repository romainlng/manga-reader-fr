"""Génère l'icône de Yonde (style v9) et toutes ses tailles Android.

Style v9 : papier à petits carreaux, une bulle au trait d'encre fin et à
peine irrégulier, あ en M PLUS Rounded 1c, et le petit trait de couleur sous
le titre (comme sous les titres des onglets de l'appli).

Usage (depuis app/) :  python icon/make_icon.py [--preview DOSSIER] [--bg SKY --accent PINK]
Dépendance : Pillow. Tout est dessiné à 4x puis réduit (anti-crénelage).
"""

import argparse
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

APP = Path(__file__).resolve().parent.parent
FONT = APP / "assets/fonts/MPLUSRounded1c-ExtraBold.ttf"
RES = APP / "android/app/src/main/res"

INK = (42, 42, 53)
PAPER = (255, 253, 246)
GRID = (46, 58, 89, 26)  # carreaux du fond, très pâles
PINK = (255, 179, 204)
YELLOW = (255, 229, 143)
SKY = (168, 221, 245)
WHITE = (255, 255, 255)

# Fond et accent retenus (piste « papier »).
BG = SKY
ACCENT = PINK

SS = 4  # sur-échantillonnage


def bubble_points(cx, cy, rx, ry, seed=7, n=48, wobble=0.025):
    """Ellipse à peine bosselée (comme sketchEllipse dans cartoon.dart)."""
    r = random.Random(seed)
    ph = r.random() * 2 * math.pi
    pts = []
    for i in range(n):
        a = i * 2 * math.pi / n
        s = 1 + wobble * math.sin(2 * a + ph) + wobble * 0.6 * math.sin(3 * a + ph * 1.7)
        pts.append((cx + rx * s * math.cos(a), cy + ry * s * math.sin(a)))
    return pts


def with_tail(pts, cx, cy, tip):
    """Insère une queue de bulle (vers [tip]) entre les deux points les plus
    proches de la direction de la pointe."""
    ang = math.atan2(tip[1] - cy, tip[0] - cx)
    n = len(pts)
    best = min(range(n), key=lambda i: abs(math.atan2(pts[i][1] - cy, pts[i][0] - cx) - ang))
    a, b = (best - 2) % n, (best + 2) % n
    out = []
    i = b
    while True:  # de b à a en faisant le tour, sans les points du milieu
        out.append(pts[i])
        if i == a:
            break
        i = (i + 1) % n
    out.append(tip)
    return out


def draw_foreground(size, scale=0.78, mono=False):
    """La bulle et あ, centrées, réduites à [scale] (zone sûre de l'icône
    adaptative : le centre 66/108 est toujours visible)."""
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    u = S / 108 * scale  # une unité de la grille 108 x 108
    cx, cy = S / 2, S / 2 - 3 * u
    pts = bubble_points(cx, cy, 33 * u, 27 * u)
    tip = (cx - 24 * u, cy + 33 * u)
    shape = with_tail(pts, cx, cy, tip)
    line = WHITE if mono else INK
    fill = (0, 0, 0, 0) if mono else WHITE
    d.polygon(shape, fill=fill)
    d.line(shape + [shape[0]], fill=line, width=round(2.5 * u), joint="curve")
    # あ
    font = ImageFont.truetype(str(FONT), round(34 * u))
    d.text((cx, cy - 2 * u), "あ", font=font, fill=line, anchor="mm")
    # Le petit trait de couleur sous le signe (signature des titres v9).
    if not mono:
        y = cy + 17 * u
        d.rounded_rectangle([cx - 10 * u, y - 1.9 * u, cx + 10 * u, y + 1.9 * u], radius=1.9 * u, fill=ACCENT)
    return img.resize((size, size), Image.LANCZOS)


def draw_background(size):
    S = size * SS
    img = Image.new("RGBA", (S, S), BG + (255,))
    grid = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    g = ImageDraw.Draw(grid)
    step = S / 18  # 6 unités sur 108
    for i in range(1, 18):
        x = round(i * step)
        g.line([(x, 0), (x, S)], fill=GRID, width=max(1, SS))
        g.line([(0, x), (S, x)], fill=GRID, width=max(1, SS))
    img.alpha_composite(grid)
    return img.resize((size, size), Image.LANCZOS).convert("RGB")


def legacy(size):
    """Icône classique (avant Android 8) : fond + bulle, coins arrondis."""
    big = 432
    bg = draw_background(big).convert("RGBA")
    bg.alpha_composite(draw_foreground(big, scale=0.95))
    mask = Image.new("L", (big * SS, big * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big * SS - 1, big * SS - 1], radius=big * SS * 0.22, fill=255)
    bg.putalpha(mask.resize((big, big), Image.LANCZOS))
    return bg.resize((size, size), Image.LANCZOS)


DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="écrit seulement un aperçu 512 px dans ce dossier")
    ap.add_argument("--bg", help="couleur du fond, pour essayer : PAPER, SKY, PINK, YELLOW")
    ap.add_argument("--accent", help="couleur du petit trait : PINK, YELLOW, SKY")
    args = ap.parse_args()
    global BG, ACCENT
    if args.bg:
        BG = globals()[args.bg]
    if args.accent:
        ACCENT = globals()[args.accent]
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
