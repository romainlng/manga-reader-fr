"""Détection des bulles de texte sur une page de manga.

Pourquoi : manga-ocr lit UN bloc de texte à la fois. Face à une page entière
ou à plusieurs bulles, il invente une phrase plausible. On trouve donc d'abord
chaque zone de texte, puis on la lit seule.

Le modèle : ogkalu/comic-text-and-bubble-detector (licence Apache-2.0),
un RT-DETR-v2 (détecteur d'objets à base de Transformer, backbone ResNet-50)
entraîné sur ~11 000 pages de manga, webtoon, manhua et comics. Il renvoie
des cadres de trois classes :
- « bubble »      : le contour de la bulle (on ne s'en sert pas) ;
- « text_bubble » : le texte à l'intérieur d'une bulle  -> on le garde ;
- « text_free »   : le texte hors bulle (narration, pensées) -> on le garde.

Ce fichier contient :
1. des fonctions pures (filtrer, fusionner, ordonner les cadres), testées sans
   PyTorch ;
2. le chargement du vrai modèle (load_detector), qui n'a lieu que sur le PC.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from functools import lru_cache
from typing import Protocol

from PIL import Image

# Modifiable sans toucher au code : set MANGA_DETECTOR=autre/modele
DEFAULT_MODEL = "ogkalu/comic-text-and-bubble-detector"
TEXT_KINDS = ("text_bubble", "text_free")
MIN_SCORE = 0.4  # en dessous, le modèle hésite trop (réglé avec scripts/eval_detect.py)


@dataclass(frozen=True)
class Box:
    """Un cadre en pixels de l'image : (x0, y0) en haut à gauche, (x1, y1) en bas à droite."""

    x0: float
    y0: float
    x1: float
    y1: float
    score: float = 1.0
    kind: str = "text_bubble"

    @property
    def width(self) -> float:
        return self.x1 - self.x0

    @property
    def height(self) -> float:
        return self.y1 - self.y0

    @property
    def area(self) -> float:
        return max(0.0, self.width) * max(0.0, self.height)

    def shifted(self, dx: float, dy: float) -> "Box":
        """Le même cadre, décalé (pour repasser d'une page recadrée à la photo entière)."""
        return Box(self.x0 + dx, self.y0 + dy, self.x1 + dx, self.y1 + dy, self.score, self.kind)

    def to_fractions(self, width: int, height: int) -> list[float]:
        """Cadre en fractions de 0 à 1 de l'image (le format qu'attend /read)."""
        return [
            round(min(max(self.x0 / width, 0.0), 1.0), 4),
            round(min(max(self.y0 / height, 0.0), 1.0), 4),
            round(min(max(self.x1 / width, 0.0), 1.0), 4),
            round(min(max(self.y1 / height, 0.0), 1.0), 4),
        ]


class BubbleDetector(Protocol):
    """Tout objet qui prend une image PIL et renvoie des cadres bruts (non triés).

    Les tests utilisent un faux détecteur : pas besoin du modèle en CI.
    """

    def __call__(self, image: Image.Image) -> list[Box]: ...


# ---------------------------------------------------------------- fonctions pures


def iou(a: Box, b: Box) -> float:
    """Intersection sur union : 0 = disjoints, 1 = identiques."""
    w = min(a.x1, b.x1) - max(a.x0, b.x0)
    h = min(a.y1, b.y1) - max(a.y0, b.y0)
    if w <= 0 or h <= 0:
        return 0.0
    inter = w * h
    return inter / (a.area + b.area - inter)


def _inside_ratio(small: Box, big: Box) -> float:
    """Part de `small` couverte par `big` (1 = entièrement dedans)."""
    w = min(small.x1, big.x1) - max(small.x0, big.x0)
    h = min(small.y1, big.y1) - max(small.y0, big.y0)
    if w <= 0 or h <= 0 or small.area == 0:
        return 0.0
    return w * h / small.area


def remove_duplicates(boxes: list[Box], overlap: float = 0.6) -> list[Box]:
    """Garde un seul cadre quand deux cadres désignent le même texte.

    RT-DETR produit peu de doublons (pas besoin de NMS en théorie), mais un même
    texte peut sortir en « text_bubble » ET en « text_free », ou un petit cadre
    peut être inclus dans un grand. On garde le plus sûr (score le plus haut).
    """
    kept: list[Box] = []
    for b in sorted(boxes, key=lambda b: b.score, reverse=True):
        if all(iou(b, k) < overlap and _inside_ratio(b, k) < 0.8 for k in kept):
            kept.append(b)
    return kept


def reading_order(boxes: list[Box]) -> list[Box]:
    """Trie les cadres dans l'ordre de lecture japonais : de droite à gauche,
    puis de haut en bas.

    Méthode (une heuristique simple, sans détecter les cases) :
    1. on prend le cadre le plus haut restant ;
    2. sa « rangée » = les cadres dont le haut est au-dessus du milieu de ce
       cadre (ils sont à peu près à la même hauteur) ;
    3. dans la rangée, on lit de droite à gauche ;
    4. on recommence avec les cadres restants.

    Limite connue : sur une page où une grande case à droite est à côté de deux
    petites cases empilées à gauche, l'ordre peut être faux. L'utilisateur
    touche la bulle qu'il veut : l'ordre sert surtout au bouton « Suivante ».
    """
    rest = sorted(boxes, key=lambda b: b.y0)
    ordered: list[Box] = []
    while rest:
        top = rest[0]
        limit = top.y0 + top.height / 2
        row = [b for b in rest if b.y0 < limit]
        row.sort(key=lambda b: (b.x0 + b.x1) / 2, reverse=True)  # droite d'abord
        ordered.extend(row)
        rest = [b for b in rest if b.y0 >= limit]
    return ordered


def pad(box: Box, width: int, height: int, ratio: float = 0.1) -> Box:
    """Agrandit un peu le cadre : manga-ocr lit mieux avec une petite marge
    blanche autour du texte (il a été entraîné ainsi), et un cadre trop serré
    peut couper le bord d'un caractère ou les furigana."""
    m = ratio * min(box.width, box.height)
    return Box(
        max(0.0, box.x0 - m), max(0.0, box.y0 - m),
        min(float(width), box.x1 + m), min(float(height), box.y1 + m),
        box.score, box.kind,
    )


def postprocess(raw: list[Box], width: int, height: int, min_score: float = MIN_SCORE) -> list[Box]:
    """Cadres bruts du modèle -> zones de texte propres, avec marge, dans l'ordre de lecture."""
    text = [b for b in raw if b.kind in TEXT_KINDS and b.score >= min_score and b.area > 0]
    return reading_order([pad(b, width, height) for b in remove_duplicates(text)])


# ---------------------------------------------------------------- vrai modèle


class RtDetrDetector:
    """Enveloppe du modèle RT-DETR-v2 (bibliothèque transformers)."""

    def __init__(self, model_id: str = DEFAULT_MODEL, threshold: float = 0.25) -> None:
        import torch  # import tardif : torch est long à charger
        from transformers import AutoImageProcessor, AutoModelForObjectDetection

        self._torch = torch
        self.processor = AutoImageProcessor.from_pretrained(model_id)
        self.model = AutoModelForObjectDetection.from_pretrained(model_id).eval()
        self.device = "cuda" if torch.cuda.is_available() else "cpu"
        self.model.to(self.device)
        self.labels = self.model.config.id2label  # {0: "bubble", 1: "text_bubble", 2: "text_free"}
        # Seuil bas ici ; le vrai filtre (MIN_SCORE) est dans postprocess,
        # pour pouvoir le régler sans relancer le modèle.
        self.threshold = threshold

    def __call__(self, image: Image.Image) -> list[Box]:
        torch = self._torch
        image = image.convert("RGB")
        # Le processeur redimensionne la page en 640 x 640 et la met en tenseur.
        inputs = self.processor(images=image, return_tensors="pt").to(self.device)
        with torch.inference_mode():  # pas de calcul de gradients : plus rapide
            outputs = self.model(**inputs)
        # Remet les cadres à l'échelle de la vraie image (hauteur, largeur).
        result = self.processor.post_process_object_detection(
            outputs, target_sizes=[(image.height, image.width)], threshold=self.threshold
        )[0]
        return [
            Box(*(float(v) for v in box), score=float(score), kind=self.labels[int(label)])
            for score, label, box in zip(result["scores"], result["labels"], result["boxes"])
        ]


@lru_cache(maxsize=1)
def load_detector() -> BubbleDetector:
    """Charge le détecteur une seule fois (le 1er appel télécharge ~170 Mo)."""
    return RtDetrDetector(os.environ.get("MANGA_DETECTOR", DEFAULT_MODEL))
