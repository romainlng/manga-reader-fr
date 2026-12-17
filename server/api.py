"""API du serveur (FastAPI), à lancer sur le PC.

    uvicorn server.api:app --host 0.0.0.0 --port 8000

Points d'accès :
- GET  /health   : le serveur répond-il ? (sans clé)
- POST /read     : photo (multipart, champ « image ») + cadre de la bulle
                   (champ « box » = « x0,y0,x1,y1 » en fractions de 0 à 1,
                   facultatif) -> texte + mots
- POST /detect   : photo (multipart, champ « image ») + cadre de la page
                   (champ « box », facultatif) -> zones de texte (cadres en
                   fractions de la photo entière), dans l'ordre de lecture japonais
- POST /analyze  : texte JSON {"text": "..."} -> mots (pour corriger l'OCR à la main)
- POST /translate: texte JSON {"text": "..."} -> traduction française de la bulle

Sécurité : pas de comptes en v1. Chaque requête doit porter l'en-tête
« X-API-Key » avec la clé privée stockée dans data/api_key.txt (créée par
python -m server.keygen). Le téléphone et le PC doivent être sur le même Wi-Fi.
"""

from __future__ import annotations

import io
import os
import secrets
import time
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import Depends, FastAPI, File, Form, Header, HTTPException, UploadFile
from PIL import Image, ImageOps, UnidentifiedImageError
from pydantic import BaseModel, Field

from server.bubbles import BubbleDetector, load_detector, postprocess
from server.dictionary.lookup import DEFAULT_PATH, Dictionary
from server.ocr import OcrEngine, load_manga_ocr
from server.pipeline import Reader
from server.translate import Translator, load_translator

KEY_FILE = Path("data/api_key.txt")
MAX_IMAGE_BYTES = 10 * 1024 * 1024  # une photo de téléphone fait 2 à 6 Mo
MAX_TEXT_CHARS = 500


class TextIn(BaseModel):
    text: str = Field(min_length=1, max_length=MAX_TEXT_CHARS)


def read_api_key() -> str:
    """La clé vient de la variable d'environnement MANGA_API_KEY, sinon du fichier."""
    key = os.environ.get("MANGA_API_KEY") or (
        KEY_FILE.read_text(encoding="utf-8").strip() if KEY_FILE.exists() else ""
    )
    if len(key) < 16:
        raise RuntimeError("Clé d'accès absente ou trop courte : lance python -m server.keygen")
    return key


def parse_box(box: str, size: tuple[int, int]) -> tuple[int, int, int, int]:
    """« 0.1,0.2,0.5,0.6 » -> cadre en pixels (gauche, haut, droite, bas)."""
    try:
        x0, y0, x1, y1 = (float(v) for v in box.split(","))
    except ValueError:
        raise HTTPException(status_code=422, detail="box = x0,y0,x1,y1") from None
    if not (0 <= x0 < x1 <= 1 and 0 <= y0 < y1 <= 1):
        raise HTTPException(status_code=422, detail="box : fractions de 0 à 1, x0 < x1, y0 < y1")
    w, h = size
    return round(x0 * w), round(y0 * h), round(x1 * w), round(y1 * h)


def load_image(image: UploadFile) -> Image.Image:
    """Lit la photo envoyée par l'appli, remise à l'endroit."""
    data = image.file.read(MAX_IMAGE_BYTES + 1)
    if len(data) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="Image trop lourde (10 Mo max)")
    try:
        img = Image.open(io.BytesIO(data))
        img.load()
    except (UnidentifiedImageError, OSError):
        raise HTTPException(status_code=400, detail="Image illisible") from None
    # Une photo de téléphone est souvent stockée couchée, avec une étiquette
    # EXIF « à tourner de 90° » : on applique cette rotation avant tout.
    # Les cadres (box) sont donc toujours exprimés sur l'image remise à l'endroit.
    return ImageOps.exif_transpose(img)


def create_app(reader: Reader | None = None, api_key: str | None = None,
               ocr: OcrEngine | None = None,
               detector: BubbleDetector | None = None,
               translator: Translator | None = None) -> FastAPI:
    """Construit l'application. Les tests passent un faux OCR, un faux
    détecteur, une fausse traduction et une clé connue."""

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        # Chargement unique au démarrage : le modèle OCR met quelques secondes.
        app.state.api_key = api_key or read_api_key()
        app.state.reader = reader or Reader(
            ocr=ocr or load_manga_ocr(), dictionary=Dictionary(DEFAULT_PATH)
        )
        # En vrai (reader non fourni), on charge aussi le détecteur de bulles.
        app.state.detector = detector or (None if reader else load_detector())
        # Et le traducteur japonais -> français (opus-mt-ja-fr).
        app.state.translator = translator or (None if reader else load_translator())
        yield

    app = FastAPI(title="manga-reader-fr", lifespan=lifespan)

    def check_key(x_api_key: str = Header(default="")) -> None:
        # compare_digest : comparaison en temps constant, pour ne pas laisser
        # deviner la clé caractère par caractère en mesurant le temps de réponse.
        if not secrets.compare_digest(x_api_key.encode(), app.state.api_key.encode()):
            raise HTTPException(status_code=401, detail="Clé d'accès invalide")

    @app.get("/health")
    def health() -> dict:
        return {"ok": True}

    @app.post("/analyze", dependencies=[Depends(check_key)])
    def analyze(body: TextIn) -> dict:
        t0 = time.perf_counter()
        result = app.state.reader.analyze_text(body.text)
        result["timings_ms"]["total"] = round((time.perf_counter() - t0) * 1000, 1)
        return result

    @app.post("/translate", dependencies=[Depends(check_key)])
    def translate(body: TextIn) -> dict:
        # Route séparée de /read : l'appli ne la demande que pour la bulle
        # ouverte, et la lecture des mots s'affiche sans attendre la traduction.
        if app.state.translator is None:
            raise HTTPException(status_code=503, detail="Traducteur non chargé")
        t0 = time.perf_counter()
        translation = app.state.translator(body.text)
        return {
            "text": body.text,
            "translation": translation,
            "timings_ms": {"translate": round((time.perf_counter() - t0) * 1000, 1)},
        }

    @app.post("/read", dependencies=[Depends(check_key)])
    def read(image: UploadFile = File(...), box: str | None = Form(default=None)) -> dict:
        t0 = time.perf_counter()
        img = load_image(image)
        if box:
            img = img.crop(parse_box(box, img.size))
        result = app.state.reader.read_image(img)
        result["timings_ms"]["total"] = round((time.perf_counter() - t0) * 1000, 1)
        return result

    @app.post("/detect", dependencies=[Depends(check_key)])
    def detect(image: UploadFile = File(...), box: str | None = Form(default=None)) -> dict:
        t0 = time.perf_counter()
        if app.state.detector is None:
            raise HTTPException(status_code=503, detail="Détecteur de bulles non chargé")
        img = load_image(image)
        # « box » (facultatif) = la page à lire, quand la page voisine est
        # visible sur la photo : on ne cherche les bulles que dedans.
        x0, y0, x1, y1 = parse_box(box, img.size) if box else (0, 0, img.width, img.height)
        page = img.crop((x0, y0, x1, y1))
        t1 = time.perf_counter()
        boxes = postprocess(app.state.detector(page), page.width, page.height)
        # Cadres trouvés dans la page -> cadres dans la photo entière.
        boxes = [b.shifted(x0, y0) for b in boxes]
        t2 = time.perf_counter()
        return {
            "width": img.width,
            "height": img.height,
            # Déjà dans l'ordre de lecture : l'appli numérote 1, 2, 3…
            "bubbles": [
                {"box": b.to_fractions(img.width, img.height),
                 "score": round(b.score, 3), "kind": b.kind}
                for b in boxes
            ],
            "timings_ms": {
                "detect": round((t2 - t1) * 1000, 1),
                "total": round((t2 - t0) * 1000, 1),
            },
        }

    return app


def __getattr__(name: str):
    # « uvicorn server.api:app » demande l'attribut app : on le crée à la
    # demande, pour que les tests puissent importer ce module sans charger l'OCR.
    if name == "app":
        return create_app()
    raise AttributeError(name)
