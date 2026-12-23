"""La préparation des fichiers publiés : manifeste juste, dictionnaire redistribuable."""

import hashlib
import importlib.util
import json
import sqlite3

import pytest

from conftest import DATA
from server.dictionary.build import main as build_dict

ROOT = DATA.parents[1]
spec = importlib.util.spec_from_file_location("prepare_release", ROOT / "scripts/prepare_release.py")
release = importlib.util.module_from_spec(spec)
spec.loader.exec_module(release)


@pytest.fixture
def mobile(tmp_path):
    d = tmp_path / "mobile"
    d.mkdir()
    for name in release.MODELS:
        (d / name).write_bytes(name.encode())
    return d


def dictionary(tmp_path, *options):
    out = tmp_path / "dict.sqlite"
    build_dict(["--jmdict", str(DATA / "jmdict_mini.xml"),
                "--jibiki", str(DATA / "jibiki_mini.xml"), "--out", str(out), *options])
    return out


def test_manifeste_decrit_chaque_fichier(mobile, tmp_path):
    out = tmp_path / "release"
    manifest = release.prepare(mobile, dictionary(tmp_path, "--public"), out)
    assert json.loads((out / "manifest.json").read_text("utf-8")) == manifest
    assert {f["name"] for f in manifest["files"]} == {*release.MODELS, "dict.sqlite"}
    for f in manifest["files"]:
        content = (out / f["name"]).read_bytes()
        assert f["size"] == len(content)
        assert f["sha256"] == hashlib.sha256(content).hexdigest()
    assert "Apache License" in (out / "LICENCES.txt").read_text("utf-8")


def test_dictionnaire_public_sans_le_francais_de_jmdict(tmp_path):
    con = sqlite3.connect(dictionary(tmp_path, "--public"))
    sources = set(con.execute("SELECT source, lang FROM sense"))
    con.close()
    assert sources == {("jmdict", "eng"), ("jibiki", "fre"), ("yonde", "fre")}


def test_refuse_le_dictionnaire_personnel(mobile, tmp_path):
    with pytest.raises(SystemExit, match="non redistribuables"):
        release.prepare(mobile, dictionary(tmp_path), tmp_path / "release")


def test_refuse_s_il_manque_un_modele(mobile, tmp_path):
    (mobile / "ocr.json").unlink()
    with pytest.raises(SystemExit, match="ocr.json"):
        release.prepare(mobile, dictionary(tmp_path, "--public"), tmp_path / "release")


def test_meme_liste_de_fichiers_que_l_appli():
    dart = (ROOT / "app/lib/local/model_files.dart").read_text("utf-8")
    block = dart.split("const modelFiles = {")[1].split("};")[0]
    for name in [*release.MODELS, release.DICT]:
        assert f"'{name}'" in block
    assert block.count(".onnx'") + block.count(".json'") + block.count(".sqlite'") == len(release.MODELS) + 1
