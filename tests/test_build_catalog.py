"""Catalogue d'histoires : notation 《》, nettoyage d'Aozora, lectures des mots."""

from scripts.build_catalog import (
    Ruby,
    clean_aozora,
    keep_surface_kana,
    parse_ruby,
    split_sentences,
    story_json,
    tokenize,
)


def test_parse_ruby_base_implicite_et_explicite():
    plain, rubies = parse_ruby("今日《きょう》は｜鬼ヶ島《おにがしま》へ")
    assert plain == "今日は鬼ヶ島へ"
    assert rubies == [Ruby(0, 2, "きょう"), Ruby(3, 6, "おにがしま")]


def test_split_sentences_garde_le_guillemet():
    assert split_sentences("「わあ、きれい！」ゆうたくんは笑った。また") == [
        "「わあ、きれい！」",
        "ゆうたくんは笑った。",
        "また",
    ]


def test_keep_surface_kana():
    assert keep_surface_kana("パン屋", "ぱんや") == "パンや"
    assert keep_surface_kana("食べます", "たべます") == "たべます"


def test_lecture_imposee_prime_sur_sudachi():
    text = "今日は雨です。"
    plain, rubies = parse_ruby("今日《こんにち》は雨です。")
    tokens = tokenize(plain, rubies)
    assert ["今日", "こんにち"] in tokens
    assert ["雨", "あめ"] in tokens
    assert "".join(t[0] for t in tokens) == text


def test_lecture_imposee_sur_deux_mots_les_fusionne():
    plain, rubies = parse_ruby("家族は四人《よにん》です。")
    assert ["四人", "よにん"] in tokenize(plain, rubies)


def test_story_json_paragraphes_et_phrases():
    story = story_json("t", "雨の日", "雨です。外で遊びたい。\n\n「つまらないなあ。」")
    assert story["title"] == "雨の日"
    assert len(story["paragraphs"]) == 2
    assert len(story["paragraphs"][0]) == 2


def test_clean_aozora():
    raw = "\n".join(
        [
            "手袋を買いに",
            "新美南吉",
            "",
            "-------------------------------------------------------",
            "【テキスト中に現れる記号について】",
            "《》：ルビ",
            "-------------------------------------------------------",
            "",
            "［＃５字下げ］一［＃「一」は中見出し］",
            "　寒い冬が北方から、狐《きつね》の親子の棲《す》んでいる森へもやって来ました。",
            "",
            "底本：「新美南吉童話集」岩波文庫",
            "入力：網迫",
        ]
    )
    title, body, notice = clean_aozora(raw)
    assert title == "手袋を買いに"
    assert "［＃" not in body and "【テキスト" not in body
    assert body.splitlines()[-1].startswith("　寒い冬")
    assert notice.startswith("底本：") and "入力：網迫" in notice
