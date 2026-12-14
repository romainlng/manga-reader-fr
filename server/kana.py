"""Petites conversions entre katakana et hiragana.

Les katakana (カ) et les hiragana (か) occupent deux blocs Unicode parallèles :
ァ (U+30A1) à ヶ (U+30F6) correspondent à ぁ (U+3041) à ゖ (U+3096),
avec un décalage constant de 0x60. C'est le même décalage que dans
l'appli Flutter (kana_data.dart).
"""

_KATA_START, _KATA_END = 0x30A1, 0x30F6
_OFFSET = 0x60


def to_hiragana(text: str) -> str:
    """« タベル » -> « たべる ». Les autres caractères (ー, kanji, ponctuation) restent tels quels."""
    return "".join(
        chr(ord(c) - _OFFSET) if _KATA_START <= ord(c) <= _KATA_END else c
        for c in text
    )


def is_kana_only(text: str) -> bool:
    """Vrai si le mot n'est écrit qu'en kana (hiragana, katakana ou ー)."""
    return bool(text) and all(
        0x3041 <= ord(c) <= 0x309F or 0x30A0 <= ord(c) <= 0x30FF for c in text
    )


def has_kanji(text: str) -> bool:
    """Vrai si le texte contient au moins un kanji (bloc CJK principal)."""
    return any(0x4E00 <= ord(c) <= 0x9FFF or c == "々" for c in text)
