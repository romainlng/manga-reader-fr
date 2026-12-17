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

import numpy as np  # noqa: E402

from server.mobile.decoders import greedy_generate  # noqa: E402
from server.mobile.decoders import MarianDecoderStep, MarianEncoder, OcrDecoderStep, OcrEncoder  # noqa: E402
from server.mobile.export import export_marian, export_ocr, ort_greedy, quantize_int8  # noqa: E402

# Départ et fin, comme manga-ocr ([CLS] = 2, [SEP] = 3).
START, EOS = 2, 3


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
    return transformers.VisionEncoderDecoderModel(cfg).eval()


@pytest.fixture(scope="module")
def tiny_marian():
    torch.manual_seed(0)
    cfg = transformers.MarianConfig(
        vocab_size=80, d_model=32, encoder_layers=2, decoder_layers=2,
        encoder_attention_heads=4, decoder_attention_heads=4, encoder_ffn_dim=64,
        decoder_ffn_dim=64, pad_token_id=79, eos_token_id=0, decoder_start_token_id=79,
        max_position_embeddings=64)
    return transformers.MarianMTModel(cfg).eval()


def test_ocr_step_by_step_equals_generate(tiny_ocr):
    pixels = torch.rand(1, 3, 224, 224)
    ref = tiny_ocr.generate((pixels - 0.5) / 0.5, max_length=33, num_beams=1, do_sample=False)
    with torch.inference_mode():
        ck, cv = OcrEncoder(tiny_ocr, [0.5] * 3, [0.5] * 3)(pixels)
    ours = greedy_generate(OcrDecoderStep(tiny_ocr, 32), ck, cv, START, EOS, head_dim=12)
    assert [START] + ours == [t for t in ref[0].tolist() if t != EOS]


def test_marian_step_by_step_equals_generate(tiny_marian):
    ids = torch.tensor([[5, 6, 7, 8, 0]])
    ref = tiny_marian.generate(ids, max_length=20, num_beams=1, do_sample=False,
                               bad_words_ids=[[79]])[0].tolist()
    with torch.inference_mode():
        ck, cv = MarianEncoder(tiny_marian)(ids)
    ours = greedy_generate(MarianDecoderStep(tiny_marian, 32), ck, cv, 79, 0, head_dim=8)
    # generate s'arrête à 20 morceaux (et force la fin) : on compare le début.
    assert ([79] + ours)[:19] == ref[:19]


def _sessions(folder, prefix, suffix):
    opts = ort.SessionOptions()
    return [ort.InferenceSession(str(folder / f"{prefix}_{part}.{suffix}.onnx"), opts)
            for part in ("encoder", "decoder")]


def test_ocr_onnx_and_int8(tiny_ocr, tmp_path):
    info = export_ocr(tiny_ocr, [0.5] * 3, [0.5] * 3, tmp_path, max_len=32)
    assert info["encoder_len"] == 197  # 14 x 14 carrés + 1 jeton [CLS]
    pixels = torch.rand(1, 3, 224, 224)
    with torch.inference_mode():
        ck, cv = OcrEncoder(tiny_ocr, [0.5] * 3, [0.5] * 3)(pixels)
    ref = greedy_generate(OcrDecoderStep(tiny_ocr, 32), ck, cv, START, EOS, head_dim=12)
    enc, dec = _sessions(tmp_path, "ocr", "fp32")
    got = ort_greedy(enc, dec, {"pixels": pixels.numpy()}, START, EOS, info)
    assert got == ref
    for part in ("encoder", "decoder"):
        quantize_int8(tmp_path / f"ocr_{part}.fp32.onnx", tmp_path / f"ocr_{part}.int8.onnx")
    enc, dec = _sessions(tmp_path, "ocr", "int8")
    out = ort_greedy(enc, dec, {"pixels": pixels.numpy()}, START, EOS, info)
    assert len(out) <= 32  # tourne ; la justesse se mesure sur le vrai modèle


def test_marian_onnx_variable_length(tiny_marian, tmp_path):
    info = export_marian(tiny_marian, tmp_path, max_len=32)
    enc, dec = _sessions(tmp_path, "mt", "fp32")
    for ids in ([[5, 6, 0]], [[9, 10, 11, 12, 13, 14, 15, 0]]):
        t = torch.tensor(ids)
        with torch.inference_mode():
            ck, cv = MarianEncoder(tiny_marian)(t)
        ref = greedy_generate(MarianDecoderStep(tiny_marian, 32), ck, cv, 79, 0, head_dim=8)
        got = ort_greedy(enc, dec, {"input_ids": np.array(ids, np.int64)}, 79, 0, info)
        assert got == ref
