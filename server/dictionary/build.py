"""Construit data/dict.sqlite à partir de JMdict et de Jibiki.

Usage (depuis la racine du dépôt) :

    python -m server.dictionary.build \
        --jmdict data/raw/JMdict.gz \
        --jibiki data/raw/jibiki.fr_jpn_fra.xml.gz \
        --out data/dict.sqlite

Principe de la fusion
---------------------
1. JMdict (EDRDG) est la base : environ 215 000 entrées, avec les écritures,
   les lectures, la fréquence et des sens en plusieurs langues. On garde les
   sens en français (« fre ») et en anglais (« eng », en secours).
2. Jibiki (jibiki.fr) apporte surtout des traductions françaises (issues du
   dictionnaire Cesselin). Pour chaque entrée Jibiki, on cherche l'entrée JMdict
   qui a la même écriture ET la même lecture :
   - trouvée : on y ajoute les traductions Jibiki absentes ;
   - pas trouvée : on crée une nouvelle entrée.
3. francais.tsv (dans ce dossier) donne une traduction claire des mots les plus
   courants. Elle remplace le français des deux autres sources : celui de Jibiki
   date de 1940 et commence souvent par un sens rare (先生 : « naissance
   antérieure » avant « professeur »).
4. Tout est écrit dans une base SQLite, avec un index sur les écritures pour
   une recherche instantanée.

Avec --public, les traductions françaises de JMdict sont laissées de côté :
elles viennent de projets tiers et la licence de l'EDRDG ne les couvre pas. Le
français vient alors de Jibiki (CC0) et de francais.tsv (CC BY-SA 4.0), et la
base peut être redistribuée.
"""

from __future__ import annotations

import argparse
import gzip
import json
import re
import sqlite3
import time
import xml.etree.ElementTree as ET
from collections.abc import Iterable, Iterator
from dataclasses import replace
from pathlib import Path

from server.dictionary.model import Entry, Sense
from server.kana import is_kana_only

XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
# Marques de fréquence de JMdict qui signifient « mot courant ».
COMMON_TAGS = {"news1", "ichi1", "spec1", "spec2", "gai1"}


def _open(path: Path):
    """Ouvre un fichier XML, compressé (.gz) ou non."""
    return gzip.open(path, "rb") if path.suffix == ".gz" else open(path, "rb")


# --------------------------------------------------------------------------
# JMdict
# --------------------------------------------------------------------------


def parse_jmdict(path: Path, langs: tuple[str, ...] = ("fre", "eng")) -> Iterator[Entry]:
    """Lit JMdict entrée par entrée (le fichier fait ~60 Mo décompressé).

    iterparse lit le XML au fil de l'eau : on traite chaque <entry> dès qu'elle
    est complète, puis on l'efface de la mémoire avec elem.clear().
    """
    with _open(path) as f:
        for _, elem in ET.iterparse(f, events=("end",)):
            if elem.tag != "entry":
                continue
            yield _jmdict_entry(elem, langs)
            elem.clear()


def _jmdict_entry(elem: ET.Element, langs: tuple[str, ...]) -> Entry:
    kanji = [k.findtext("keb") for k in elem.findall("k_ele")]
    kana = [r.findtext("reb") for r in elem.findall("r_ele")]
    priorities = {p.text for p in elem.iter() if p.tag in ("ke_pri", "re_pri")}

    senses: list[Sense] = []
    last_pos: list[str] = []
    for s in elem.findall("sense"):
        # Dans JMdict, un sens sans <pos> reprend celui du sens précédent.
        pos = [p.text for p in s.findall("pos")] or last_pos
        last_pos = pos
        by_lang: dict[str, list[str]] = {}
        for g in s.findall("gloss"):
            lang = g.get(XML_LANG, "eng")  # pas d'attribut = anglais
            if lang in langs and g.text:
                by_lang.setdefault(lang, []).append(g.text)
        for lang, glosses in by_lang.items():
            senses.append(Sense(glosses=glosses, lang=lang, pos=pos, source="jmdict"))

    return Entry(
        kanji=[k for k in kanji if k],
        kana=[r for r in kana if r],
        senses=senses,
        common=bool(priorities & COMMON_TAGS),
        jmdict_seq=int(elem.findtext("ent_seq")),
    )


# --------------------------------------------------------------------------
# Jibiki
# --------------------------------------------------------------------------


def parse_jibiki(path: Path) -> Iterator[Entry]:
    """Lit le volume japonais-français de Jibiki (jibiki.fr_jpn_fra.xml.gz).

    Structure d'un <article> (simplifiée) :

        <forme>
          <vedette>                        (une ou plusieurs écritures)
            <vedette-hiragana>しろい</vedette-hiragana>
            <vedette-jpn>白い</vedette-jpn>
          </vedette>
        </forme>
        <sémantique>
          <bloc-gram>                      (un bloc par catégorie grammaticale)
            <étiquettes><gram>形 adjectif</gram></étiquettes>
            <sens n="1"><texte-sens>Blanc.</texte-sens></sens>
          </bloc-gram>
        </sémantique>
        <exemples>…</exemples>             (ignorés pour l'instant)

    Les articles sans aucun sens rempli (environ la moitié : des mots repris
    de JMdict sans traduction) sont ignorés.
    """
    with _open(path) as f:
        for _, elem in ET.iterparse(f, events=("end",)):
            if elem.tag != "article":
                continue
            entry = _jibiki_entry(elem)
            elem.clear()
            if entry is not None:
                yield entry


_TAG = re.compile(r"\{[^}]*\}\s*")  # étiquettes du Cesselin : {f.}, {m.pl.}, {fig:}


def clean_gloss(text: str) -> str:
    """« {f.} Lèvre. » -> « Lèvre » (étiquettes retirées, point final retiré)."""
    text = " ".join(_TAG.sub("", text).split())
    return text[:-1] if text.endswith(".") and not text.endswith("..") else text


def _jibiki_entry(elem: ET.Element) -> Entry | None:
    kanji: list[str] = []
    kana: list[str] = []
    for v in elem.findall("forme/vedette"):
        jpn = (v.findtext("vedette-jpn") or "").strip()
        hira = (v.findtext("vedette-hiragana") or "").strip()
        if not jpn:
            continue
        if is_kana_only(jpn):
            # Mot en kana (テレビ) : on garde l'écriture d'origine, pas la
            # conversion en hiragana de Jibiki (てれび, parfois fausse : ー -> あ).
            kana.append(jpn)
        else:
            kanji.append(jpn)
            if hira:
                kana.append(hira)
    if not kana:
        return None

    senses: list[Sense] = []
    for bloc in elem.findall("sémantique/bloc-gram"):
        gram = (bloc.findtext("étiquettes/gram") or "").strip()
        # « 形 adjectif » -> « adjectif » (on garde la partie en français).
        pos = [gram.split(" ", 1)[1]] if " " in gram else ([gram] if gram else [])
        for sens in bloc.findall("sens"):
            text = clean_gloss("".join(sens.find("texte-sens").itertext())
                               if sens.find("texte-sens") is not None else "")
            if text:
                senses.append(Sense(glosses=[text], lang="fre", pos=pos, source="jibiki"))
    if not senses:
        return None
    return Entry(kanji=list(dict.fromkeys(kanji)), kana=list(dict.fromkeys(kana)), senses=senses)


# --------------------------------------------------------------------------
# Fusion
# --------------------------------------------------------------------------


def _norm(gloss: str) -> str:
    """Forme comparable d'une traduction : « Manger » et « manger » sont la même."""
    return " ".join(gloss.lower().replace("(", " ").replace(")", " ").split())


def merge(base: Iterable[Entry], extra: Iterable[Entry]) -> tuple[list[Entry], dict]:
    """Ajoute les entrées `extra` (Jibiki) aux entrées `base` (JMdict).

    Clé de rapprochement : (écriture, lecture). Pour un mot en kanji, c'est
    (kanji, kana) ; pour un mot écrit en kana seulement, (kana, kana).
    Renvoie la liste fusionnée et des statistiques.
    """
    entries = list(base)
    index: dict[tuple[str, str], Entry] = {}
    for e in entries:
        for r in e.kana:
            index.setdefault((r, r), e)
            for k in e.kanji:
                index.setdefault((k, r), e)

    stats = {"jmdict": len(entries), "jibiki": 0, "enrichies": 0, "nouvelles": 0,
             "sens_ajoutes": 0, "doublons_ignores": 0}
    for x in extra:
        stats["jibiki"] += 1
        writings = x.kanji or x.kana
        target = next(
            (index[(w, r)] for w in writings for r in x.kana if (w, r) in index), None
        )
        if target is None:
            entries.append(x)
            for r in x.kana:
                for w in writings:
                    index.setdefault((w, r), x)
            stats["nouvelles"] += 1
            continue

        known = {_norm(g) for s in target.senses if s.lang == "fre" for g in s.glosses}
        added = False
        for s in x.senses:
            new = [g for g in s.glosses if _norm(g) not in known]
            stats["doublons_ignores"] += len(s.glosses) - len(new)
            if new:
                target.senses.append(Sense(glosses=new, lang="fre", pos=s.pos, source=s.source))
                known.update(_norm(g) for g in new)
                stats["sens_ajoutes"] += 1
                added = True
        stats["enrichies"] += added
    return entries, stats


# --------------------------------------------------------------------------
# Traductions de Yonde
# --------------------------------------------------------------------------

FRANCAIS = Path(__file__).with_name("francais.tsv")


def parse_francais(path: Path = FRANCAIS) -> dict[int, list[Sense]]:
    """Lit francais.tsv : numéro JMdict -> sens, dans l'ordre du fichier.

    « 1358280  食べる  たべる  manger/vivre de » donne deux sens. Le mot et sa
    lecture ne servent qu'à relire le fichier : seul le numéro compte.
    """
    out: dict[int, list[Sense]] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        seq, _, _, text = line.split("\t")
        out[int(seq)] = [Sense(glosses=[g], lang="fre", source="yonde") for g in text.split("/")]
    return out


def apply_francais(entries: list[Entry], francais: dict[int, list[Sense]]) -> list[Entry]:
    """Pose ces traductions, et range les entrées traduites en tête.

    À égalité, la recherche garde l'ordre de la base. Avec celui de JMdict, こと
    donnait 琴 (une cithare) avant 事 (chose) : l'ordre du fichier, du plus
    courant au moins courant, corrige ces homographes.

    Les catégories grammaticales du français remplacé sont gardées sur le premier
    sens : l'appli s'en sert pour découper les phrases (sans elles,
    かもしれない, « peut-être », était coupé en かも + しれない).
    """
    for e in entries:
        if e.jmdict_seq in francais:
            first, *rest = francais[e.jmdict_seq]
            pos = dict.fromkeys(p for s in e.senses if s.lang == "fre" for p in s.pos)
            e.senses = [replace(first, pos=list(pos)), *rest,
                        *(s for s in e.senses if s.lang != "fre")]
    rank = {seq: i for i, seq in enumerate(francais)}
    return sorted(entries, key=lambda e: rank.get(e.jmdict_seq, len(rank)))


# --------------------------------------------------------------------------
# Écriture SQLite
# --------------------------------------------------------------------------

SCHEMA = """
CREATE TABLE entry (
    id INTEGER PRIMARY KEY,
    jmdict_seq INTEGER,
    kanji TEXT NOT NULL,   -- liste JSON
    kana TEXT NOT NULL,    -- liste JSON
    common INTEGER NOT NULL
);
CREATE TABLE form (        -- toutes les écritures (kanji et kana) -> entrée
    text TEXT NOT NULL,
    entry_id INTEGER NOT NULL REFERENCES entry(id)
);
CREATE TABLE sense (
    entry_id INTEGER NOT NULL REFERENCES entry(id),
    position INTEGER NOT NULL,
    lang TEXT NOT NULL,
    pos TEXT NOT NULL,     -- liste JSON
    glosses TEXT NOT NULL, -- liste JSON
    source TEXT NOT NULL
);
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
"""
INDEXES = """
CREATE INDEX form_text ON form(text);
CREATE INDEX sense_entry ON sense(entry_id);
"""


def write_sqlite(entries: Iterable[Entry], out: Path, meta: dict | None = None) -> int:
    """Écrit les entrées dans une nouvelle base SQLite. Renvoie le nombre d'entrées."""
    out.parent.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    con = sqlite3.connect(out)
    con.executescript(SCHEMA)
    n = 0
    for n, e in enumerate(entries, start=1):
        con.execute(
            "INSERT INTO entry VALUES (?, ?, ?, ?, ?)",
            (n, e.jmdict_seq, json.dumps(e.kanji, ensure_ascii=False),
             json.dumps(e.kana, ensure_ascii=False), int(e.common)),
        )
        for text in dict.fromkeys(e.kanji + e.kana):  # sans doublon, ordre gardé
            con.execute("INSERT INTO form VALUES (?, ?)", (text, n))
        con.executemany(
            "INSERT INTO sense VALUES (?, ?, ?, ?, ?, ?)",
            [(n, i, s.lang, json.dumps(s.pos, ensure_ascii=False),
              json.dumps(s.glosses, ensure_ascii=False), s.source)
             for i, s in enumerate(e.senses)],
        )
    con.executescript(INDEXES)
    for k, v in (meta or {}).items():
        con.execute("INSERT INTO meta VALUES (?, ?)", (k, json.dumps(v, ensure_ascii=False)))
    con.commit()
    con.close()
    return n


def main(argv: list[str] | None = None) -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--jmdict", type=Path, required=True)
    ap.add_argument("--jibiki", type=Path)
    ap.add_argument("--public", action="store_true",
                    help="version redistribuable, sans le français de JMdict")
    ap.add_argument("--out", type=Path,
                    help="par défaut data/dict.sqlite, ou data/dict_public.sqlite avec --public")
    args = ap.parse_args(argv)
    out = args.out or Path("data/dict_public.sqlite" if args.public else "data/dict.sqlite")

    t0 = time.perf_counter()
    entries = list(parse_jmdict(args.jmdict, ("eng",) if args.public else ("fre", "eng")))
    print(f"JMdict : {len(entries)} entrées, "
          f"{sum(e.has_french() for e in entries)} avec du français")
    stats = {"jmdict": len(entries)}
    if args.jibiki:
        entries, stats = merge(entries, parse_jibiki(args.jibiki))
        print("Fusion avec Jibiki :", stats)
    francais = parse_francais()
    entries = apply_francais(entries, francais)
    stats["yonde"] = sum(e.jmdict_seq in francais for e in entries)
    stats["avec_francais"] = sum(e.has_french() for e in entries)
    n = write_sqlite(entries, out, meta={"stats": stats, "public": args.public})
    print(f"{n} entrées, dont {stats['avec_francais']} avec du français "
          f"-> {out} ({time.perf_counter() - t0:.0f} s)")


if __name__ == "__main__":
    main()
