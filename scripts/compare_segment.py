"""Compare le découpage en mots du téléphone (v2, sans Sudachi) à celui du
serveur (v1, Sudachi), sur le vrai dictionnaire.

    python scripts/compare_segment.py ref     # Sudachi -> data/mobile/segment_ref.json
    cd app ; flutter test test/real_dict_test.dart ; cd ..
    python scripts/compare_segment.py score   # -> data/mobile/segment.md

Phrases, mesurées séparément :
- « réglage » : tests/data/phrases.txt et dialogues.txt (écrites pour le
  projet), plus les bulles lues par l'OCR dans data/mobile/bulles.txt si
  export_mobile.py l'a écrit. Les coûts de segmenter.dart sont réglés dessus ;
- « contrôle » : tests/data/dialogues_controle.txt, jamais utilisées pour
  régler. C'est le chiffre honnête.

Mesures :
- frontières : un mot du téléphone est « juste » s'il couvre exactement les
  mêmes caractères qu'un mot de Sudachi (précision, rappel, F1) ;
- forme du dictionnaire : parmi les mots justes, même forme de base
  (食べられた -> 食べる) que Sudachi ;
- phrases identiques : tous les mots justes.

Conventions : Sudachi et l'appli n'ont pas la même idée d'un « mot » (好きです
ou 好き + です, 五時 ou 五 + 時). Aucun des deux n'a tort : la colonne « hors
conventions » recolle ces cas (CONVENTIONS) des deux côtés avant de comparer.
"""

from __future__ import annotations

import json
import re
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

OUT = ROOT / "data" / "mobile"
REF = OUT / "segment_ref.json"
APP = OUT / "segment_app.json"


def sentences() -> list[tuple[str, str]]:
    """(jeu, phrase), sans doublon."""
    data = ROOT / "tests" / "data"
    seen, out = set(), []
    for name, path in [("contrôle", data / "dialogues_controle.txt"), ("réglage", data / "phrases.txt"),
                       ("réglage", data / "dialogues.txt"), ("réglage", OUT / "bulles.txt")]:
        for line in path.read_text("utf-8").splitlines() if path.exists() else []:
            line = line.strip()
            if line and not line.startswith("#") and line not in seen:
                seen.add(line)
                out.append((name, line))
    return out


def make_ref() -> None:
    from server.segment import words

    items = []
    for name, text in sentences():
        items.append({"set": name, "text": text, "words": [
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


# Suites que les deux découpages coupent différemment sans que ce soit une faute.
CONVENTIONS = re.compile(
    r"かもしれない|かもしれません|かも|んだろう|んでしょう|んだった|なんです|んです|んだ|だった|でした|のに|ので|には|とは|でも"
    r"|どうして|どうする|そういう|それから|いつか|どこか|誰か|何か|いっしょに|一緒に|勝手に|ほんとに|絶対に|本当に|別に|特に"
    r"|しかない|ことが(?:ない|ある|あります)|気がする|好きなだけ|今から|この前|もう一度|もうすぐ|なくちゃ|なきゃ"
    r"|[一二三四五六七八九十]+(?:時|分|人|人目|つ|歳|日|度|撃)|お(?:じい|ばあ|兄|姉|父|母)(?:ちゃん|さん)|お正月|お米|お茶"
)


def merge_conventions(text: str, spans_: dict[tuple[int, int], dict]) -> dict[tuple[int, int], dict]:
    """Recolle les mots d'une même convention (か + も + しれない -> かもしれない),
    et détache です / だ / な des adjectifs (好きです -> 好き + です)."""
    cuts = {0, len(text)} | {i for a in spans_ for i in a}
    for (i, j), w in spans_.items():
        s = text[i:j]
        for end in ("です", "だった", "だ", "な", "ですか"):
            if len(s) > len(end) and s.endswith(end) and w["base"] == s[: -len(end)]:
                cuts.add(j - len(end))
    for m in CONVENTIONS.finditer(text):
        if m.start() in cuts and m.end() in cuts:
            cuts -= set(range(m.start() + 1, m.end()))
    order = sorted(cuts)
    covered = {k for i, j in spans_ for k in range(i, j)}
    return {(i, j): spans_.get((i, j), {"base": ""}) for i, j in zip(order, order[1:]) if i in covered}


def compare(ref: list[dict], app: list[dict], conventions: bool = False) -> dict:
    texts = {r["text"] for r in ref}
    app = [a for a in app if a["text"] in texts]
    by_text = {a["text"]: a for a in app}
    tp = n_ref = n_app = same_base = same_sentence = 0
    diffs = []
    for r in ref:
        a = by_text.get(r["text"])
        if a is None:
            continue
        rs, as_ = spans(r["text"], r["words"]), spans(r["text"], a["words"])
        if conventions:
            rs, as_ = merge_conventions(r["text"], rs), merge_conventions(r["text"], as_)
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
    ref, app = json.loads(REF.read_text("utf-8")), json.loads(APP.read_text("utf-8"))
    names = ["contrôle", "réglage"]
    sets = [[r for r in ref if r["set"] == n] for n in names]
    raw = [compare(s, app) for s in sets]
    fair = [compare(s, app, conventions=True) for s in sets]

    def row(label: str, ms: list[dict], show) -> str:
        return f"| {label} | " + " | ".join(show(m) for m in ms) + " |"

    lines = [
        "# Découpage du téléphone comparé à Sudachi",
        "",
        "| Mesure | " + " | ".join(names) + " |",
        "|---|---|---|",
        row("Phrases découpées pareil", raw, lambda m: f"{m['same_sentence']}/{m['sentences']}"),
        row("Frontières de mots (F1)", raw, lambda m: f"{m['f1']:.1%}"),
        row("Phrases découpées pareil, hors conventions", fair, lambda m: f"{m['same_sentence']}/{m['sentences']}"),
        row("Frontières de mots (F1), hors conventions", fair, lambda m: f"{m['f1']:.1%}"),
        row("Même forme du dictionnaire", raw, lambda m: f"{m['base']:.1%}"),
        row("Mots trouvés dans le dictionnaire", raw, lambda m: f"{m['found']:.1%}"),
        row("Temps médian par phrase (PC)", raw, lambda m: f"{m['ms']:.0f} ms"),
        "",
        "Écarts, phrases de réglage seulement (ne pas regarder celles de contrôle) :",
        "",
        "| Phrase | Sudachi (serveur) | Téléphone |",
        "|---|---|---|",
        *[f"| {t} | {r} | {a} |" for t, r, a in fair[1]["diffs"]],
    ]
    (OUT / "segment.md").write_text("\n".join(lines) + "\n", "utf-8")
    print("\n".join(lines[:11]))
    print(f"\nDétail : {OUT / 'segment.md'}")


if __name__ == "__main__":
    {"ref": make_ref, "score": score}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda: sys.exit(__doc__))()
