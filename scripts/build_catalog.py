"""Construit le catalogue d'histoires intégré à l'appli.

Entrée : catalog/sources.json (la liste des histoires et leur licence)
  - histoires écrites pour le projet : catalog/histoires/*.txt ;
  - contes du domaine public : téléchargés sur Aozora Bunko (aozora.gr.jp).
Sortie : app/assets/catalog/
  - catalog.json : la liste affichée dans l'écran Catalogue ;
  - stories/<id>.json : le texte découpé en mots, avec la lecture de chaque mot.

Pourquoi découper ici, sur le PC, et pas sur le téléphone ? Sudachi (le
découpeur du serveur) donne de meilleures lectures que le découpage simplifié de
l'appli, et l'appli peut alors afficher trois niveaux sans calcul :
  - « kana » : chaque mot qui contient un kanji est remplacé par sa lecture ;
  - « kanji 1re année » : on garde les mots dont tous les kanji font partie des
    80 kanji de 1re année d'école japonaise (avec furigana), les autres en kana ;
  - « original » : le texte tel quel, avec furigana.

Lectures : Sudachi se trompe parfois (今日 lu こんにち au lieu de きょう). On
peut donc imposer une lecture avec la notation d'Aozora Bunko : 今日《きょう》,
ou ｜鬼ヶ島《おにがしま》 pour préciser où commence le mot. Les textes d'Aozora
contiennent déjà ces lectures (choisies par l'éditeur) : elles priment.

Usage (depuis la racine du dépôt, venv du serveur actif) :
    python scripts/build_catalog.py            # tout, télécharge Aozora si besoin
    python scripts/build_catalog.py --offline  # sans réseau : histoires locales
                                               # + contes Aozora déjà en cache
Cache des téléchargements : data/aozora/ (ignoré par git).
"""

from __future__ import annotations

import argparse
import io
import json
import re
import sys
import urllib.request
import zipfile
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from server.kana import has_kanji, to_hiragana  # noqa: E402

SOURCES = ROOT / "catalog" / "sources.json"
OUT = ROOT / "app" / "assets" / "catalog"
CACHE = ROOT / "data" / "aozora"

# Notation de lecture d'Aozora : ｜base《lecture》 ou base《lecture》 (la base
# est alors la suite de kanji juste avant 《).
_RUBY = re.compile(r"(?:｜([^｜《]+)|([々〆ヶ\u3400-\u9fff\uf900-\ufaff]+))《([^》]+)》")
# Notes d'édition d'Aozora : ［＃ここから２字下げ］, ※［＃「土へん＋竒」、第3水準1-15-38］…
_NOTE = re.compile(r"※?［＃[^］]*］")
_SENTENCE_END = re.compile(r"[。！？!?]+[」』）)]*")


@dataclass(frozen=True)
class Ruby:
    start: int  # position dans le texte nettoyé
    end: int
    reading: str


def parse_ruby(text: str) -> tuple[str, list[Ruby]]:
    """Retire la notation 《》 et renvoie le texte nu + les lectures imposées."""
    plain: list[str] = []
    rubies: list[Ruby] = []
    pos = 0  # dans `text`
    length = 0  # longueur de `plain` déjà écrite
    for m in _RUBY.finditer(text):
        before = text[pos : m.start()].replace("｜", "")
        plain.append(before)
        length += len(before)
        base = m.group(1) or m.group(2)
        plain.append(base)
        rubies.append(Ruby(length, length + len(base), to_hiragana(m.group(3))))
        length += len(base)
        pos = m.end()
    plain.append(text[pos:].replace("｜", ""))
    return "".join(plain), rubies


def split_sentences(paragraph: str) -> list[str]:
    """« A。B！」C » -> [« A。 », « B！」 », « C »]. Le guillemet fermant reste avec sa phrase."""
    out, pos = [], 0
    for m in _SENTENCE_END.finditer(paragraph):
        out.append(paragraph[pos : m.end()])
        pos = m.end()
    if paragraph[pos:].strip():
        out.append(paragraph[pos:])
    return [s for s in (x.strip() for x in out) if s]


def _reading_with_ruby(start: int, surface: str, sudachi: str, rubies: list[Ruby]) -> str:
    """Lecture d'un mot : celle d'Aozora si une lecture imposée tombe dessus, sinon Sudachi."""
    end = start + len(surface)
    inside = [r for r in rubies if start <= r.start and r.end <= end]
    if not inside:
        return sudachi
    # On reconstruit : lecture imposée pour chaque base, kana du mot ailleurs.
    # Si un kanji du mot n'a pas de lecture imposée, on garde Sudachi.
    out, pos = [], start
    for r in inside:
        gap = surface[pos - start : r.start - start]
        if has_kanji(gap):
            return sudachi
        out.append(to_hiragana(gap))
        out.append(r.reading)
        pos = r.end
    rest = surface[pos - start :]
    if has_kanji(rest):
        return sudachi
    out.append(to_hiragana(rest))
    return "".join(out)


def keep_surface_kana(surface: str, reading: str) -> str:
    """Remet dans la lecture les kana écrits du mot : (パン屋, ぱんや) -> パンや.

    La lecture de Sudachi est tout en hiragana ; en mode « kana », l'appli
    affiche la lecture à la place du mot, et パン doit rester en katakana. On
    compare début et fin du mot et de la lecture, en hiragana.
    """
    hira = to_hiragana(surface)
    head = 0
    while head < min(len(hira), len(reading)) and not has_kanji(surface[head]) and hira[head] == reading[head]:
        head += 1
    tail = 0
    while (
        tail < min(len(hira), len(reading)) - head
        and not has_kanji(surface[-1 - tail])
        and hira[-1 - tail] == reading[-1 - tail]
    ):
        tail += 1
    middle = reading[head : len(reading) - tail]
    return surface[:head] + middle + (surface[len(surface) - tail :] if tail else "")


def tokenize(text: str, rubies: list[Ruby], offset: int = 0) -> list[list[str]]:
    """Découpe une phrase en mots : [surface] (sans kanji) ou [surface, lecture]."""
    from server.segment import words  # import tardif : Sudachi met ~1 s à charger

    # 1) Les mots de Sudachi, avec leur position (lecture en hiragana).
    spans: list[tuple[int, str, str]] = []  # (début, surface, lecture)
    pos = offset
    for w in words(text):
        spans.append((pos, w.surface, w.reading))
        pos += len(w.surface)
    if pos - offset != len(text):  # Sudachi rend toujours tout le texte, sans rien perdre
        raise ValueError(f"découpage incomplet : {text!r}")
    # 2) Une lecture imposée à cheval sur plusieurs mots (四人《よにん》, que
    #    Sudachi coupe en 四 / 人) les fusionne en un seul mot.
    for r in rubies:
        first = next((i for i, (st, _, _) in enumerate(spans) if st == r.start), None)
        last = next((i for i, (st, su, _) in enumerate(spans) if st + len(su) == r.end), None)
        if first is not None and last is not None and last > first:
            merged = spans[first : last + 1]
            spans[first : last + 1] = [
                (merged[0][0], "".join(m[1] for m in merged), "".join(m[2] for m in merged))
            ]
    # 3) Lecture finale de chaque mot qui contient un kanji.
    tokens: list[list[str]] = []
    for start, surface, sudachi in spans:
        if has_kanji(surface):
            reading = _reading_with_ruby(start, surface, sudachi, rubies)
            tokens.append([surface, keep_surface_kana(surface, reading)])
        else:
            tokens.append([surface])
    return tokens


def story_json(story_id: str, title: str, body: str) -> dict:
    """Texte (avec notation 《》 éventuelle) -> paragraphes -> phrases -> mots."""
    paragraphs = []
    for raw in body.splitlines():
        raw = raw.strip().replace("\u3000", "")
        if not raw:
            continue
        plain, rubies = parse_ruby(raw)
        sentences, pos = [], 0
        for s in split_sentences(plain):
            start = plain.index(s, pos)
            sentences.append(tokenize(s, rubies, offset=start))
            pos = start + len(s)
        paragraphs.append(sentences)
    plain_title, _ = parse_ruby(title)
    return {"id": story_id, "title": plain_title, "paragraphs": paragraphs}


# ---------------------------------------------------------------- Aozora Bunko


def clean_aozora(raw: str) -> tuple[str, str, str]:
    """Fichier texte d'Aozora -> (titre, corps, notice de fin).

    Structure d'un fichier : titre, auteur, un bloc entre deux lignes de tirets
    qui explique les signes 《》 ｜ ［＃］, le texte, puis « 底本： » et la notice
    (édition source, bénévoles de saisie et de relecture), qu'on garde pour le
    crédit.
    """
    lines = raw.replace("\r\n", "\n").split("\n")
    title = lines[0].strip()
    dashes = [i for i, line in enumerate(lines) if re.fullmatch(r"-{10,}", line.strip())]
    start = dashes[1] + 1 if len(dashes) >= 2 else 2
    end = next((i for i, line in enumerate(lines) if line.startswith("底本：")), len(lines))
    body = "\n".join(lines[start:end])
    body = _NOTE.sub("", body)
    notice = "\n".join(line.rstrip() for line in lines[end:]).strip()
    return title, body.strip(), notice


def fetch_aozora(card_url: str, offline: bool) -> str:
    """Texte d'une fiche Aozora (page « card »), mis en cache dans data/aozora/."""
    CACHE.mkdir(parents=True, exist_ok=True)
    cached = CACHE / (card_url.rstrip("/").split("/")[-1].replace(".html", ".txt"))
    if cached.exists():
        return cached.read_text(encoding="utf-8")
    if offline:
        raise FileNotFoundError(cached)
    html = _get(card_url).decode("utf-8", errors="replace")
    m = re.search(r'href="\./files/([^"]+_ruby_[^"]+\.zip)"', html) or re.search(
        r'href="\./files/([^"]+\.zip)"', html
    )
    if not m:
        raise ValueError(f"pas de fichier texte sur {card_url}")
    zip_url = card_url.rsplit("/", 1)[0] + "/files/" + m.group(1)
    with zipfile.ZipFile(io.BytesIO(_get(zip_url))) as z:
        name = next(n for n in z.namelist() if n.endswith(".txt"))
        text = z.read(name).decode("cp932")  # Shift_JIS étendu (encodage d'Aozora)
    cached.write_text(text, encoding="utf-8")
    return text


def _get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "manga-reader-fr catalog builder"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


# ---------------------------------------------------------------- programme


def build(offline: bool = False) -> None:
    sources = json.loads(SOURCES.read_text(encoding="utf-8"))
    (OUT / "stories").mkdir(parents=True, exist_ok=True)
    entries = []
    for item in sources["stories"]:
        meta = {k: v for k, v in item.items() if k not in ("file", "aozora")}
        if "file" in item:
            lines = (ROOT / "catalog" / item["file"]).read_text(encoding="utf-8").strip().split("\n")
            story = story_json(item["id"], lines[0], "\n".join(lines[1:]))
        else:
            try:
                raw = fetch_aozora(item["aozora"], offline)
            except FileNotFoundError:
                print(f"  {item['id']} : pas en cache, ignoré (--offline)")
                continue
            title, body, notice = clean_aozora(raw)
            story = story_json(item["id"], title, body)
            story["notice"] = notice
            meta["sourceUrl"] = item["aozora"]
        meta["title"] = story["title"]
        meta["chars"] = sum(len(t[0]) for p in story["paragraphs"] for s in p for t in s)
        (OUT / "stories" / f"{item['id']}.json").write_text(
            json.dumps(story, ensure_ascii=False, separators=(",", ":")), encoding="utf-8"
        )
        entries.append(meta)
        print(f"  {item['id']} : {story['title']} ({meta['chars']} caractères)")
    catalog = {"stories": entries, "comics": sources["comics"]}
    (OUT / "catalog.json").write_text(json.dumps(catalog, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(entries)} histoires -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--offline", action="store_true", help="ne rien télécharger")
    build(parser.parse_args().offline)
