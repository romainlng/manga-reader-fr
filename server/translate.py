"""Traduction d'une bulle entière, du japonais vers le français.

Pourquoi : le dictionnaire donne le sens de chaque mot, mais pas celui de la
phrase. Pour un débutant, « お前は猫を食べた » = « toi / chat / manger (passé) »
ne suffit pas toujours : la traduction complète sert à VÉRIFIER ce qu'on a
compris (l'appli la cache par défaut).

Le modèle : Helsinki-NLP/opus-mt-ja-fr (licence Apache-2.0), un Transformer
encodeur-décodeur de la famille MarianMT, ~76 M de paramètres (~300 Mo en
float32). Il a été entraîné sur les corpus libres OPUS (sous-titres de films,
phrases Tatoeba…) : BLEU 33,6 sur Tatoeba ja→fr. C'est une traduction
DIRECTE japonais → français, sans passer par l'anglais.

Pourquoi ce modèle (vérifié le 17 déc. 2026) :
- petit : tourne vite sur le CPU du PC, et assez léger pour viser le téléphone
  en v2 (quantifié en int8, ~80 Mo) ;
- licence libre, compatible avec le dépôt MIT ;
- écartés : NLLB (CC BY-NC, usage non commercial seulement), TranslateGemma 4B
  (conditions Gemma, ~3 Go : trop gros pour le téléphone).

Limite connue : il traduit une phrase sans contexte (il ne voit ni l'image ni
les bulles d'avant), et le langage parlé des mangas (argot, onomatopées) est
loin de ses données d'entraînement. La traduction est une aide, pas une vérité.

Ce fichier contient :
1. une fonction pure (clean_for_translation), testée sans PyTorch ;
2. le chargement du vrai modèle (load_translator), qui n'a lieu que sur le PC.
"""

from __future__ import annotations

import os
import re
from functools import lru_cache
from typing import Protocol

# Modifiable sans toucher au code : set MANGA_TRANSLATOR=autre/modele
DEFAULT_MODEL = "Helsinki-NLP/opus-mt-ja-fr"

# Points de suspension et tirets étirés, fréquents dans les bulles : « …… », « ーーー ».
_REPEATS = re.compile(r"([…‥・ー～〜!！?？])\1{2,}")


class Translator(Protocol):
    """Tout objet qui prend un texte japonais et renvoie sa traduction.

    Les tests utilisent une fausse traduction : pas besoin du modèle en CI.
    """

    def __call__(self, text: str) -> str: ...


def clean_for_translation(text: str) -> str:
    """Prépare le texte lu par l'OCR pour le traducteur.

    - Les retours à la ligne et espaces viennent de la mise en page de la bulle
      (colonnes verticales), pas du sens : le japonais s'écrit sans espaces, on
      les retire. Sinon le modèle croit lire plusieurs phrases.
    - Une suite de 3 signes identiques ou plus (« ！！！ », « …… … ») est
      réduite à 2 : le modèle a rarement vu ces suites, elles le font bégayer.
    """
    text = re.sub(r"\s+", "", text)
    return _REPEATS.sub(r"\1\1", text)


# ---------------------------------------------------------------- vrai modèle


class MarianTranslator:
    """Enveloppe du modèle MarianMT (bibliothèque transformers)."""

    def __init__(self, model_id: str = DEFAULT_MODEL, num_beams: int = 4) -> None:
        import torch  # import tardif : torch est long à charger
        from transformers import MarianMTModel, MarianTokenizer

        self._torch = torch
        # Le tokenizer découpe le japonais en sous-mots (SentencePiece) et les
        # transforme en numéros ; il fait l'inverse pour le français.
        self.tokenizer = MarianTokenizer.from_pretrained(model_id)
        self.model = MarianMTModel.from_pretrained(model_id).eval()
        self.device = "cuda" if torch.cuda.is_available() else "cpu"
        self.model.to(self.device)
        # Recherche en faisceau : le décodeur garde les 4 meilleures phrases en
        # cours au lieu de choisir mot par mot (plus juste, un peu plus lent).
        self.num_beams = num_beams

    def __call__(self, text: str) -> str:
        text = clean_for_translation(text)
        if not text:
            return ""
        inputs = self.tokenizer([text], return_tensors="pt", truncation=True).to(self.device)
        with self._torch.inference_mode():  # pas de calcul de gradients : plus rapide
            out = self.model.generate(**inputs, num_beams=self.num_beams, max_new_tokens=128)
        return self.tokenizer.decode(out[0], skip_special_tokens=True).strip()


@lru_cache(maxsize=1)
def load_translator() -> Translator:
    """Charge le modèle une seule fois (téléchargé au 1er lancement, ~300 Mo)."""
    return MarianTranslator(os.environ.get("MANGA_TRANSLATOR", DEFAULT_MODEL))
