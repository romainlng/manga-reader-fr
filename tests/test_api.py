import io

import pytest
from fastapi.testclient import TestClient
from PIL import Image

from server.api import create_app
from server.pipeline import Reader

KEY = "cle-de-test-0123456789"


SEEN_SIZES = []


def fake_ocr(image):
    """Faux OCR : note la taille reçue et renvoie toujours la même phrase."""
    SEEN_SIZES.append(image.size)
    return "お前は猫を食べた"


@pytest.fixture
def client(mini_dict):
    reader = Reader(ocr=fake_ocr, dictionary=mini_dict)
    with TestClient(create_app(reader=reader, api_key=KEY)) as c:
        yield c


def _png(size=(64, 64)) -> bytes:
    buf = io.BytesIO()
    Image.new("RGB", size, "white").save(buf, format="PNG")
    return buf.getvalue()


def test_health_sans_cle(client):
    assert client.get("/health").json() == {"ok": True}


@pytest.mark.parametrize("headers", [{}, {"X-API-Key": "mauvaise"}])
def test_cle_obligatoire(client, headers):
    r = client.post("/analyze", json={"text": "猫"}, headers=headers)
    assert r.status_code == 401


def test_read_renvoie_texte_mots_et_temps(client):
    r = client.post("/read", files={"image": ("bulle.png", _png(), "image/png")},
                    headers={"X-API-Key": KEY})
    assert r.status_code == 200
    body = r.json()
    assert body["text"] == "お前は猫を食べた"
    surfaces = [w["surface"] for w in body["words"]]
    assert surfaces == ["お前", "は", "猫", "を", "食べた"]
    tabeta = body["words"][-1]
    assert tabeta["base"] == "食べる"
    assert tabeta["entries"][0]["lang"] == "fr"
    assert "manger" in tabeta["entries"][0]["senses"][0]["glosses"]
    assert body["words"][3]["entries"] == []  # を absent du mini-dictionnaire
    assert set(body["timings_ms"]) == {"ocr", "segment", "dictionary", "total"}


def test_read_refuse_une_image_illisible(client):
    r = client.post("/read", files={"image": ("x.png", b"pas une image", "image/png")},
                    headers={"X-API-Key": KEY})
    assert r.status_code == 400


def test_analyze_texte_corrige_a_la_main(client):
    r = client.post("/analyze", json={"text": "角"}, headers={"X-API-Key": KEY})
    assert r.json()["words"][0]["entries"][0]["kana"] == ["かど"]


def test_analyze_refuse_un_texte_vide(client):
    r = client.post("/analyze", json={"text": ""}, headers={"X-API-Key": KEY})
    assert r.status_code == 422


def test_read_recadre_la_bulle(client):
    r = client.post("/read", files={"image": ("p.png", _png((200, 100)), "image/png")},
                    data={"box": "0.5,0,1,0.5"}, headers={"X-API-Key": KEY})
    assert r.status_code == 200
    assert SEEN_SIZES[-1] == (100, 50)


@pytest.mark.parametrize("box", ["0,0,1", "0.5,0,0.2,1", "0,0,2,1", "a,b,c,d"])
def test_read_refuse_un_cadre_invalide(client, box):
    r = client.post("/read", files={"image": ("p.png", _png(), "image/png")},
                    data={"box": box}, headers={"X-API-Key": KEY})
    assert r.status_code == 422
