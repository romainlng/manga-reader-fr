"""Révision espacée : algorithme SM-2 (Piotr Woźniak, SuperMemo, 1987).

CODE À TROUS : les signatures, docstrings et tests sont en place,
les corps de fonctions sont à écrire (chercher « TODO »).

Référence : https://super-memory.com/english/ol/sm2.htm (« Algorithm SM-2 »).

Règle de conception : tout ici est PUR. Aucune fonction n'affiche, ne lit
le clavier, n'appelle date.today() ni ne modifie la carte reçue.
La date du jour est toujours passée en paramètre (`today`), ce qui rend
chaque test reproductible : le même appel donne toujours le même résultat.
"""

from __future__ import annotations


from dataclasses import dataclass, field, replace
from datetime import date, timedelta

# Constantes de l'algorithme.

EF_INITIAL: float = 2.5  # EF d'une carte neuve
EF_MIN: float = 1.3  # plancher de l'EF
Q_MIN: int = 0  # note la plus basse possible
Q_MAX: int = 5  # note la plus haute possible
Q_PASS: int = 3  # en dessous de cette note, la carte est considérée oubliée


@dataclass
class Card:
    """Une carte de révision et son état SM-2.

    Attributs :
        front : ce qu'on montre (ex. "あ").
        back : la réponse attendue (ex. "a").
        n : nombre de révisions RÉUSSIES d'affilée (0 pour une carte neuve).
        ef : facteur de facilité (E-Factor).
        interval : intervalle actuel, en jours entiers (0 pour une carte neuve).
        due : date de la prochaine révision.
    """

    front: str
    back: str = ""
    n: int = 0
    ef: float = field(default_factory=lambda: EF_INITIAL)
    interval: int = 0
    due: date = field(default_factory=date.today)


def update_ef(ef: float, q: int) -> float:
    """Nouvel EF après une réponse notée q.

    Args:
        ef : EF actuel de la carte.
        q : note de la réponse, entier de Q_MIN à Q_MAX.

    Returns:
        Le nouvel EF, jamais inférieur à EF_MIN.

    """
    return max(ef + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)) , EF_MIN)


def next_interval(n: int, previous_interval: int, ef: float) -> int:
    """Intervalle (en jours) avant la prochaine révision, après une réussite.

    Args:
        n : rang de la révision réussie qu'on vient de faire (1 pour la
            première réussite, 2 pour la deuxième, etc.).
        previous_interval : intervalle précédent, en jours.
        ef : EF à utiliser pour le calcul.

    Returns:
        Un nombre ENTIER de jours, au moins 1.
    """
    if n == 1:
        return 1
    elif n == 2:
        return 6
    return round(previous_interval*ef)


def review(card: Card, q: int, today: date) -> Card:
    """Applique une révision notée q à une carte, le jour `today`.

    Fonction pure : renvoie une NOUVELLE carte, `card` n'est pas modifiée.

    Args:
        card : la carte révisée.
        q : note de 0 (blanc total) à 5 (réponse parfaite).
        today : date de la révision.

    Returns:
        Nouvelle carte avec n, ef, interval et due mis à jour.

    Raises:
        ValueError : si q n'est pas un entier entre Q_MIN et Q_MAX.

    Ne gère PAS la répétition le jour même quand q < 4 : c'est le rôle de
    la boucle de session (le quiz), pas de l'algorithme.
    """
    if not isinstance(q, int) or not Q_MIN <= q <= Q_MAX:
        raise ValueError(f"q doit être entre {Q_MIN} et {Q_MAX}, reçu {q}")

    if q >= Q_PASS:
        # EF mis à jour AVANT le calcul de l'intervalle (choix de Romain)
        ef = update_ef(card.ef, q)
        n = card.n + 1
        interval = next_interval(n, card.interval, ef)
    else:
        # Oubli (convention B) : on repart à n = 1, révision demain, EF inchangé
        ef = update_ef(card.ef, q)
        n = 1
        interval = 1

    return replace(card, n=n, ef=ef, interval=interval,
                   due=today + timedelta(days=interval))



def is_due(card: Card, today: date) -> bool:
    """True si la carte est à réviser le jour `today` (ou en retard)."""
    return card.due <= today
