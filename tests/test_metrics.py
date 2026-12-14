import pytest

from server.metrics import cer, levenshtein


@pytest.mark.parametrize("a,b,d", [
    ("", "", 0), ("abc", "", 3), ("", "abc", 3), ("猫", "猫", 0),
    ("kitten", "sitting", 3), ("お前何", "お前", 1), ("食べる", "喰べる", 1),
])
def test_levenshtein(a, b, d):
    assert levenshtein(a, b) == d == levenshtein(b, a)


def test_cer_somme_avant_de_diviser():
    # 1 erreur sur 2 caractères + 0 sur 8 -> 1/10, pas la moyenne (25 %).
    assert cer(["猫x", "12345678"], ["猫犬", "12345678"]) == pytest.approx(0.1)


def test_cer_refuse_des_listes_de_tailles_differentes():
    with pytest.raises(ValueError):
        cer(["a"], ["a", "b"])
