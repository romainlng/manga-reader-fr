"""Mesures chiffrées des briques (voir le README, une mesure par brique)."""

from __future__ import annotations


def levenshtein(a: str, b: str) -> int:
    """Nombre minimal d'insertions, suppressions et remplacements pour passer de a à b.

    Programmation dynamique classique, sur deux lignes : d[j] = distance entre
    a[:i] et b[:j].
    """
    if len(a) < len(b):
        a, b = b, a
    previous = list(range(len(b) + 1))
    for i, ca in enumerate(a, start=1):
        current = [i]
        for j, cb in enumerate(b, start=1):
            current.append(min(
                previous[j] + 1,  # suppression de ca
                current[j - 1] + 1,  # insertion de cb
                previous[j - 1] + (ca != cb),  # remplacement (gratuit si égaux)
            ))
        previous = current
    return previous[-1]


def cer(predictions: list[str], references: list[str]) -> float:
    """Taux d'erreur par caractère (CER) sur un ensemble de bulles.

    CER = (somme des distances de Levenshtein) / (nombre total de caractères
    attendus). 0 = parfait ; 0,05 = 5 erreurs pour 100 caractères. Comme pour
    l'article de manga-ocr, on somme avant de diviser : une longue bulle pèse
    plus qu'une courte.
    """
    if len(predictions) != len(references):
        raise ValueError("autant de prédictions que de références attendues")
    total = sum(len(r) for r in references)
    if total == 0:
        raise ValueError("références vides")
    return sum(levenshtein(p, r) for p, r in zip(predictions, references)) / total
