"""Compare le découpage en mots du téléphone (v2, sans Sudachi) à celui du
serveur (v1, Sudachi), sur le vrai dictionnaire.

    python scripts/compare_segment.py ref     # Sudachi -> data/mobile/segment_ref.json
    cd app ; flutter test test/real_dict_test.dart ; cd ..
    python scripts/compare_segment.py score   # -> data/mobile/segment.md

Phrases : tests/data/phrases.txt (écrites pour le projet), plus les bulles
lues par l'OCR dans data/mobile/bulles.txt si export_mobile.py l'a écrit.

Mesures :
- frontières : un mot du téléphone est « juste » s'il couvre exactement les
  mêmes caractères qu'un mot de Sudachi (précision, rappel, F1) ;
- forme du dictionnaire : parmi les mots justes, même forme de base
  (食べられた -> 食べる) que Sudachi ;
- phrases identiques : tous les mots justes.
"""

from __future__ import annotations

import json
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

OUT = ROOT / "data" / "mobile"
REF = OUT / "segment_ref.json"
APP = OUT / "segment_app.json"


def sentences() -> list[str]:
    lines = (ROOT / "tests" / "data" / "phrases.txt").read_text("utf-8").splitlines()
    bulles = OUT / "bulles.txt"
    if bulles.exists():
        lines += bulles.read_text("utf-8").splitlines()
    seen, out = set(), []
    for line in lines:
        line = line.strip()
        if line and not line.startswith("#") and line not in seen:
            seen.add(line)
            out.append(line)
    return out


def make_ref() -> None:
    from server.segment import words

    items = []
    for text in sentences():
        items.append({"text": text, "words": [
            {"surface": w.surface, "base": w.head.base}
            for w in words(text) if not w.is_punctuation]})
    OUT.mkdir(parents=True, exist_ok=True)
    REF.write_text(json.dumps(items, ensure_ascii=False, indent=1), "utf-8")
    print(f"{len(items)} phrases découpées par Sudachi -> {REF}")


def spans(text: str, words: list[dict]) -> dict[tuple[int, int], dict]:
    """Position (début, fin) de chaque mot dans la phrase."""
    out, i = {}, 0
    for w in words:
        j = text.find(w["surface"], i)
        if j < 0:
            continue
        out[(j, j + len(w["surface"]))] = w
        i = j + len(w["surface"])
    return out


def compare(ref: list[dict], app: list[dict]) -> dict:
    by_text = {a["text"]: a for a in app}
    tp = n_ref = n_app = same_base = same_sentence = 0
    diffs = []
    for r in ref:
        a = by_text.get(r["text"])
        if a is None:
            continue
        rs, as_ = spans(r["text"], r["words"]), spans(r["text"], a["words"])
        common = rs.keys() & as_.keys()
        tp += len(common)
        n_ref += len(rs)
        n_app += len(as_)
        same_base += sum(rs[k]["base"] == as_[k]["base"] for k in common)
        if len(common) == len(rs) == len(as_):
            same_sentence += 1
        else:
            diffs.append((r["text"], " / ".join(w["surface"] for w in r["words"]),
                          " / ".join(w["surface"] for w in a["words"])))
    p = tp / n_app if n_app else 0.0
    rc = tp / n_ref if n_ref else 0.0
    return {
        "sentences": len(ref), "same_sentence": same_sentence,
        "precision": p, "recall": rc, "f1": 2 * p * rc / (p + rc) if p + rc else 0.0,
        "base": same_base / tp if tp else 0.0,
        "found": sum(w["found"] for a in app for w in a["words"]) / max(1, sum(len(a["words"]) for a in app)),
        "ms": statistics.median(a["ms"] for a in app) if app else 0.0,
        "diffs": diffs,
    }


def score() -> None:
    if not APP.exists():
        sys.exit(f"{APP} absent : lance d'abord « flutter test test/real_dict_test.dart » dans app/")
    m = compare(json.loads(REF.read_text("utf-8")), json.loads(APP.read_text("utf-8")))
    lines = [
        "# Découpage du téléphone comparé à Sudachi",
        "",
        "| Mesure | Valeur |",
        "|---|---|",
        f"| Phrases découpées pareil | {m['same_sentence']}/{m['sentences']} |",
        f"| Mots aux mêmes frontières (F1) | {m['f1']:.1%} (précision {m['precision']:.1%}, rappel {m['recall']:.1%}) |",
        f"| Même forme du dictionnaire (mots aux mêmes frontières) | {m['base']:.1%} |",
        f"| Mots trouvés dans le dictionnaire (téléphone) | {m['found']:.1%} |",
        f"| Temps médian par phrase (PC) | {m['ms']:.0f} ms |",
        "",
        "| Phrase | Sudachi (serveur) | Téléphone |",
        "|---|---|---|",
        *[f"| {t} | {r} | {a} |" for t, r, a in m["diffs"][:25]],
    ]
    (OUT / "segment.md").write_text("\n".join(lines) + "\n", "utf-8")
    print("\n".join(lines[:10]))
    print(f"\nDétail : {OUT / 'segment.md'}")


if __name__ == "__main__":
    {"ref": make_ref, "score": score}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda: sys.exit(__doc__))()
