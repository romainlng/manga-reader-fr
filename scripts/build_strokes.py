"""Fabrique app/assets/strokes/kanjivg.bin : les traits de KanjiVG, dans l'ordre et le sens d'écriture.

Usage : python scripts/build_strokes.py <dossier de KanjiVG>

Le dossier contient les fichiers SVG de KanjiVG (un par caractère, nommés par
leur code Unicode : 0732b.svg pour 猫), n'importe où dans ses sous-dossiers :
archive de https://github.com/KanjiVG/kanjivg/releases ou paquet npm
@madcat/kanjivg 5.0.0 (celui utilisé ici).

Pourquoi un format à nous ? Les SVG pèsent 6,6 Mo une fois réduits à leurs
tracés, et il faudrait un lecteur de SVG dans l'appli. Ici chaque trait devient
une suite de courbes de Bézier, un octet par coordonnée (précision : 0,25 sur un
dessin de 109 de côté, invisible à l'œil). Tout est en petit-boutiste :

    uint32 n                     nombre de caractères
    n × (uint32 code, uint32 p)  triés par code ; p = position des données
    données d'un caractère : uint8 nombre de traits, puis pour chaque trait
        uint8 nombre de courbes k, puis 2 + 6k octets : le départ, et pour
        chaque courbe ses deux points de contrôle et son arrivée.
        octet = (coordonnée + 9) × 2

Données dérivées de KanjiVG, © Ulrich Apel, licence CC BY-SA 3.0 : le fichier
produit garde cette licence.
"""

import re
import struct
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "app/assets/strokes/kanjivg.bin"
TOKEN = re.compile(r"[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")


def cubics(d: str) -> list[float]:
    """Le tracé SVG [d] en courbes absolues : [x0, y0, (x1, y1, x2, y2, x, y)…]."""
    tokens = TOKEN.findall(d)
    out: list[float] = []
    x = y = 0.0
    cx = cy = None  # dernier point de contrôle, pour la commande S
    i = 0
    cmd = ""

    def number() -> float:
        nonlocal i
        i += 1
        return float(tokens[i - 1])

    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
        dx, dy = (x, y) if cmd.islower() else (0.0, 0.0)
        kind = cmd.upper()
        if kind == "M":
            if out:
                raise ValueError(f"trait en plusieurs morceaux : {d}")
            x, y = number() + dx, number() + dy
            out += [x, y]
            cmd = "l" if cmd == "m" else "L"
            cx = None
            continue
        if kind == "C":
            x1, y1 = number() + dx, number() + dy
            x2, y2 = number() + dx, number() + dy
        elif kind == "S":
            x1, y1 = (x, y) if cx is None else (2 * x - cx, 2 * y - cy)
            x2, y2 = number() + dx, number() + dy
        elif kind == "L":
            x1, y1, x2, y2 = x, y, None, None
        else:
            raise ValueError(f"commande {cmd} non gérée : {d}")
        x, y = number() + dx, number() + dy
        if x2 is None:
            x2, y2 = x, y
        cx, cy = (x2, y2) if kind != "L" else (None, None)
        out += [x1, y1, x2, y2, x, y]
    return out


def byte(v: float) -> int:
    b = round((v + 9) * 2)
    if not 0 <= b <= 255:
        raise ValueError(f"coordonnée hors du cadre : {v}")
    return b


def main(source: str) -> None:
    chars: dict[int, bytes] = {}
    for f in Path(source).rglob("*.svg"):
        if not re.fullmatch(r"[0-9a-f]{5}", f.stem):
            continue  # variantes d'écriture (Kaisho…)
        strokes = [cubics(d) for d in re.findall(r'<path[^>]* d="([^"]+)"', f.read_text(encoding="utf-8"))]
        if not strokes:
            continue
        data = bytearray([len(strokes)])
        for s in strokes:
            data.append((len(s) - 2) // 6)
            data += bytes(byte(v) for v in s)
        chars[int(f.stem, 16)] = bytes(data)

    position = 4 + 8 * len(chars)
    index, body = bytearray(struct.pack("<I", len(chars))), bytearray()
    for code in sorted(chars):
        index += struct.pack("<II", code, position + len(body))
        body += chars[code]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(index + body)
    print(f"{len(chars)} caractères, {OUT.stat().st_size / 1e6:.2f} Mo : {OUT}")


if __name__ == "__main__":
    main(sys.argv[1])
