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


def test_parse_jibiki_ecritures_sens_et_nettoyage():
    from server.dictionary.build import parse_jibiki

    entries = list(parse_jibiki(DATA / "jibiki_mini.xml"))
    assert len(entries) == 3  # 白い n'a aucun sens rempli : ignoré
    taberu, ii, tele = entries
    assert taberu.kanji == ["食べる"] and taberu.kana == ["たべる"]
    assert [s.glosses for s in taberu.senses] == [["Manger"], ["Vivre de, gagner sa vie"]]
    assert taberu.senses[0].pos == ["verbe transitif"]
    assert ii.kanji == ["善い"] and ii.kana == ["いい"]
    # Mot en katakana : on garde テレジェニック, pas « てれじぇにっく ».
    assert tele.kanji == [] and tele.kana == ["テレジェニック"]
    assert tele.senses[0].glosses == ["Télégénique"]


def test_fusion_reelle_jmdict_et_jibiki():
    from server.dictionary.build import parse_jibiki

    entries, stats = merge(parse_jmdict(DATA / "jmdict_mini.xml"),
                           parse_jibiki(DATA / "jibiki_mini.xml"))
    taberu = next(e for e in entries if e.jmdict_seq == 1358280)
    fr = [g for s in taberu.senses if s.lang == "fre" for g in s.glosses]
    assert fr == ["manger", "Vivre de, gagner sa vie"]  # « Manger » = doublon
    assert stats["nouvelles"] == 2  # いい et テレジェニック absents du mini-JMdict


def test_francais_tsv_est_bien_forme():
    from server.dictionary.build import FRANCAIS, parse_francais

    lines = [x for x in FRANCAIS.read_text("utf-8").splitlines() if not x.startswith("#")]
    francais = parse_francais()
    assert len(francais) == len(lines) > 3000  # aucun numéro en double
    for seq, senses in francais.items():
        for s in senses:
            assert s.source == "yonde" and s.glosses[0] == s.glosses[0].strip() != "", seq
            assert s.glosses[0].count("(") == s.glosses[0].count(")"), seq


def test_apply_francais_remplace_le_francais_et_departage_les_homographes():
    from server.dictionary.build import apply_francais
    from server.dictionary.model import Entry, Sense

    koto = Entry(["琴"], ["こと"], [Sense(["koto"], "eng")], jmdict_seq=1)
    chose = Entry(["事"], ["こと"], [Sense(["thing"], "eng"), Sense(["Rare"], "fre", ["nom"])], jmdict_seq=2)
    out = apply_francais([koto, chose], {2: [Sense(["chose"], "fre", source="yonde")]})
    assert [e.jmdict_seq for e in out] == [2, 1]
    assert [s.glosses for s in out[0].senses] == [["chose"], ["thing"]]
    assert out[0].senses[0].pos == ["nom"]  # sert au découpage dans l'appli
