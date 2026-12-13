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

from dataclasses import dataclass, field
from datetime import date

# TODO 1 — Constantes de l'algorithme.
# Remplace chaque None par la bonne valeur. Les nommer évite les « nombres
# magiques » dispersés dans le code : si tu veux tester une variante plus
# tard, tu ne changes qu'une ligne.
EF_INITIAL: float = None  # EF d'une carte neuve
EF_MIN: float = None  # plancher de l'EF
Q_MIN: int = 0  # note la plus basse possible
Q_MAX: int = 5  # note la plus haute possible
Q_PASS: int = None  # en dessous de cette note, la carte est considérée oubliée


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
    # TODO 2 — Quand EF_INITIAL aura une valeur, vérifie que Card("あ").ef
    # la prend bien (rien à écrire ici, c'est déjà relié).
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

    Exemple : update_ef(2.5, 5) renvoie 2.6.
    """
    # TODO 3 — Écris la formule f(q, EF) de Woźniak (étape 5 de l'article).
    # Indices :
    #   - Tu as trouvé les écarts à la main (+0,1 pour q=5, ...). Avant de
    #     coder, vérifie que ta formule redonne TOUS les écarts du test
    #     test_update_ef_delta, pas seulement ceux de q=5 et q=4.
    #   - Pense au plancher : à quel moment l'appliquer ? max() ou min() ?
    raise NotImplementedError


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
    # TODO 4 — Trois cas selon n (relis ton résumé : J+1, J+6, puis ...).
    # Question à trancher, et à justifier dans un commentaire :
    #   I × EF n'est presque jamais entier. round() ou math.ceil() ?
    #   Calcule à la main 6 × 2,5 et 15 × 2,36 : quel arrondi donne quoi,
    #   et lequel te semble le plus prudent pour la mémoire ?
    raise NotImplementedError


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
    # TODO 5 — Valide q d'abord (le test test_review_rejects_bad_q est déjà
    # écrit). Mot-clé : raise ValueError(...). Attention, True est un int
    # en Python : à toi de voir si tu t'en soucies.
    #
    # TODO 6 — Les deux branches :
    #   - réussite (q >= Q_PASS) : que deviennent n et interval ?
    #   - échec (q < Q_PASS) : que deviennent n et interval ? Et l'EF ?
    #
    # Question à trancher, et à justifier dans un commentaire :
    #   pour calculer I(n) = I(n-1) × EF, prends-tu l'EF AVANT ou APRÈS
    #   update_ef ? Relis l'ordre des étapes dans l'article de Woźniak.
    #   Ta simulation papier doit suivre le même choix que ton code.
    #
    # Outils :
    #   - dataclasses.replace(card, n=..., ef=...) renvoie une copie de
    #     `card` avec seulement ces champs changés (import à ajouter).
    #   - datetime.timedelta(days=k) : today + timedelta(days=k) est la
    #     date dans k jours.
    raise NotImplementedError


def is_due(card: Card, today: date) -> bool:
    """True si la carte est à réviser le jour `today` (ou en retard)."""
    # TODO 7 — Une ligne. Les objets date se comparent avec <, <=, ==.
    raise NotImplementedError
