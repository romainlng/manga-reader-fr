"""Tests de server/sm2.py.

Lancer depuis la racine du dépôt :  pytest
Un seul test :                       pytest -k update_ef
Plus de détails :                    pytest -v

Les tests marqués TODO attendent des valeurs que TU calcules à la main
(tableau de simulation) AVANT de lancer le code : c'est le code qui doit
retrouver tes chiffres, pas l'inverse.
"""

from datetime import date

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
    "q, delta",
    [
        (5, 0.1),
        (4, 0.0),
        # TODO : ajoute les lignes pour q = 3, 2, 1, 0.
    ],
)
def test_update_ef_delta(q, delta):
    # On part de 2.5 : assez haut pour que le plancher ne joue pas.
    assert update_ef(2.5, q) == pytest.approx(2.5 + delta)


def test_update_ef_floor():
    # TODO : une carte déjà au plancher qui reçoit q = 0 doit y rester.
    # Écris l'assert (utilise EF_MIN plutôt que le nombre en dur).
    pytest.fail("TODO : test du plancher à écrire")


# --- next_interval -----------------------------------------------------------


@pytest.mark.parametrize(
    "n, previous_interval, ef, expected",
    [
        # TODO : un cas pour n = 1, un pour n = 2, deux pour n >= 3
        # (dont un où I × EF n'est pas entier, pour fixer ton arrondi).
        # Exemple de format : (1, 0, 2.5, ???),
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
    # TODO : pars d'une carte avec n = 3, interval = 15, ef = 2.5,
    # révise-la avec q = 1, puis vérifie n, interval, ef et due.
    pytest.fail("TODO")


# Ta simulation papier : la même carte notée 5, 4, 3, 5, 1, 4, chaque
# révision ayant lieu le jour où la carte est due. Une ligne = l'état de
# la carte APRÈS la révision. Remplis le tableau à la main d'abord.
SIMULATION = [
    # (q, n, ef, interval)
    # TODO : 6 lignes, ex. (5, 1, ???, ???),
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
        # TODO : ajoute un assert sur card.due (utilise previous_due).


# --- is_due ------------------------------------------------------------------


def test_is_due():
    # TODO : trois cas (due hier, aujourd'hui, demain).
    pytest.fail("TODO")
