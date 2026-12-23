"""Prépare les fichiers de lecture à publier dans une release GitHub.

    python -m server.dictionary.build --public --jmdict data/raw/JMdict.gz \\
        --jibiki data/raw/jibiki.fr_jpn_fra.xml.gz
    python scripts/prepare_release.py

Prend les modèles de data/mobile/ et le dictionnaire data/dict_public.sqlite,
et écrit dans data/release/ tout ce qu'il faut déposer dans la release
« models-v1 » : les fichiers, LICENCES.txt et manifest.json. L'appli lit ce
manifeste (taille et empreinte SHA-256 de chaque fichier) pour savoir quoi
télécharger : voir app/lib/local/model_download.dart.

Ne publie rien : le dépôt dans la release se fait à la main (docs/play-store.md).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DICT = "dict.sqlite"
# Même liste que modelFiles dans app/lib/local/model_files.dart.
MODELS = [
    "detector.onnx", "detector.json",
    "ocr_encoder.onnx", "ocr_decoder.onnx", "ocr.json",
    "mt_encoder.onnx", "mt_decoder.onnx", "mt.json",
]
NOTICE = """Fichiers de lecture de Yonde (https://github.com/romainlng/manga-reader-fr)

detector.onnx, detector.json
  comic-text-and-bubble-detector, par ogkalu. Apache License 2.0 (texte ci-dessous).
  https://huggingface.co/ogkalu/comic-text-and-bubble-detector
  Modification : converti en ONNX.

ocr_encoder.onnx, ocr_decoder.onnx, ocr.json
  manga-ocr, par kha-white. Apache License 2.0 (texte ci-dessous).
  https://huggingface.co/kha-white/manga-ocr-base
  Modifications : converti en ONNX, quantifié en int8.

mt_encoder.onnx, mt_decoder.onnx, mt.json
  opus-mt-ja-fr, par Helsinki-NLP (OPUS-MT). Apache License 2.0 (texte ci-dessous).
  https://huggingface.co/Helsinki-NLP/opus-mt-ja-fr
  Modifications : converti en ONNX, quantifié en int8.

dict.sqlite
  Fusion de JMdict et de Jibiki, sous licence CC BY-SA 4.0
  (https://creativecommons.org/licenses/by-sa/4.0/).
  Ce fichier utilise le dictionnaire JMdict, propriété de l'Electronic
  Dictionary Research and Development Group, conformément à la licence du
  groupe : https://www.edrdg.org/edrdg/license.html
  Les traductions françaises viennent de Jibiki (CC0, https://jibiki.fr/data/)
  et, pour les mots courants, de Yonde : rédigées par une IA à partir de JMdict,
  sous CC BY-SA 4.0 (server/dictionary/francais.tsv).

======================================================================

"""


def sha256(path: Path) -> str:
    with open(path, "rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def check_public(path: Path) -> None:
    """Refuse un dictionnaire qui contient le français de JMdict."""
    con = sqlite3.connect(path)
    try:
        n = con.execute(
            "SELECT count(*) FROM sense WHERE source = 'jmdict' AND lang <> 'eng'").fetchone()[0]
    finally:
        con.close()
    if n:
        raise SystemExit(f"{path} contient {n} sens français de JMdict, non redistribuables : "
                         "reconstruis-le avec python -m server.dictionary.build --public")


def prepare(mobile: Path, dictionary: Path, out: Path) -> dict:
    sources = {name: mobile / name for name in MODELS} | {DICT: dictionary}
    missing = [str(p) for p in sources.values() if not p.exists()]
    if missing:
        raise SystemExit("Fichiers absents : " + ", ".join(missing))
    check_public(dictionary)
    out.mkdir(parents=True, exist_ok=True)
    files = []
    for name, src in sources.items():
        shutil.copyfile(src, out / name)
        files.append({"name": name, "size": src.stat().st_size, "sha256": sha256(out / name)})
    manifest = {"files": files}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=1), "utf-8")
    apache = (ROOT / "app/assets/legal/apache-2.0.txt").read_text("utf-8")
    (out / "LICENCES.txt").write_text(NOTICE + apache, "utf-8")
    return manifest


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--mobile", type=Path, default=ROOT / "data/mobile")
    ap.add_argument("--dict", type=Path, default=ROOT / "data/dict_public.sqlite")
    ap.add_argument("--out", type=Path, default=ROOT / "data/release")
    args = ap.parse_args()
    manifest = prepare(args.mobile, args.dict, args.out)
    total = sum(f["size"] for f in manifest["files"])
    print(f"{len(manifest['files'])} fichiers, {total / 1e6:.0f} Mo, prêts dans {args.out} "
          "(avec manifest.json et LICENCES.txt).")


if __name__ == "__main__":
    main()
