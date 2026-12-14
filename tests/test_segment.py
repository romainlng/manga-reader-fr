from server.kana import has_kanji, is_kana_only, to_hiragana
from server.segment import words


def test_kana():
    assert to_hiragana("タベル・カー") == "たべる・かー"
    assert is_kana_only("ラーメン") and not is_kana_only("食べる")
    assert has_kanji("食べる") and not has_kanji("たべる")


def _surfaces(text):
    return [w.surface for w in words(text) if not w.is_punctuation]


def test_decoupe_simple():
    assert _surfaces("お前、何してるの？") == ["お前", "何", "してる", "の"]


def test_verbe_regroupe_avec_ses_auxiliaires():
    w = words("食べられなかった")[0]
    assert w.surface == "食べられなかった"
    assert w.head.base == "食べる"
    assert [a.base for a in w.aux] == ["られる", "ない", "た"]
    assert w.reading == "たべられなかった"
    d = w.to_dict()
    assert d["pos"] == "verbe"
    assert d["aux"][1]["meaning"] == "négation"


def test_forme_en_te_et_verbe_auxiliaire():
    assert _surfaces("本を読んでいる") == ["本", "を", "読んでいる"]
    assert _surfaces("見てください") == ["見てください"]
    assert _surfaces("行きたくない") == ["行きたくない"]


def test_nom_et_particule_restent_separes():
    assert _surfaces("ここは静かだね") == ["ここ", "は", "静かだ", "ね"]


def test_auxiliaire_seul_porte_son_role():
    da = [w for w in words("猫だ") if w.head.base == "だ"][0]
    assert da.to_dict()["grammar"] == "« c'est » (familier)"
