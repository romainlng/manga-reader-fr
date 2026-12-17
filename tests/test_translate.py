"""Traduction de bulle : nettoyage du texte et route /translate (fausse traduction)."""

import pytest
from fastapi.testclient import TestClient

from server.api import create_app
from server.pipeline import Reader
from server.translate import clean_for_translation

KEY = "cle-de-test-0123456789"


@pytest.mark.parametrize("raw, clean", [
    ("お前は\n猫を食べた", "お前は猫を食べた"),       # colonnes de la bulle recollées
    ("な 何だ と", "な何だと"),                       # espaces de l'OCR retirés
    ("うそだ！！！！", "うそだ！！"),                 # suites de 3+ signes réduites à 2
    ("……………", "……"),
    ("すごーーーい", "すごーーい"),
    ("ラーメン", "ラーメン"),                         # un seul ー : inchangé
    ("  \n ", ""),
])
def test_clean_for_translation(raw, clean):
    assert clean_for_translation(raw) == clean


def fake_translator(text):
    return {"お前は猫を食べた": "Tu as mangé le chat."}.get(text, "?")


@pytest.fixture
def client(mini_dict):
    reader = Reader(ocr=None, dictionary=mini_dict)
    app = create_app(reader=reader, api_key=KEY, translator=fake_translator)
    with TestClient(app) as c:
        yield c


def test_translate_renvoie_la_traduction(client):
    r = client.post("/translate", json={"text": "お前は猫を食べた"}, headers={"X-API-Key": KEY})
    assert r.status_code == 200
    body = r.json()
    assert body["translation"] == "Tu as mangé le chat."
    assert body["text"] == "お前は猫を食べた"
    assert set(body["timings_ms"]) == {"translate"}


def test_translate_demande_la_cle(client):
    assert client.post("/translate", json={"text": "猫"}).status_code == 401


def test_translate_refuse_un_texte_vide(client):
    r = client.post("/translate", json={"text": ""}, headers={"X-API-Key": KEY})
    assert r.status_code == 422


def test_translate_sans_traducteur_repond_503(mini_dict):
    app = create_app(reader=Reader(ocr=None, dictionary=mini_dict), api_key=KEY)
    with TestClient(app) as c:
        r = c.post("/translate", json={"text": "猫"}, headers={"X-API-Key": KEY})
    assert r.status_code == 503
    assert r.json()["detail"] == "Traducteur non chargé"
