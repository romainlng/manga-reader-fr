"""Export ONNX des modèles pour le téléphone, vérifié sur de TOUT PETITS
modèles aux poids aléatoires (mêmes architectures que manga-ocr et opus-mt).

Ces tests demandent torch, transformers, onnx et onnxruntime : ils sont
sautés en CI (où l'on n'installe pas PyTorch) et tournent sur le PC avec
pip install -e ".[ocr,mobile,dev]".
"""

import pytest

torch = pytest.importorskip("torch")
transformers = pytest.importorskip("transformers")
ort = pytest.importorskip("onnxruntime")
pytest.importorskip("onnx")


from server.mobile.decoders import torch_generate  # noqa: E402
from server.mobile.decoders import MarianDecoderStep, MarianEncoder, OcrDecoderStep, OcrEncoder  # noqa: E402
from server.mobile.export import export_marian, export_ocr, ort_generate, quantize_int8  # noqa: E402

# Départ et fin, comme manga-ocr ([CLS] = 2, [SEP] = 3).
START, EOS = 2, 3

# Réglages de recherche testés : glouton, et faisceau comme manga-ocr.
GREEDY = {"num_beams": 1, "max_length": 25}
OCR_BEAM = {"num_beams": 4, "no_repeat_ngram_size": 3, "length_penalty": 2.0,
            "early_stopping": True, "max_length": 25}
MT_BEAM = {"num_beams": 4, "length_penalty": 1.0, "early_stopping": False, "max_length": 25}


@pytest.fixture(scope="module")
def tiny_ocr():
    torch.manual_seed(0)
    enc = transformers.ViTConfig(hidden_size=32, num_hidden_layers=2, num_attention_heads=2,
                                 intermediate_size=64, image_size=224, patch_size=16)
    dec = transformers.BertConfig(vocab_size=50, hidden_size=48, num_hidden_layers=2,
                                  num_attention_heads=4, intermediate_size=96, is_decoder=True,
                                  add_cross_attention=True)
    cfg = transformers.VisionEncoderDecoderConfig.from_encoder_decoder_configs(enc, dec)
    cfg.decoder_start_token_id, cfg.eos_token_id, cfg.pad_token_id = START, EOS, 0
    model = transformers.VisionEncoderDecoderModel(cfg).eval()
    with torch.no_grad():  # fin de texte plus probable : des phrases de longueurs variées
        model.decoder.cls.predictions.bias[EOS] += 3.0
    return model


@pytest.fixture(scope="module")
def tiny_marian():
    torch.manual_seed(0)
    cfg = transformers.MarianConfig(
        vocab_size=80, d_model=32, encoder_layers=2, decoder_layers=2,
        encoder_attention_heads=4, decoder_attention_heads=4, encoder_ffn_dim=64,
        decoder_ffn_dim=64, pad_token_id=79, eos_token_id=0, decoder_start_token_id=79,
        max_position_embeddings=64)
    model = transformers.MarianMTModel(cfg).eval()
    with torch.no_grad():
        model.final_logits_bias[0, 0] += 2.5
        # <pad> jamais écrit : generate (masque après softmax) et l'appli
        # (masque avant) donnent alors les mêmes scores.
        model.final_logits_bias[0, 79] = float("-inf")
    return model


def _pixels(seed):
    torch.manual_seed(seed)
    return torch.rand(1, 3, 224, 224)


def _sentence(seed):
    torch.manual_seed(seed)
    ids = torch.randint(1, 79, (1, 3 + seed))
    ids[0, -1] = 0
    return ids


@pytest.mark.parametrize("search", [GREEDY, OCR_BEAM], ids=["glouton", "faisceau"])
def test_ocr_step_by_step_equals_generate(tiny_ocr, search):
    for seed in range(4):
        pixels = _pixels(seed)
        ref = tiny_ocr.generate((pixels - 0.5) / 0.5, do_sample=False, **search)[0].tolist()
        with torch.inference_mode():
            ck, cv = OcrEncoder(tiny_ocr, [0.5] * 3, [0.5] * 3)(pixels)
        ours = torch_generate(OcrDecoderStep(tiny_ocr, 32), ck, cv, START, EOS, 12, search)
        assert ours == [t for t in ref[1:] if t not in (EOS, 0)]


@pytest.mark.parametrize("search", [GREEDY, MT_BEAM], ids=["glouton", "faisceau"])
def test_marian_step_by_step_equals_generate(tiny_marian, search):
    for seed in range(4):
        ids = _sentence(seed)
        ref = tiny_marian.generate(ids, do_sample=False, bad_words_ids=[[79]], **search)[0].tolist()
        with torch.inference_mode():
            ck, cv = MarianEncoder(tiny_marian)(ids)
        # forced_eos : Marian impose la fin de texte au dernier morceau permis.
        ours = torch_generate(MarianDecoderStep(tiny_marian, 32), ck, cv, 79, 0, 8,
                              dict(search, forced_eos=True))
        assert ours == [t for t in ref[1:] if t not in (0, 79)]


def _sessions(folder, prefix, suffix):
    opts = ort.SessionOptions()
    return [ort.InferenceSession(str(folder / f"{prefix}_{part}.{suffix}.onnx"), opts)
            for part in ("encoder", "decoder")]


def test_ocr_onnx_and_int8(tiny_ocr, tmp_path):
    info = export_ocr(tiny_ocr, [0.5] * 3, [0.5] * 3, tmp_path, max_len=32)
    assert info["encoder_len"] == 197  # 14 x 14 carrés + 1 jeton [CLS]
    enc, dec = _sessions(tmp_path, "ocr", "fp32")
    for seed in range(3):
        pixels = _pixels(seed)
        with torch.inference_mode():
            ck, cv = OcrEncoder(tiny_ocr, [0.5] * 3, [0.5] * 3)(pixels)
        ref = torch_generate(OcrDecoderStep(tiny_ocr, 32), ck, cv, START, EOS, 12, OCR_BEAM)
        got = ort_generate(enc, dec, {"pixels": pixels.numpy()}, START, EOS, info, OCR_BEAM)
        assert got == ref
    for part in ("encoder", "decoder"):
        quantize_int8(tmp_path / f"ocr_{part}.fp32.onnx", tmp_path / f"ocr_{part}.int8.onnx")
    enc, dec = _sessions(tmp_path, "ocr", "int8")
    out = ort_generate(enc, dec, {"pixels": _pixels(0).numpy()}, START, EOS, info, OCR_BEAM)
    assert len(out) <= 32  # tourne ; la justesse se mesure sur le vrai modèle


def test_marian_onnx_variable_length(tiny_marian, tmp_path):
    info = export_marian(tiny_marian, tmp_path, max_len=32)
    enc, dec = _sessions(tmp_path, "mt", "fp32")
    search = dict(MT_BEAM, forced_eos=True)
    for seed in range(3):
        ids = _sentence(seed)
        with torch.inference_mode():
            ck, cv = MarianEncoder(tiny_marian)(ids)
        ref = torch_generate(MarianDecoderStep(tiny_marian, 32), ck, cv, 79, 0, 8, search)
        got = ort_generate(enc, dec, {"input_ids": ids.numpy()}, 79, 0, info, search)
        assert got == ref
