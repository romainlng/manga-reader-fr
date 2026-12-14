from server.dictionary.build import merge, parse_jmdict
from server.dictionary.lookup import entry_to_dict

from conftest import DATA


def test_parse_jmdict_lit_ecritures_lectures_et_langues():
    entries = {e.jmdict_seq: e for e in parse_jmdict(DATA / "jmdict_mini.xml")}
    taberu = entries[1358280]
    assert taberu.kanji == ["食べる", "喰べる"]
    assert taberu.kana == ["たべる"]
    assert taberu.common
    assert [s.lang for s in taberu.senses] == ["eng", "eng", "fre"]
    # Un sens sans <pos> reprend celui du sens précédent.
    assert taberu.senses[1].pos == ["Ichidan verb"]
    assert not entries[1002].common


def test_merge_enrichit_ignore_les_doublons_et_ajoute_les_nouveaux(jibiki_mini):
    entries, stats = merge(parse_jmdict(DATA / "jmdict_mini.xml"), jibiki_mini)
    assert stats["nouvelles"] == 1  # 猫
    assert stats["enrichies"] == 2  # お前 et 食べる
    assert stats["doublons_ignores"] == 1  # « Manger » = « manger »
    taberu = next(e for e in entries if e.jmdict_seq == 1358280)
    fr = [g for s in taberu.senses if s.lang == "fre" for g in s.glosses]
    assert fr == ["manger", "se nourrir"]
    assert len(entries) == 6


def test_lookup_departage_les_homographes_par_la_lecture(mini_dict):
    assert mini_dict.lookup("角", reading="つの")[0].kana == ["つの"]
    assert mini_dict.lookup("角", reading="カド")[0].kana == ["かど"]  # katakana accepté
    # Sans lecture, le mot courant passe en premier.
    assert mini_dict.lookup("角")[0].kana == ["かど"]


def test_lookup_essaie_la_forme_ecrite_puis_renvoie_vide(mini_dict):
    assert mini_dict.lookup("inconnu", surface="猫")[0].kanji == ["猫"]
    assert mini_dict.lookup("inconnu") == []


def test_entry_to_dict_prefere_le_francais_et_sinon_anglais(mini_dict):
    omae = entry_to_dict(mini_dict.lookup("お前")[0])
    assert omae["lang"] == "fr" and omae["senses"][0]["glosses"] == ["toi"]
    kado = entry_to_dict(mini_dict.lookup("角", reading="かど")[0])
    assert kado["lang"] == "en" and kado["senses"][0]["glosses"] == ["corner"]
