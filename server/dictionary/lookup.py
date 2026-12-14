"""Recherche d'un mot dans data/dict.sqlite (construit par build.py)."""

from __future__ import annotations

import json
import sqlite3
from pathlib import Path

from server.dictionary.model import Entry, Sense
from server.kana import to_hiragana

DEFAULT_PATH = Path("data/dict.sqlite")


class Dictionary:
    """Accès en lecture seule au dictionnaire fusionné."""

    def __init__(self, path: Path = DEFAULT_PATH):
        if not Path(path).exists():
            raise FileNotFoundError(
                f"{path} introuvable : lance d'abord python -m server.dictionary.build"
            )
        # mode=ro : lecture seule. check_same_thread=False : FastAPI peut
        # appeler la recherche depuis plusieurs fils d'exécution.
        self._con = sqlite3.connect(f"file:{path}?mode=ro", uri=True, check_same_thread=False)

    def entries_for(self, text: str) -> list[Entry]:
        """Toutes les entrées dont une écriture vaut exactement `text`."""
        rows = self._con.execute(
            "SELECT DISTINCT e.id, e.jmdict_seq, e.kanji, e.kana, e.common "
            "FROM form f JOIN entry e ON e.id = f.entry_id WHERE f.text = ? ORDER BY e.id",
            (text,),
        ).fetchall()
        return [self._entry(*row) for row in rows]

    def _entry(self, id_, seq, kanji, kana, common) -> Entry:
        senses = [
            Sense(glosses=json.loads(g), lang=lang, pos=json.loads(pos), source=src)
            for lang, pos, g, src in self._con.execute(
                "SELECT lang, pos, glosses, source FROM sense WHERE entry_id = ? ORDER BY position",
                (id_,),
            )
        ]
        return Entry(kanji=json.loads(kanji), kana=json.loads(kana), senses=senses,
                     common=bool(common), jmdict_seq=seq)

    def lookup(self, base: str, reading: str | None = None, surface: str | None = None,
               limit: int = 3) -> list[Entry]:
        """Cherche un mot et classe les résultats du plus probable au moins probable.

        - base : forme de dictionnaire donnée par Sudachi (食べる) ;
        - reading : sa lecture en hiragana (たべる), pour départager les homographes
          (par exemple 角 : かど « coin » ou つの « corne ») ;
        - surface : forme écrite dans la phrase, essayée si `base` ne donne rien.
        """
        candidates = self.entries_for(base)
        if not candidates and surface and surface != base:
            candidates = self.entries_for(surface)
        if not candidates:
            return []
        reading = to_hiragana(reading) if reading else None

        # Ordre des critères : 1) la lecture correspond ; 2) le mot est
        # courant ; 3) l'entrée a du français. Le français passe en dernier
        # exprès : sinon « いい » (bon) perd face à 謂 (いい, « sens »), rare
        # mais traduit. Mieux vaut le bon mot en anglais qu'un mauvais en français.
        def score(e: Entry) -> tuple:
            return (
                reading is not None and reading in (to_hiragana(k) for k in e.kana),
                e.common,
                e.has_french(),
            )

        # sorted est stable : à score égal, l'ordre de JMdict est conservé.
        return sorted(candidates, key=score, reverse=True)[:limit]


def entry_to_dict(e: Entry, max_senses: int = 5) -> dict:
    """Forme JSON d'une entrée pour l'appli : français d'abord, anglais en secours."""
    fr = [s for s in e.senses if s.lang == "fre"]
    chosen = fr or [s for s in e.senses if s.lang == "eng"]
    return {
        "kanji": e.kanji,
        "kana": e.kana,
        "common": e.common,
        "lang": "fr" if fr else "en",
        "senses": [
            {"glosses": s.glosses, "pos": s.pos, "source": s.source}
            for s in chosen[:max_senses]
        ],
    }
