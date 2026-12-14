"""Lecture du texte d'une bulle avec manga-ocr.

manga-ocr (Maciej Budyś, licence Apache-2.0) est un modèle « image -> texte »
entraîné spécialement sur des mangas : texte vertical ou horizontal, furigana,
polices variées, fond bruité. Il prend l'image d'UNE bulle (pas une page
entière) et renvoie son texte.

Architecture (détails dans le README, section « Le ViT de manga-ocr ») :
- un encodeur ViT (Vision Transformer) découpe l'image 224 x 224 en carrés
  de 16 x 16 pixels et en fait une suite de vecteurs ;
- un décodeur de type BERT japonais écrit le texte caractère par caractère,
  en regardant ces vecteurs (attention croisée).
"""

from __future__ import annotations

from functools import lru_cache
from typing import Protocol

from PIL import Image


class OcrEngine(Protocol):
    """Tout objet qu'on peut appeler sur une image PIL et qui renvoie du texte.

    Les tests utilisent un faux moteur qui respecte ce contrat, ce qui évite
    de télécharger le modèle (~450 Mo) et PyTorch en intégration continue.
    """

    def __call__(self, image: Image.Image) -> str: ...


@lru_cache(maxsize=1)
def load_manga_ocr(force_cpu: bool = False) -> OcrEngine:
    """Charge manga-ocr une seule fois (le 1er appel télécharge le modèle).

    Le téléchargement depuis Hugging Face a lieu au premier lancement, puis le
    modèle est réutilisé depuis le cache (~/.cache/huggingface).
    """
    from manga_ocr import MangaOcr  # import tardif : torch est long à charger

    return MangaOcr(force_cpu=force_cpu)
