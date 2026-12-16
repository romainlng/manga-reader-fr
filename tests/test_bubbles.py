"""Tests de la détection des bulles : tri, filtres, route /detect.

Aucune page de manga ici : des cadres inventés et des images blanches.
"""

import io

import pytest
from fastapi.testclient import TestClient
from PIL import Image

from server.api import create_app
from server.bubbles import Box, iou, pad, postprocess, reading_order, remove_duplicates
from server.pipeline import Reader

KEY = "cle-de-test-0123456789"


def _names(boxes, legend):
    return [legend[(b.x0, b.y0)] for b in boxes]


# ---------------------------------------------------------------- ordre de lecture


def test_ordre_droite_a_gauche_sur_une_rangee():
    a = Box(700, 100, 800, 300)  # à droite
    b = Box(400, 110, 500, 290)
    c = Box(100, 90, 200, 280)   # à gauche, un peu plus haut que a
    legend = {(700, 100): "a", (400, 110): "b", (100, 90): "c"}
    assert _names(reading_order([c, b, a]), legend) == ["a", "b", "c"]


def test_ordre_rangee_du_haut_avant_rangee_du_bas():
    # Même disposition que la page testée sur le téléphone le 16 déc. :
    # deux bulles en haut, deux bulles en bas, une tout en bas à gauche.
    haut_d, haut_g = Box(600, 500, 700, 600), Box(150, 520, 250, 630)
    bas_d, bas_g = Box(600, 740, 700, 880), Box(300, 720, 400, 850)
    fin = Box(300, 900, 400, 1030)
    legend = {(600, 500): "haut_d", (150, 520): "haut_g", (600, 740): "bas_d",
              (300, 720): "bas_g", (300, 900): "fin"}
    ordre = reading_order([fin, bas_g, haut_g, bas_d, haut_d])
    assert _names(ordre, legend) == ["haut_d", "haut_g", "bas_d", "bas_g", "fin"]


def test_ordre_liste_vide():
    assert reading_order([]) == []


# ---------------------------------------------------------------- filtres


def test_iou():
    a = Box(0, 0, 10, 10)
    assert iou(a, a) == 1
    assert iou(a, Box(20, 20, 30, 30)) == 0
    assert iou(a, Box(5, 0, 15, 10)) == pytest.approx(50 / 150)


def test_doublons_on_garde_le_plus_sur():
    sur = Box(0, 0, 100, 100, score=0.9, kind="text_bubble")
    doublon = Box(2, 2, 101, 99, score=0.5, kind="text_free")
    inclus = Box(10, 10, 50, 50, score=0.6)  # petit cadre dans le grand
    autre = Box(200, 0, 300, 100, score=0.7)
    assert remove_duplicates([doublon, inclus, autre, sur]) == [sur, autre]


def test_marge_reste_dans_l_image():
    b = pad(Box(0, 10, 50, 110), width=60, height=200, ratio=0.1)  # marge = 5 px
    assert (b.x0, b.y0, b.x1, b.y1) == (0, 5, 55, 115)
    b = pad(Box(10, 10, 58, 110), width=60, height=200)
    assert b.x1 == 60


def test_postprocess_ignore_contours_de_bulles_et_scores_faibles():
    raw = [
        Box(0, 0, 100, 100, score=0.95, kind="bubble"),       # contour : ignoré
        Box(20, 20, 80, 80, score=0.9, kind="text_bubble"),   # gardé
        Box(300, 20, 350, 80, score=0.2, kind="text_bubble"), # score trop bas
        Box(500, 20, 550, 80, score=0.8, kind="text_free"),   # gardé
    ]
    out = postprocess(raw, width=600, height=400)
    assert [b.kind for b in out] == ["text_free", "text_bubble"]  # droite d'abord


def test_fractions():
    assert Box(50, 0, 100, 200).to_fractions(200, 400) == [0.25, 0.0, 0.5, 0.5]


# ---------------------------------------------------------------- route /detect


def fake_detector(image):
    w, h = image.size
    return [
        Box(0.1 * w, 0.1 * h, 0.3 * w, 0.4 * h, score=0.9, kind="text_bubble"),
        Box(0.6 * w, 0.1 * h, 0.8 * w, 0.4 * h, score=0.8, kind="text_bubble"),
        Box(0.0, 0.0, w, h, score=0.99, kind="bubble"),
    ]


def _png(size=(200, 100)) -> bytes:
    buf = io.BytesIO()
    Image.new("RGB", size, "white").save(buf, format="PNG")
    return buf.getvalue()


@pytest.fixture
def client(mini_dict):
    reader = Reader(ocr=lambda img: "猫", dictionary=mini_dict)
    with TestClient(create_app(reader=reader, api_key=KEY, detector=fake_detector)) as c:
        yield c


def test_detect_renvoie_les_bulles_dans_l_ordre(client):
    r = client.post("/detect", files={"image": ("p.png", _png(), "image/png")},
                    headers={"X-API-Key": KEY})
    assert r.status_code == 200
    body = r.json()
    assert (body["width"], body["height"]) == (200, 100)
    bubbles = body["bubbles"]
    assert len(bubbles) == 2
    assert bubbles[0]["box"][0] > bubbles[1]["box"][0]  # la bulle de droite d'abord
    assert all(0 <= v <= 1 for b in bubbles for v in b["box"])
    assert set(body["timings_ms"]) == {"detect", "total"}


def test_detect_puis_read_sur_une_bulle(client):
    """Le cadre renvoyé par /detect est accepté tel quel par /read."""
    files = {"image": ("p.png", _png(), "image/png")}
    box = client.post("/detect", files=files, headers={"X-API-Key": KEY}).json()["bubbles"][0]["box"]
    r = client.post("/read", files={"image": ("p.png", _png(), "image/png")},
                    data={"box": ",".join(map(str, box))}, headers={"X-API-Key": KEY})
    assert r.status_code == 200
    assert r.json()["text"] == "猫"


def test_detect_limite_a_la_page_choisie(client):
    """Avec box = moitié droite, les bulles sont cherchées dans la moitié droite
    seulement, mais renvoyées en fractions de la photo entière."""
    r = client.post("/detect", files={"image": ("p.png", _png((200, 100)), "image/png")},
                    data={"box": "0.5,0,1,1"}, headers={"X-API-Key": KEY})
    assert r.status_code == 200
    boxes = [b["box"] for b in r.json()["bubbles"]]
    assert len(boxes) == 2
    assert all(b[0] >= 0.5 for b in boxes)  # tout est dans la page de droite
    # 1re bulle : x de 0.6 à 0.8 de la demi-page -> 0.8 à 0.9 de la photo (+ marge)
    assert boxes[0][0] == pytest.approx(0.8, abs=0.02)
    assert boxes[0][2] == pytest.approx(0.9, abs=0.02)


def test_detect_cle_obligatoire(client):
    r = client.post("/detect", files={"image": ("p.png", _png(), "image/png")})
    assert r.status_code == 401


def test_detect_sans_detecteur_charge(mini_dict):
    reader = Reader(ocr=None, dictionary=mini_dict)
    with TestClient(create_app(reader=reader, api_key=KEY)) as c:
        r = c.post("/detect", files={"image": ("p.png", _png(), "image/png")},
                   headers={"X-API-Key": KEY})
    assert r.status_code == 503


# ---------------------------------------------------------------- vrai code transformers


def test_rtdetr_sur_un_petit_modele_aleatoire(tmp_path):
    """Vérifie l'enveloppe RtDetrDetector avec un RT-DETR-v2 minuscule, aux poids
    aléatoires, enregistré sur le disque : même code que le vrai modèle, sans
    téléchargement. Sauté si torch/transformers ne sont pas installés (CI)."""
    pytest.importorskip("torch")
    transformers = pytest.importorskip("transformers")
    from server.bubbles import RtDetrDetector

    labels = {0: "bubble", 1: "text_bubble", 2: "text_free"}
    config = transformers.RTDetrV2Config(
        id2label=labels, label2id={v: k for k, v in labels.items()},
        num_queries=10, d_model=32, encoder_hidden_dim=32,
        encoder_in_channels=[16, 32, 64], decoder_in_channels=[32, 32, 32], encoder_ffn_dim=64,
        decoder_ffn_dim=64, decoder_layers=2, encoder_layers=1,
        backbone_config=transformers.RTDetrResNetConfig(
            embedding_size=8, hidden_sizes=[8, 16, 32, 64], depths=[1, 1, 1, 1],
            out_features=["stage2", "stage3", "stage4"],
        ),
    )
    transformers.RTDetrV2ForObjectDetection(config).save_pretrained(tmp_path)
    transformers.RTDetrImageProcessor(size={"height": 64, "width": 64}).save_pretrained(tmp_path)

    detector = RtDetrDetector(str(tmp_path), threshold=0.0)
    boxes = detector(Image.new("RGB", (300, 200), "white"))
    assert len(boxes) == 10  # un cadre par « requête » quand le seuil est 0
    assert all(b.kind in labels.values() for b in boxes)
    assert all(-1 <= b.x0 <= 301 and -1 <= b.y1 <= 201 for b in boxes)
