"""Structures communes à la construction et à la recherche."""

from __future__ import annotations

from dataclasses import dataclass, field


@dataclass
class Sense:
    """Un sens d'un mot : catégorie grammaticale et traductions dans une langue."""

    glosses: list[str]
    lang: str  # « fre » ou « eng » (codes ISO 639-2, comme dans JMdict)
    pos: list[str] = field(default_factory=list)
    source: str = "jmdict"  # « jmdict », « jibiki » ou « yonde » (francais.tsv)


@dataclass
class Entry:
    """Une entrée : un mot avec ses écritures en kanji, ses lectures et ses sens."""

    kanji: list[str]  # 食べる, 喰べる… (vide pour un mot écrit en kana : これ)
    kana: list[str]  # たべる
    senses: list[Sense]
    common: bool = False  # mot fréquent (marques news1, ichi1… de JMdict)
    jmdict_seq: int | None = None  # identifiant JMdict, None pour un mot Jibiki seul

    @property
    def sources(self) -> set[str]:
        return {s.source for s in self.senses}

    def has_french(self) -> bool:
        return any(s.lang == "fre" for s in self.senses)
