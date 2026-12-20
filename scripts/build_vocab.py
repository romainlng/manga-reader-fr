"""Construit la liste de vocabulaire de base du cours de grammaire.

Quels mots ? Les listes JLPT N5 et N4 de Jonathan Waller (tanos.co.uk, licence
CC BY), dans la version CSV du dépôt elzup/jlpt-word-list (environ 1 380 mots).

Dans quel ordre ? Du plus courant au moins courant, selon wordfreq (sous-titres,
Wikipédia, web ; données figées en 2021, licence CC BY-SA 4.0). La fréquence
d'un mot est donnée en « Zipf » : 7 = très courant (です), 3 = rare. On mesure
l'écriture de la liste (食べる). Mesurer aussi la lecture fausserait les mots
courts : la lecture は de 歯 (dent) compterait toutes les particules は. Les
mots surtout écrits en kana (居る = いる) sont donc un peu sous-estimés.

Sortie : course/vocab_n5n4.tsv (versionné). Ce fichier mêle des données
CC BY et CC BY-SA : il est donc sous CC BY-SA 4.0 (voir course/LICENCE.md),
à part du code MIT, comme le dictionnaire JMdict.

Usage (depuis la racine du dépôt) :
    pip install "wordfreq[cjk]"
    python scripts/build_vocab.py
"""

from __future__ import annotations

import csv
import io
import sys
import urllib.request
from pathlib import Path

SOURCE = "https://raw.githubusercontent.com/elzup/jlpt-word-list/master/src/{level}.csv"
OUT = Path(__file__).resolve().parent.parent / "course" / "vocab_n5n4.tsv"


def download(level: str) -> list[dict[str, str]]:
    with urllib.request.urlopen(SOURCE.format(level=level), timeout=30) as r:
        text = r.read().decode("utf-8")
    return list(csv.DictReader(io.StringIO(text)))


def zipf(word: str) -> float:
    from wordfreq import zipf_frequency

    return zipf_frequency(word, "ja")


def main() -> int:
    rows: list[tuple[str, str, str, str, float]] = []
    seen: set[tuple[str, str]] = set()
    for level in ("n5", "n4"):  # N5 d'abord : un mot présent aux deux reste N5
        for r in download(level):
            key = (r["expression"].strip(), r["reading"].strip())
            if key in seen:
                continue
            seen.add(key)
            rows.append((level.upper(), *key, r["meaning"].strip(), zipf(key[0])))
    rows.sort(key=lambda r: -r[4])
    OUT.parent.mkdir(exist_ok=True)
    with OUT.open("w", encoding="utf-8", newline="") as f:
        f.write("rang\tniveau\tmot\tlecture\tzipf\tsens_anglais\n")
        for i, (level, word, reading, meaning, z) in enumerate(rows, 1):
            f.write(f"{i}\t{level}\t{word}\t{reading}\t{z:.2f}\t{meaning}\n")
    n5 = sum(r[0] == "N5" for r in rows)
    print(f"{len(rows)} mots ({n5} N5, {len(rows) - n5} N4) -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
