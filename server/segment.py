"""Découpage d'une phrase japonaise en mots, avec Sudachi.

Le japonais s'écrit sans espaces : « お前何してるの » doit être découpé en
お前 / 何 / し / てる / の. Sudachi (analyseur morphologique de Works
Applications) fait ce découpage grâce à un grand dictionnaire et à un modèle de
coûts : parmi tous les découpages possibles, il garde le moins « cher ».

Pour chaque morceau (« morphème »), Sudachi donne :
- la forme écrite dans la phrase : 食べ ;
- la forme de dictionnaire : 食べる (celle qu'on cherche dans JMdict) ;
- la lecture en katakana : タベ (convertie ici en hiragana : たべ) ;
- la catégorie grammaticale : verbe, nom, particule…

Pour un débutant, « 食べ / られ / なかっ / た » est trop découpé. On regroupe
donc un verbe ou un adjectif avec ses auxiliaires (られる, ない, た…) en un
seul mot « 食べられなかった », en gardant le détail des morceaux.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from functools import lru_cache

from sudachipy import Dictionary, SplitMode

from server.kana import to_hiragana

# Catégories Sudachi (1er champ de part_of_speech) traduites en français.
POS_FR = {
    "名詞": "nom",
    "代名詞": "pronom",
    "動詞": "verbe",
    "形容詞": "adjectif en -i",
    "形状詞": "adjectif en -na",
    "副詞": "adverbe",
    "連体詞": "déterminant",
    "接続詞": "conjonction",
    "感動詞": "interjection",
    "助詞": "particule",
    "助動詞": "auxiliaire",
    "接頭辞": "préfixe",
    "接尾辞": "suffixe",
    "補助記号": "ponctuation",
    "記号": "symbole",
    "空白": "espace",
}

# Ce que veulent dire les auxiliaires les plus courants (forme de dictionnaire).
AUX_FR = {
    "ない": "négation",
    "ぬ": "négation (style ancien)",
    "た": "passé / action finie",
    "ます": "politesse",
    "です": "politesse (« c'est »)",
    "だ": "« c'est » (familier)",
    "れる": "passif / possible / respect",
    "られる": "passif / possible / respect",
    "せる": "faire faire",
    "させる": "faire faire",
    "たい": "vouloir",
    "う": "volonté (« allons… »)",
    "よう": "volonté (« allons… »)",
    "てる": "en train de (forme courte de ている)",
    "ちゃう": "complètement / par mégarde (てしまう)",
    "らしい": "il paraît que",
    "そう": "avoir l'air de",
    "て": "forme en -te (relie à la suite)",
    "で": "forme en -te (relie à la suite)",
    "いる": "en train de / état (ている)",
    "しまう": "complètement / par mégarde (てしまう)",
    "くださる": "s'il vous plaît (てください)",
    "くれる": "faire pour moi (てくれる)",
    "みる": "essayer de (てみる)",
    "おく": "faire à l'avance (ておく)",
}

# Catégories qui ne sont pas des « mots » à chercher dans le dictionnaire.
_SKIP_POS = {"補助記号", "記号", "空白"}
# Catégories qui peuvent porter des auxiliaires.
_INFLECTING = {"動詞", "形容詞", "形状詞"}


@dataclass
class Part:
    """Un morphème Sudachi."""

    surface: str  # forme dans la phrase : 食べ
    base: str  # forme de dictionnaire : 食べる
    reading: str  # lecture en hiragana de la forme écrite : たべ
    pos: str  # catégorie en japonais : 動詞
    pos_detail: tuple[str, ...]  # les 6 champs Sudachi


@dataclass
class Word:
    """Un mot pour l'utilisateur : un morphème, plus ses auxiliaires éventuels."""

    head: Part
    aux: list[Part] = field(default_factory=list)

    @property
    def surface(self) -> str:
        return self.head.surface + "".join(p.surface for p in self.aux)

    @property
    def reading(self) -> str:
        return self.head.reading + "".join(p.reading for p in self.aux)

    @property
    def is_punctuation(self) -> bool:
        return self.head.pos in _SKIP_POS

    def to_dict(self) -> dict:
        return {
            "surface": self.surface,
            "reading": self.reading,
            "base": self.head.base,
            "pos": POS_FR.get(self.head.pos, self.head.pos),
            # Pour un auxiliaire seul (だ, です) : son rôle, faute de traduction.
            "grammar": AUX_FR.get(self.head.base, "") if self.head.pos == "助動詞" else "",
            "aux": [
                {"surface": p.surface, "base": p.base, "meaning": AUX_FR.get(p.base, "")}
                for p in self.aux
            ],
        }


@lru_cache(maxsize=1)
def _tokenizer():
    # Le dictionnaire « core » (paquet sudachidict-core) : bon compromis
    # taille / couverture. Mode C = les mots les plus longs (東京都庁 en un mot).
    return Dictionary(dict="core").tokenizer(mode=SplitMode.C)


def parts(text: str) -> list[Part]:
    """Découpe `text` en morphèmes Sudachi."""
    return [
        Part(
            surface=m.surface(),
            base=m.dictionary_form(),
            reading=to_hiragana(m.reading_form()),
            pos=m.part_of_speech()[0],
            pos_detail=tuple(m.part_of_speech()),
        )
        for m in _tokenizer().tokenize(text)
    ]


def _attaches_to_previous(part: Part, previous: Word | None) -> bool:
    """Ce morphème se colle-t-il au mot précédent (食べ + られ) ?"""
    if previous is None or previous.head.pos not in _INFLECTING:
        return False
    if part.pos == "助動詞":
        # Exception : だ/です après un verbe sont rares ; après un nom ce sont
        # des mots à part, mais un nom n'est pas dans _INFLECTING de toute façon.
        return True
    # て / で qui relient deux verbes (食べて) : particule « conjonctive ».
    if part.pos == "助詞" and part.pos_detail[1] == "接続助詞" and part.base in ("て", "で"):
        return True
    # ない après une forme en -く : 行きたく + ない.
    if part.pos == "形容詞" and part.base == "ない" and part.pos_detail[1] == "非自立可能":
        return True
    # Verbe « auxiliaire » après て : 見て + ください, 食べて + いる.
    last = previous.aux[-1] if previous.aux else previous.head
    return part.pos == "動詞" and part.pos_detail[1] == "非自立可能" and last.base in ("て", "で")


def words(text: str) -> list[Word]:
    """Découpe `text` en mots, auxiliaires regroupés avec leur verbe ou adjectif."""
    result: list[Word] = []
    for part in parts(text):
        previous = result[-1] if result else None
        if _attaches_to_previous(part, previous):
            previous.aux.append(part)
        else:
            result.append(Word(head=part))
    return result
