"""Fixtures partagées : un mini-dictionnaire construit à partir de tests/data."""

from pathlib import Path

import pytest

from server.dictionary.build import merge, parse_jmdict, write_sqlite
from server.dictionary.lookup import Dictionary
from server.dictionary.model import Entry, Sense

DATA = Path(__file__).parent / "data"


@pytest.fixture
def jibiki_mini() -> list[Entry]:
    """Trois entrées « façon Jibiki » : un enrichissement, un doublon, un mot nouveau."""
    return [
        Entry(kanji=["お前"], kana=["おまえ"], senses=[Sense(["toi"], "fre", source="jibiki")]),
        Entry(kanji=["食べる"], kana=["たべる"],
              senses=[Sense(["Manger", "se nourrir"], "fre", source="jibiki")]),
        Entry(kanji=["猫"], kana=["ねこ"], senses=[Sense(["chat"], "fre", source="jibiki")]),
    ]


@pytest.fixture
def mini_dict(tmp_path, jibiki_mini) -> Dictionary:
    entries, _ = merge(parse_jmdict(DATA / "jmdict_mini.xml"), jibiki_mini)
    path = tmp_path / "dict.sqlite"
    write_sqlite(entries, path)
    return Dictionary(path)
