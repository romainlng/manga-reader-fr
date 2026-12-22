# scripts/

Scripts de mesure (une mesure chiffrée par brique). À lancer depuis la racine du
dépôt, `.venv` activé. Les résultats vont dans `data/eval/` (non versionné).

| Script | Mesure |
|---|---|
| `make_sounds.py` | Fabrique les bruitages de l'appli (aucune dépendance) |
| `build_strokes.py` | Convertit les traits de KanjiVG pour les cartes de révision (`app/assets/strokes/kanjivg.bin`) |
| `make_synthetic.py` | Fabrique des bulles synthétiques (texte connu) pour mesurer l'OCR |
| `eval_ocr.py` | Taux d'erreur par caractère (CER) de manga-ocr sur un dossier d'images |
| `eval_coverage.py` | Pourcentage de mots trouvés dans le dictionnaire (et en français) |
| `eval_detect.py` | Précision, rappel et temps de la détection des bulles sur tes pages (photos ou scans PDF) |
| `bench_api.py` | Temps de réponse du serveur (médiane, 90e centile) |
| `export_mobile.py` | Convertit détecteur, OCR et traducteur en ONNX (int8) pour le téléphone, et mesure l'écart avec l'original (`data/mobile/rapport.md`) |
| `compare_segment.py` | Compare le découpage en mots du téléphone (sans Sudachi) à Sudachi, sur le vrai dictionnaire (`data/mobile/segment.md`) |
| `push_models.ps1` | Copie `data/mobile/` sur le téléphone par câble USB (adb) |
| `prepare_release.py` | Prépare `data/release/` : les fichiers de lecture à publier, leur manifeste et leurs licences |
| `make_upload_key.ps1` | Crée la clé de signature pour Google Play (une seule fois) |
| `check_apk.sh` | Vérifie l'APK de publication (API, permissions, pages de 16 Ko) ; lancé par la CI |
| `vit_inspect.py` | Explore l'encodeur ViT de manga-ocr : taille, couches, carte d'attention |
| `build_vocab.py` | Liste de vocabulaire du cours de grammaire : JLPT N5/N4 triés par fréquence (`course/vocab_n5n4.tsv`, à relancer seulement pour changer de source) |
