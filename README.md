# manga-reader-fr

> Un lecteur de manga japonais pour francophones : on photographie une page de **son propre manga**, et l'appli affiche, bulle par bulle, la lecture des kanji, le découpage en mots et leur sens en français. Les mots inconnus rejoignent un paquet de révision espacée.

🚧 **Projet en cours** (démarré en décembre 2026). Projet personnel d'apprentissage du japonais, pas un produit commercial.

## Pourquoi ce projet

- Lire de vrais mangas en japonais quand on débute, sans passer son temps dans un dictionnaire.
- Apprendre les mots qu'on rencontre vraiment, avec une révision espacée (algorithme SM-2).
- Assembler des briques open source existantes (OCR, analyse morphologique, dictionnaires libres) dans un outil simple.

## Architecture

```
┌──────────────────────────┐   photo de la page    ┌────────────────────────────────┐
│  Appli mobile (Flutter)  │ ────────────────────▶ │  Serveur Python (FastAPI)      │
│  Android                 │                       │  sur mon PC                    │
│  - photo de la page      │ ◀──────────────────── │  1. détection des bulles       │
│  - bulles cliquables     │   JSON : bulles,      │  2. OCR (manga-ocr)            │
│  - lectures, définitions │   mots, lectures,     │  3. découpage en mots          │
│  - révision SM-2         │   sens en français    │  4. dictionnaire JMdict+Jibiki │
└──────────────────────────┘                       └────────────────────────────────┘
```

- **Pas de comptes utilisateurs en v1** : le serveur est protégé par une clé d'accès privée.
- **Aucun contenu distribué** : l'appli ne traite que les pages que l'utilisateur photographie lui-même.

## Structure du dépôt

| Dossier | Contenu |
|---|---|
| `server/` | Serveur Python : modèles, pipeline OCR → mots → dictionnaire, API |
| `app/` | Appli mobile Flutter (Dart) |
| `tests/` | Tests `pytest` |

## Feuille de route

| # | Étape | Résultat attendu | État |
|---|---|---|---|
| 1 | Socle + entraîneur kana (SM-2) | SM-2 testé, quiz kana en terminal | 🔄 en cours |
| 2 | Une bulle lue en français | Image d'une bulle → mots, lectures, sens en français | ⏳ |
| 3 | Serveur API | Le PC reçoit une photo et renvoie bulles + mots en JSON | ⏳ |
| 4 | Appli Flutter | Photo de la page → bulles cliquables → définitions | ⏳ |
| 5 | Révision dans l'appli | Mots ajoutés au paquet, révision SM-2 sur le téléphone | ⏳ |
| 6 | README, tests, démo | Dépôt propre, v1 | ⏳ |

Chaque brique est mesurée par un chiffre (taux d'erreur, couverture, temps), reporté ci-dessous.

## Installation

```bash
git clone https://github.com/romainlng/manga-reader-fr.git
cd manga-reader-fr
python -m venv .venv
source .venv/bin/activate        # Windows : .venv\Scripts\activate
pip install -e ".[dev]"         # installe pytest
```

Les instructions complètes (serveur, appli) arriveront avec les étapes 3 et 4.

## Lancer les tests

Depuis la racine du dépôt, environnement virtuel activé :

```bash
pytest                  # tous les tests
pytest -v               # un test par ligne
pytest -k update_ef     # seulement les tests dont le nom contient « update_ef »
```

La configuration est dans `pyproject.toml` (section `[tool.pytest.ini_options]`) : elle indique à pytest de chercher les tests dans `tests/` et d'importer le code depuis la racine (`from server.sm2 import ...`).

## Comment ça marche

### Révision espacée (SM-2)

> TODO (Romain) : expliquer l'algorithme et ses choix d'implémentation. Mesure : …

### Lecture d'une bulle : OCR et découpage en mots

> TODO (Romain) : expliquer le pipeline. Mesure : …

### Dictionnaire japonais-français (fusion JMdict + Jibiki)

> TODO (Romain) : expliquer la fusion. Mesure : couverture …

### Détection des bulles

> TODO (Romain). Mesure : …

### Serveur API

> TODO (Romain). Mesure : temps de réponse …

### Appli mobile

> TODO (Romain).

## Données, modèles et licences

Le code de ce dépôt est sous licence **MIT** (voir [`LICENSE`](LICENSE)). Les données et modèles tiers gardent leur propre licence ; ils sont téléchargés par script et ne sont pas versionnés ici.

| Brique | Rôle | Licence | Obligation |
|---|---|---|---|
| [JMdict](https://www.edrdg.org/jmdict/j_jmdict.html) (EDRDG) | Dictionnaire japonais multilingue | CC BY-SA 4.0 | Attribution à l'EDRDG, partage à l'identique des données dérivées |
| [Jibiki](https://jibiki.fr) | Dictionnaire japonais-français | à confirmer | à confirmer |
| [manga-ocr](https://github.com/kha-white/manga-ocr) | OCR du texte de manga | à confirmer | à confirmer |
| Analyseur morphologique (Sudachi ou MeCab) | Découpage en mots, lectures | à confirmer | à confirmer |
| Modèle de détection des bulles | Repérer les bulles sur la page | à confirmer | à confirmer |

Ce tableau est complété à chaque brique intégrée, en vérifiant la licence à la source.

## Droits d'auteur

- **Aucune page de manga n'est stockée dans ce dépôt**, ni dans les tests ni dans les exemples.
- L'appli ne distribue aucun contenu : elle sert uniquement à lire des mangas que l'on possède (papier ou numérique acheté).

## Licence

[MIT](LICENSE) © 2026 Romain Langlois
