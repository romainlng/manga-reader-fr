"""Mesure le temps de réponse du serveur, vu du client.

    python scripts/bench_api.py data/eval/synth/000_v.png --n 20

Le serveur doit tourner (uvicorn server.api:app ...). Envoie la même image
N fois et affiche la médiane et le 90e centile (90 % des requêtes sont plus
rapides que ce temps), ainsi que la part de l'OCR dans le temps total.
"""

from __future__ import annotations

import argparse
import statistics
import time
from pathlib import Path

import httpx


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("image", type=Path)
    ap.add_argument("--url", default="http://127.0.0.1:8000")
    ap.add_argument("--n", type=int, default=20)
    ap.add_argument("--key-file", type=Path, default=Path("data/api_key.txt"))
    args = ap.parse_args()

    key = args.key_file.read_text(encoding="utf-8").strip()
    data = args.image.read_bytes()
    totals, ocr = [], []
    with httpx.Client(base_url=args.url, timeout=60) as client:
        for i in range(args.n + 1):
            t0 = time.perf_counter()
            r = client.post("/read", files={"image": (args.image.name, data)},
                            headers={"X-API-Key": key})
            r.raise_for_status()
            if i == 0:
                continue  # 1re requête ignorée : « échauffement »
            totals.append(1000 * (time.perf_counter() - t0))
            ocr.append(r.json()["timings_ms"]["ocr"])

    q = statistics.quantiles(totals, n=10)
    print(f"{args.n} requêtes : médiane {statistics.median(totals):.0f} ms, "
          f"90e centile {q[-1]:.0f} ms, dont OCR {statistics.median(ocr):.0f} ms (médiane)")


if __name__ == "__main__":
    main()
