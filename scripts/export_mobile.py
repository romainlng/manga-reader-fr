"""Prépare les modèles pour l'appli autonome (v2) et mesure ce qu'on perd.

    python scripts/export_mobile.py              # tout (≈ 10 min la 1re fois)
    python scripts/export_mobile.py ocr          # une seule brique : detect, ocr, mt, dict

À lancer sur le PC, depuis la racine du dépôt, après
pip install -e ".[ocr,mobile,dev]". Les modèles viennent de Hugging Face
(déjà dans le cache si le serveur a tourné).

Écrit dans data/mobile/ (jamais versionné) :
- detector.onnx                       détecteur de bulles RT-DETR-v2 (float32)
- ocr_encoder.onnx, ocr_decoder.onnx  manga-ocr, quantifié en int8
- mt_encoder.onnx, mt_decoder.onnx    opus-mt-ja-fr, quantifié en int8
- detector.json, ocr.json, mt.json    tailles, vocabulaires, numéros spéciaux
- dict.sqlite                         copie du dictionnaire JMdict + Jibiki
- rapport.md                          les mesures (ci-dessous)
Les versions float32 restent dans data/mobile/work/ pour comparer.

Mesures (sur tes pages de data/pages/, recadrées par le détecteur) :
- détecteur : nombre de bulles et recouvrement (IoU) ONNX vs transformers ;
- OCR : texte identique à manga-ocr d'origine ? taux d'erreur (CER) des
  versions float32 et int8 par rapport à l'original, temps par bulle ;
- traduction : même phrase qu'avec transformers ? temps par bulle.

Ensuite : scripts/push_models.ps1 copie data/mobile/ sur le téléphone.
"""

from __future__ import annotations

import argparse
import json
import shutil
import statistics
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # pour « import server »

from PIL import Image  # noqa: E402

from server.metrics import cer  # noqa: E402
from server.mobile import reference as ref  # noqa: E402

OUT = Path("data/mobile")
WORK = OUT / "work"
PAGES = Path("data/pages")
OCR_MODEL = "kha-white/manga-ocr-base"
MT_MODEL = "Helsinki-NLP/opus-mt-ja-fr"
OCR_MAX_LEN = 160  # caractères par bulle au plus (une longue bulle en fait ~80)
MT_MAX_LEN = 128  # morceaux de français au plus
IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp"}

report: list[str] = []


def say(line: str = "") -> None:
    print(line)
    report.append(line)


def session(path: Path):
    import onnxruntime as ort

    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 4  # comme un téléphone (4 grands cœurs)
    return ort.InferenceSession(str(path), opts)


def size_mb(*paths: Path) -> str:
    return f"{sum(p.stat().st_size for p in paths) / 1e6:.0f} Mo"


def load_pages(limit: int) -> list[Image.Image]:
    if not PAGES.exists():
        return []
    files = sorted(p for p in PAGES.iterdir() if p.suffix.lower() in IMAGE_EXT)[:limit]
    return [Image.open(p).convert("RGB") for p in files]


# ---------------------------------------------------------------- détecteur


def detector_pixels(page: Image.Image, size: int):
    """Comme l'appli : page redimensionnée en size x size, valeurs de 0 à 1."""
    import numpy as np

    small = page.resize((size, size), Image.Resampling.BILINEAR)
    return (np.asarray(small, np.float32) / 255).transpose(2, 0, 1)[None]


def detect_onnx(sess, page: Image.Image, info: dict):
    from server.bubbles import Box, postprocess

    logits, boxes = sess.run(None, {"pixels": detector_pixels(page, info["size"])})
    raw = ref.decode_detections(logits[0], boxes[0], page.width, page.height, info["labels"])
    return postprocess([Box(x0, y0, x1, y1, s, k) for x0, y0, x1, y1, s, k in raw],
                       page.width, page.height)


def export_detect(pages) -> None:
    from server.bubbles import DEFAULT_MODEL, RtDetrDetector, iou, postprocess
    from server.mobile.export import export_detector

    say("## Détecteur de bulles (RT-DETR-v2)")
    det = RtDetrDetector(DEFAULT_MODEL)
    det.model.to("cpu")
    det.device = "cpu"
    proc = det.processor
    size = proc.size["height"]
    norm = getattr(proc, "do_normalize", False)
    export_detector(det.model, WORK, size,
                    proc.image_mean if norm else None, proc.image_std if norm else None)
    shutil.copy(WORK / "detector.fp32.onnx", OUT / "detector.onnx")
    info = {"size": size, "labels": [det.labels[i] for i in sorted(det.labels)],
            "threshold": 0.25}
    (OUT / "detector.json").write_text(json.dumps(info, ensure_ascii=False, indent=1), "utf-8")
    say(f"- Taille : {size_mb(OUT / 'detector.onnx')} (float32, entrée {size} x {size})")

    sess = session(OUT / "detector.onnx")
    counts, ious, times = [0, 0], [], []
    for page in pages:
        want = postprocess(det(page), page.width, page.height)
        t0 = time.perf_counter()
        got = detect_onnx(sess, page, info)
        times.append(time.perf_counter() - t0)
        counts[0] += len(want)
        counts[1] += len(got)
        ious += [max((iou(w, g) for g in got), default=0.0) for w in want]
    if pages:
        say(f"- {len(pages)} pages : {counts[0]} bulles (transformers) contre {counts[1]} (ONNX)")
        say(f"- Recouvrement moyen des cadres (IoU) : {statistics.mean(ious or [0]):.3f}")
        say(f"- Temps ONNX sur le PC : {statistics.median(times):.2f} s par page")
    say()


# ---------------------------------------------------------------- OCR


def ocr_pixels(crop: Image.Image, size: int):
    """Comme manga-ocr et l'appli : niveaux de gris, size x size, de 0 à 1."""
    import numpy as np

    gray = crop.convert("L").convert("RGB").resize((size, size), Image.Resampling.BILINEAR)
    return (np.asarray(gray, np.float32) / 255).transpose(2, 0, 1)[None]


def bubble_crops(pages, limit: int = 40) -> list[Image.Image]:
    """Bulles réelles : les pages découpées par le détecteur ONNX."""
    det_json = OUT / "detector.json"
    if not pages or not det_json.exists():
        return []
    info = json.loads(det_json.read_text("utf-8"))
    sess = session(OUT / "detector.onnx")
    crops = []
    for page in pages:
        for b in detect_onnx(sess, page, info):
            crops.append(page.crop((int(b.x0), int(b.y0), int(b.x1), int(b.y1))))
    return crops[:limit]


def export_ocr(pages) -> list[str]:
    from manga_ocr import MangaOcr

    from server.mobile.export import export_ocr as do_export
    from server.mobile.export import ort_greedy, quantize_int8

    say("## OCR (manga-ocr)")
    mocr = MangaOcr(force_cpu=True)
    model, proc, tok = mocr.model, mocr.processor, mocr.tokenizer
    size = proc.size["height"]
    info = do_export(model, proc.image_mean, proc.image_std, WORK, OCR_MAX_LEN, size)
    for part in ("encoder", "decoder"):
        quantize_int8(WORK / f"ocr_{part}.fp32.onnx", OUT / f"ocr_{part}.onnx")
    cfg = model.config
    info.update({
        "start": cfg.decoder_start_token_id, "eos": cfg.eos_token_id,
        "special": sorted(tok.all_special_ids),
        "vocab": tok.convert_ids_to_tokens(list(range(len(tok)))),
    })
    (OUT / "ocr.json").write_text(json.dumps(info, ensure_ascii=False), "utf-8")
    n_param = sum(p.numel() for p in model.parameters()) / 1e6
    n_dec = sum(p.numel() for p in model.decoder.parameters()) / 1e6
    say(f"- Paramètres : {n_param:.0f} M, dont décodeur {n_dec:.0f} M "
        f"({info['layers']} couches, {info['heads']} têtes)")
    fp32 = [WORK / f"ocr_{p}.fp32.onnx" for p in ("encoder", "decoder")]
    int8 = [OUT / f"ocr_{p}.onnx" for p in ("encoder", "decoder")]
    say(f"- Taille : float32 {size_mb(*fp32)}, int8 {size_mb(*int8)}")

    crops = bubble_crops(pages)
    if not crops:
        say("- Pas de pages dans data/pages/ : mesure sautée.")
        say()
        return []
    special = set(info["special"])
    variants = {"float32": [session(p) for p in fp32], "int8": [session(p) for p in int8]}
    texts = {"origine": [], "float32": [], "int8": []}
    times = {"origine": [], "float32": [], "int8": []}
    for crop in crops:
        t0 = time.perf_counter()
        texts["origine"].append(mocr(crop))
        times["origine"].append(time.perf_counter() - t0)
        for name, (enc, dec) in variants.items():
            t0 = time.perf_counter()
            ids = ort_greedy(enc, dec, {"pixels": ocr_pixels(crop, size)},
                             info["start"], info["eos"], info)
            texts[name].append(ref.ocr_postprocess(ref.ocr_decode(ids, info["vocab"], special)))
            times[name].append(time.perf_counter() - t0)
    say(f"- {len(crops)} bulles de tes pages, comparées à manga-ocr d'origine (PyTorch) :")
    say("")
    say("| Version | Bulles identiques | CER vs origine | Temps médian (PC, 4 cœurs) |")
    say("|---|---|---|---|")
    for name in ("origine", "float32", "int8"):
        same = sum(a == b for a, b in zip(texts[name], texts["origine"]))
        c = cer(texts[name], texts["origine"]) if name != "origine" else 0.0
        say(f"| {name} | {same}/{len(crops)} | {c:.1%} | {statistics.median(times[name]) * 1000:.0f} ms |")
    diffs = [(a, b) for a, b in zip(texts["origine"], texts["int8"]) if a != b][:5]
    if diffs:
        say("")
        say("Exemples de différences (origine → int8) :")
        for a, b in diffs:
            say(f"- {a} → {b}")
    say()
    return texts["origine"]


# ---------------------------------------------------------------- traduction


def export_mt(sentences: list[str]) -> None:
    import numpy as np
    import sentencepiece as spm
    import torch
    from huggingface_hub import hf_hub_download
    from transformers import MarianMTModel, MarianTokenizer

    from server.mobile.export import export_marian, ort_greedy, quantize_int8

    say("## Traduction (opus-mt-ja-fr)")
    model = MarianMTModel.from_pretrained(MT_MODEL).eval()
    tok = MarianTokenizer.from_pretrained(MT_MODEL)
    info = export_marian(model, WORK, MT_MAX_LEN)
    for part in ("encoder", "decoder"):
        quantize_int8(WORK / f"mt_{part}.fp32.onnx", OUT / f"mt_{part}.onnx")

    sp = spm.SentencePieceProcessor(model_file=hf_hub_download(MT_MODEL, "source.spm"))
    vocab = json.loads(Path(hf_hub_download(MT_MODEL, "vocab.json")).read_text("utf-8"))
    scores = {sp.IdToPiece(i): sp.GetScore(i) for i in range(sp.GetPieceSize())
              if not (sp.IsControl(i) or sp.IsUnknown(i) or sp.IsUnused(i))}
    tokens = [""] * (max(vocab.values()) + 1)
    for piece, i in vocab.items():
        tokens[i] = piece
    cfg = model.config
    info.update({
        "start": cfg.decoder_start_token_id, "eos": cfg.eos_token_id, "pad": cfg.pad_token_id,
        "unk": vocab.get("<unk>", tok.unk_token_id), "special": sorted(tok.all_special_ids),
        "pieces": scores, "tokens": tokens,
    })
    (OUT / "mt.json").write_text(json.dumps(info, ensure_ascii=False), "utf-8")
    fp32 = [WORK / f"mt_{p}.fp32.onnx" for p in ("encoder", "decoder")]
    int8 = [OUT / f"mt_{p}.onnx" for p in ("encoder", "decoder")]
    say(f"- Taille : float32 {size_mb(*fp32)}, int8 {size_mb(*int8)}")

    sentences = [ref.clean_for_translation(s) for s in sentences if s.strip()][:20] or [
        "お前は何をしているんだ", "猫を食べた", "ありがとう、また明日ね！", "これは俺のせいじゃない…"]
    same_tok = sum(
        ref.marian_encode(s, scores, vocab, info["unk"], info["eos"]) == tok(s).input_ids
        for s in sentences)
    say(f"- Découpage SentencePiece de l'appli identique à transformers : {same_tok}/{len(sentences)}")
    enc8, dec8 = (session(p) for p in int8)
    same, times, rows = 0, [], []
    special = set(info["special"])
    for s in sentences:
        ids = ref.marian_encode(s, scores, vocab, info["unk"], info["eos"])
        with torch.inference_mode():
            want = tok.decode(model.generate(torch.tensor([ids]), num_beams=1, do_sample=False,
                                             max_new_tokens=MT_MAX_LEN)[0],
                              skip_special_tokens=True)
            beam = tok.decode(model.generate(torch.tensor([ids]), num_beams=4,
                                             max_new_tokens=MT_MAX_LEN)[0],
                              skip_special_tokens=True)
        t0 = time.perf_counter()
        out = ort_greedy(enc8, dec8, {"input_ids": np.array([ids], np.int64)}, info["start"], info["eos"], info)
        times.append(time.perf_counter() - t0)
        got = ref.marian_decode(out, tokens, special)
        same += got == want
        rows.append((s, beam, got))
    say(f"- Traduction int8 identique à transformers (glouton) : {same}/{len(sentences)} ; "
        f"temps médian {statistics.median(times) * 1000:.0f} ms (PC, 4 cœurs)")
    say("")
    say("| Japonais | Serveur v1 (faisceau de 4) | Téléphone (int8, glouton) |")
    say("|---|---|---|")
    for s, beam, got in rows[:8]:
        say(f"| {s} | {beam} | {got} |")
    say()


# ---------------------------------------------------------------- dictionnaire


def export_dict() -> None:
    src = Path("data/dict.sqlite")
    say("## Dictionnaire")
    if not src.exists():
        say("- data/dict.sqlite absent : lance d'abord python -m server.dictionary.build")
        return
    shutil.copy(src, OUT / "dict.sqlite")
    say(f"- Copié : {size_mb(OUT / 'dict.sqlite')}")
    say()


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("parts", nargs="*", default=["detect", "ocr", "mt", "dict"],
                    choices=["detect", "ocr", "mt", "dict"])
    ap.add_argument("--pages", type=int, default=11, help="nombre de pages de data/pages/ à mesurer")
    args = ap.parse_args()
    WORK.mkdir(parents=True, exist_ok=True)
    say(f"# Rapport d'export pour le téléphone ({time.strftime('%d/%m/%Y %H:%M')})")
    say()
    pages = load_pages(args.pages)
    texts: list[str] = []
    if "detect" in args.parts:
        export_detect(pages)
    if "ocr" in args.parts:
        texts = export_ocr(pages)
    if "mt" in args.parts:
        export_mt(texts)
    if "dict" in args.parts:
        export_dict()
    (OUT / "rapport.md").write_text("\n".join(report) + "\n", "utf-8")
    print(f"\nRapport : {OUT / 'rapport.md'}. Étape suivante : scripts\\push_models.ps1")


if __name__ == "__main__":
    main()
