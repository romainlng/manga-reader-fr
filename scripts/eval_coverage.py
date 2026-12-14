"""Mesure la couverture du dictionnaire : quelle part des mots trouve un sens ?

    python scripts/eval_coverage.py                     # phrases du dépôt
    python scripts/eval_coverage.py mes_textes.txt      # un texte à toi

Compte tous les mots hors ponctuation (particules comprises) et affiche :
- % de mots trouvés dans le dictionnaire ;
- % de mots trouvés AVEC un sens en français ;
- la liste des mots non trouvés, pour comprendre ce qui manque.
"""

from __future__ import annotations

import argparse
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from server import segment  # noqa: E402
from server.dictionary.lookup import DEFAULT_PATH, Dictionary  # noqa: E402
from server.pipeline import _base_reading  # noqa: E402


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("texts", type=Path, nargs="*", default=[Path("tests/data/phrases.txt")])
    ap.add_argument("--dict", type=Path, default=DEFAULT_PATH)
    args = ap.parse_args()

    d = Dictionary(args.dict)
    total = found = french = 0
    missing: Counter[str] = Counter()
    no_french: Counter[str] = Counter()
    for path in args.texts:
        for line in path.read_text(encoding="utf-8").splitlines():
            if not line.strip() or line.startswith("#"):
                continue
            for w in segment.words(line):
                if w.is_punctuation:
                    continue
                total += 1
                entries = d.lookup(w.head.base, reading=_base_reading(w), surface=w.head.surface)
                if not entries:
                    missing[w.head.base] += 1
                    continue
                found += 1
                if entries[0].has_french():
                    french += 1
                else:
                    no_french[w.head.base] += 1

    print(f"{total} mots")
    print(f"Trouvés            : {found / total:.1%}")
    print(f"Trouvés en français : {french / total:.1%}")
    print("Absents :", ", ".join(f"{w}×{n}" for w, n in missing.most_common(20)) or "aucun")
    print("Sans français :", ", ".join(f"{w}×{n}" for w, n in no_french.most_common(20)) or "aucun")


if __name__ == "__main__":
    main()
