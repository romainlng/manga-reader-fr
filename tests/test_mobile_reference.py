"""Traitements de l'appli autour des modèles (jumeaux Python du code Dart).

Les mêmes exemples sont dans app/test/local_text_test.dart."""

import math

from server.mobile import reference as ref
from server.translate import clean_for_translation

SCORES = {"▁": -1.0, "▁お": -2.0, "お": -3.0, "前": -3.0, "お前": -2.5, "は": -2.0,
          "猫": -4.0, "!": -3.0}


def test_ocr_decode_skips_special_and_hashes():
    vocab = ["[PAD]", "[UNK]", "[CLS]", "[SEP]", "猫", "##だ", "。"]
    assert ref.ocr_decode([2, 4, 5, 6, 3], vocab, {0, 1, 2, 3}) == "猫だ。"


def test_ocr_postprocess_like_manga_ocr():
    assert ref.ocr_postprocess("お 前\nは…") == "お前は．．．"
    assert ref.ocr_postprocess("OK!12") == "ＯＫ！１２"
    assert ref.ocr_postprocess("え・・・") == "え．．．"


def test_clean_is_same_as_server():
    for s in ["え\nっ！！！！", "そう……", "ふつう"]:
        assert ref.clean_for_translation(s) == clean_for_translation(s)


def test_unigram_picks_best_total_score():
    # « ▁お前は » : ▁ + お前 + は = -1 - 2.5 - 2 = -5.5 est mieux que
    # ▁お + 前 + は = -2 - 3 - 2 = -7.
    assert ref.unigram_pieces("お前は", SCORES) == ["▁", "お前", "は"]


def test_unigram_unknown_chars_merge_into_one_unk():
    assert ref.unigram_pieces("猫犬馬", SCORES) == ["▁", "猫", None]


def test_unigram_normalizes_fullwidth():
    assert ref.unigram_pieces("猫！", SCORES) == ["▁", "猫", "!"]


def test_marian_encode_and_decode():
    vocab = {"</s>": 0, "<unk>": 1, "▁": 2, "お前": 3, "は": 4, "<pad>": 5}
    assert ref.marian_encode("お前は犬", SCORES, vocab, unk_id=1, eos_id=0) == [2, 3, 4, 1, 0]
    tokens = ["</s>", "<unk>", "▁Tu", "▁es", "▁un", "▁chat", "."]
    assert ref.marian_decode([2, 3, 4, 5, 6, 0], tokens, {0, 1}) == "Tu es un chat."


def test_decode_detections_threshold_and_pixels():
    logit = math.log(0.9 / 0.1)  # sigmoïde = 0,9
    logits = [[-9.0, logit, -9.0], [-9.0, -9.0, -9.0]]
    boxes = [[0.5, 0.5, 0.2, 0.4], [0.1, 0.1, 0.1, 0.1]]
    out = ref.decode_detections(logits, boxes, 1000, 2000, ["bubble", "text_bubble", "text_free"])
    assert len(out) == 1
    x0, y0, x1, y1, score, kind = out[0]
    assert (round(x0), round(y0), round(x1), round(y1), kind) == (400, 600, 600, 1400, "text_bubble")
    assert abs(score - 0.9) < 1e-9
