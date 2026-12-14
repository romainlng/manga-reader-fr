"""Le pipeline complet : image d'une bulle -> texte -> mots -> sens en français."""

from __future__ import annotations

import time
from dataclasses import dataclass

from PIL import Image

from server import segment
from server.dictionary.lookup import Dictionary, entry_to_dict
from server.ocr import OcrEngine


@dataclass
class Reader:
    ocr: OcrEngine | None
    dictionary: Dictionary

    def analyze_text(self, text: str) -> dict:
        """Découpe un texte japonais et cherche chaque mot dans le dictionnaire."""
        t0 = time.perf_counter()
        words = [w for w in segment.words(text) if not w.is_punctuation]
        t1 = time.perf_counter()
        out = []
        for w in words:
            entries = self.dictionary.lookup(
                w.head.base, reading=_base_reading(w), surface=w.head.surface
            )
            out.append({**w.to_dict(), "entries": [entry_to_dict(e) for e in entries]})
        t2 = time.perf_counter()
        return {
            "text": text,
            "words": out,
            "timings_ms": {"segment": _ms(t1 - t0), "dictionary": _ms(t2 - t1)},
        }

    def read_image(self, image: Image.Image) -> dict:
        """OCR de l'image d'une bulle, puis analyse du texte lu."""
        if self.ocr is None:
            raise RuntimeError("OCR non chargé")
        t0 = time.perf_counter()
        text = self.ocr(image)
        ocr_ms = _ms(time.perf_counter() - t0)
        result = self.analyze_text(text)
        result["timings_ms"]["ocr"] = ocr_ms
        return result


def _base_reading(w: segment.Word) -> str | None:
    """Lecture de la forme de dictionnaire, pour départager les homographes.

    Si le mot n'est pas conjugué, c'est sa lecture. Sinon (食べられ…), on fait
    lire la forme de dictionnaire 食べる par Sudachi.
    """
    if w.head.surface == w.head.base:
        return w.head.reading
    p = segment.parts(w.head.base)
    return p[0].reading if len(p) == 1 else None


def _ms(seconds: float) -> float:
    return round(seconds * 1000, 1)
