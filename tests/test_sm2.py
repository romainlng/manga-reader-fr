"""Tests de server/sm2.py.

Lancer depuis la racine du dépôt :  pytest
Un seul test :                      pytest -k update_ef
Plus de détails :                   pytest -v

Les tests marqués TODO attendent des valeurs que TU calcules à la main
(tableau de simulation) AVANT de lancer le code : c'est le code qui doit
retrouver tes chiffres, pas l'inverse.
"""

from datetime import date,timedelta

import pytest

from server.sm2 import EF_MIN, Card, is_due, next_interval, review, update_ef

TODAY = date(2027, 1, 1)


# --- Carte neuve (déjà écrits) -----------------------------------------------


def test_new_card_defaults():
    card = Card("あ", "a")
    assert card.n == 0
    assert card.interval == 0
    assert card.ef == pytest.approx(2.5)


# --- update_ef ---------------------------------------------------------------


@pytest.mark.parametrize(
    "q, delta", #formule du SM-2 de 
    [
        (5, 0.1),
        (4, 0.0),
        (3, -0.14),
        (2, -0.32),
        (1, -0.54),
        (0, -0.8)
    ],
)
def test_update_ef_delta(q, delta):
    # On part de 2.5 : assez haut pour que le plancher ne joue pas.
    assert update_ef(2.5, q) == pytest.approx(2.5 + delta)


def test_update_ef_floor():
    # une carte déjà au plancher qui reçoit q = 0 doit y rester.
    # EF ne descend jamais sous le plancher

    ef = update_ef(EF_MIN,0)
    assert ef == pytest.approx(EF_MIN)


# --- next_interval -----------------------------------------------------------


@pytest.mark.parametrize(
    "n, previous_interval, ef, expected",
    [
        # un cas pour n = 1, un pour n = 2, deux pour n >= 3
        # on arrondie I(n)*EF avec round

        (1, 0, 2.5, 1),
        (2, 1, 2.5, 6),
        (3, 6, 2.36, 14),
        (4, 14, 2.46, 34)
    ],
)
def test_next_interval(n, previous_interval, ef, expected):
    assert next_interval(n, previous_interval, ef) == expected


# --- review ------------------------------------------------------------------


@pytest.mark.parametrize("bad_q", [-1, 6, 2.5])
def test_review_rejects_bad_q(bad_q):
    with pytest.raises(ValueError):
        review(Card("あ"), bad_q, TODAY)


def test_review_does_not_modify_input():
    card = Card("あ", due=TODAY)
    review(card, 5, TODAY)
    assert card == Card("あ", due=TODAY)


def test_review_failure_resets_n_and_keeps_lowered_ef():
    # pars d'une carte avec n = 3, interval = 15, ef = 2.5,
    # révision avec q = 1, puis vérification de n, interval, ef et due.

    card = Card("あ", n=3, interval=15, ef=2.5)
    card = review(card,1,TODAY)
    
    assert card.n == 1
    assert card.interval == 1
    assert card.ef == pytest.approx(2.5-0.54)
    assert card.due == TODAY + timedelta(days=1)


# simulation papier : la même carte notée 5, 4, 3, 5, 1, 4, chaque
# révision ayant lieu le jour où la carte est due. Une ligne = l'état de
# la carte APRÈS la révision. Remplis le tableau à la main d'abord.
SIMULATION = [
    # (q, n, ef, interval), choix du EF d'après
    (5, 1, 2.6, 1),
    (4, 2, 2.6, 6),
    (3, 3, 2.46, 15),
    (5, 4, 2.56, 38),
    (1, 1, 2.02, 1),
    (4, 2, 2.02, 6)
]


def test_simulation():
    assert len(SIMULATION) == 6, "TODO : remplis le tableau SIMULATION"
    card = Card("あ", due=TODAY)
    for q, n, ef, interval in SIMULATION:
        previous_due = card.due
        card = review(card, q, card.due)
        assert card.n == n
        assert card.ef == pytest.approx(ef)
        assert card.interval == interval
        assert card.due == previous_due + timedelta(days=interval)


# --- is_due ------------------------------------------------------------------


def test_is_due():
    # trois cas (due hier, aujourd'hui, demain).
    card = Card("あ", due=TODAY)
    assert is_due(card,date(2027, 1, 1))

    card = Card("あ", due=TODAY)
    assert not is_due(card,date(2026, 12, 31)) 

    card = Card("あ", due=TODAY)
    assert is_due(card,date(2027, 1, 2))
