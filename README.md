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
| 1 | Socle + entraîneur kana | SM-2 testé, entraîneur kana FSRS sur le téléphone | ✅ |
| 2 | Une bulle lue en français | Photo → bulle entourée → mots, lectures, sens en français, ajout aux révisions | 🔄 en cours |
| 3 | Serveur API | Le PC reçoit une photo et renvoie bulles + mots en JSON | ⏳ |
| 4 | Appli Flutter | Photo de la page → bulles cliquables → définitions | ⏳ |
| 5 | Révision dans l'appli | Mots ajoutés au paquet, révision SM-2 sur le téléphone | ⏳ |
| 6 | README, tests, démo | Dépôt propre, v1 | ⏳ |

Chaque brique est mesurée par un chiffre (taux d'erreur, couverture, temps), reporté ci-dessous.

## Installation

Windows, PowerShell, depuis la racine du dépôt. Python 3.11 à 3.14.

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -e ".[ocr,dev]"     # ~1 Go (PyTorch) la première fois
```

Construire le dictionnaire (une fois, ~2 min) après avoir placé `JMdict.gz` et
`jibiki.fr_jpn_fra.xml.gz` dans `data\raw\` :

```powershell
python -m server.dictionary.build --jmdict data\raw\JMdict.gz --jibiki data\raw\jibiki.fr_jpn_fra.xml.gz
```

Lancer le serveur :

```powershell
python -m server.keygen                               # crée la clé, à taper dans l'appli
uvicorn server.api:app --host 0.0.0.0 --port 8000     # 1er lancement : télécharge le modèle OCR (~450 Mo)
```

Windows demande d'autoriser Python sur le réseau : accepter pour le réseau
**privé**. Dans l'appli, onglet « Lire » → ⚙ : adresse du PC (`ipconfig` →
« Adresse IPv4 ») et clé.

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

Code : [`server/sm2.py`](server/sm2.py). Après chaque révision, on note sa réponse `q` de 0 (blanc total) à 5 (parfait) ; l'algorithme en déduit quand revoir la carte.

**Ce qu'on stocke pour chaque carte** : `n` (nombre de réussites d'affilée), `ef` (facteur de facilité, 2,5 au départ, jamais sous 1,3), `interval` (jours jusqu'à la prochaine révision) et `due` (date de cette révision).

**Règle des intervalles** (réponse réussie, `q ≥ 3`) : 1re réussite → J+1, 2e → J+6, ensuite intervalle précédent × EF. Une carte toujours notée 4 garde EF = 2,5 et revient à J+1, J+6, J+15, J+38…

**Choix d'implémentation** :
- l'intervalle est arrondi au jour le plus proche avec `round()` ;
- l'EF est mis à jour **avant** de calculer l'intervalle (la note du jour compte tout de suite) ;
- en cas d'oubli (`q < 3`), `n` repart à 1 et la carte revient à J+1 ; la réussite suivante donne J+6 ;
- l'EF baisse aussi après un oubli : une carte souvent ratée revient plus souvent, même après avoir été réapprise ;
- toutes les fonctions sont pures : la date du jour est passée en paramètre, ce qui rend chaque test reproductible.

**Mesure** : 19 tests `pytest` verts (`pytest -k sm2`).

**Limite connue** : SM-2 applique la même formule à tout le monde et ignore le retard réel (une carte révisée 10 jours après son échéance est traitée comme si elle avait été revue à l'heure). Des algorithmes plus récents comme [FSRS](https://github.com/open-spaced-repetition/fsrs4anki), utilisé par Anki, apprennent leurs paramètres sur l'historique de l'utilisateur et visent un taux de rétention choisi.

### Lecture d'une bulle : OCR et découpage en mots

Code : [`server/ocr.py`](server/ocr.py), [`server/segment.py`](server/segment.py), [`server/pipeline.py`](server/pipeline.py).

1. **OCR** : [manga-ocr](https://github.com/kha-white/manga-ocr) lit l'image
   d'une bulle et renvoie son texte (vertical ou horizontal, furigana ignorés).
2. **Découpage** : le japonais s'écrit sans espaces. [Sudachi](https://github.com/WorksApplications/sudachi.rs)
   découpe la phrase en morceaux et donne, pour chacun, la forme de dictionnaire
   (食べ → 食べる), la lecture et la catégorie (verbe, particule…).
3. **Regroupement** : « 食べ / られ / なかっ / た » est trop fin pour un
   débutant. Un verbe ou un adjectif est regroupé avec ses auxiliaires en un mot,
   « 食べられなかった », et chaque auxiliaire reçoit son sens
   (られる : possible, ない : négation, た : passé).

**Mesures** (scripts dans [`scripts/`](scripts/)) :

| Mesure | Jeu de test | Résultat |
|---|---|---|
| Taux d'erreur par caractère (CER) | 80 bulles synthétiques (`make_synthetic.py`) | à mesurer |
| CER | mes propres bulles (non publiées) | à mesurer |
| Temps OCR par bulle (CPU) | idem | à mesurer |

Le CER compte les caractères à insérer, supprimer ou remplacer pour passer du
texte lu au texte attendu, divisé par la longueur du texte attendu.

### Le ViT de manga-ocr

manga-ocr est un modèle **encodeur-décodeur** (`VisionEncoderDecoderModel` de
Hugging Face) :

```
image de la bulle ──▶ 224×224 px ──▶ 14×14 = 196 carrés de 16×16 px
                                       │
                         ENCODEUR ViT  ▼  (DeiT, initialisé depuis facebook/deit-tiny-patch16-224)
              chaque carré devient un vecteur ; les couches d'auto-attention
              laissent chaque carré « regarder » tous les autres
                                       │ 196 vecteurs
                      DÉCODEUR BERT    ▼  (cl-tohoku/bert-base-japanese-char-v2)
              écrit le texte caractère par caractère ; à chaque caractère,
              l'attention croisée choisit les carrés de l'image à lire
                                       │
                                       ▼
                               « お前、何してるの？ »
```

- **ViT** (Vision Transformer) : on traite une image comme une phrase dont les
  « mots » sont des carrés de pixels. Pas de convolution : tout passe par
  l'attention.
- **Entraînement** : sur des pages de manga réelles (Manga109-s) et surtout
  sur des millions de bulles synthétiques générées (polices, furigana,
  orientation), avec le CER comme mesure.
- `python scripts/vit_inspect.py` affiche la taille de chaque partie ; avec une
  image, il dessine où le ViT et le décodeur regardent, caractère par caractère.

**Où expérimenter toi-même** (bon terrain pour le ViT et I-JEPA) :

| Idée | Ce que tu apprends | Mesure |
|---|---|---|
| Évaluer manga-ocr sur tes bulles, classées par difficulté (vertical, furigana, police manuscrite) | Où le modèle échoue | CER par catégorie |
| Cartes d'attention (`vit_inspect.py`) | Comment un ViT « lit » | qualitatif |
| Fine-tuning de l'encodeur sur tes bulles ou des bulles synthétiques | Entraînement d'un ViT, surapprentissage | CER avant / après |
| Remplacer l'encodeur par un ViT pré-entraîné en I-JEPA | Auto-supervision, transfert | CER à données égales |

### Dictionnaire japonais-français (fusion JMdict + Jibiki)

Code : [`server/dictionary/`](server/dictionary/).

- **JMdict** sert de base : écritures, lectures, fréquence, sens en français
  quand ils existent, sinon en anglais.
- **Jibiki** ajoute des traductions françaises. Une entrée Jibiki est rapprochée
  de l'entrée JMdict qui a la même écriture **et** la même lecture ; sinon elle
  devient une nouvelle entrée. Les traductions déjà présentes ne sont pas
  dupliquées.
- Le tout est écrit dans une base SQLite (`data/dict.sqlite`) indexée par
  écriture.
- **Recherche** : on cherche la forme de dictionnaire ; s'il y a plusieurs
  entrées (角 : かど « coin » ou つの « corne »), la lecture donnée par Sudachi
  départage, puis la fréquence.

**Taille** (JMdict du 14 déc. 2026 + Jibiki) : 219 522 entrées JMdict, dont
15 336 seulement avec du français ; Jibiki en enrichit 102 079 et en ajoute
48 647. Résultat : 268 169 entrées, dont **151 149 avec du français** (×10).
Construction : 19 s, base de 92 Mo.

**Mesure** (`scripts/eval_coverage.py`, 196 mots des 40 phrases de `tests/data/phrases.txt`) :

| Mesure | Résultat |
|---|---|
| Mots trouvés | **99,5 %** (absent : 会える, forme « pouvoir rencontrer ») |
| Mots trouvés avec un sens en français | **94,9 %** (manquent だ, です, いい : sens en anglais) |
| Découpage + recherche, par phrase | **0,8 ms** (médiane) |

**Limite connue** : quand plusieurs entrées partagent écriture et lecture, on
préfère le mot courant au mot traduit. Ainsi いい (« bon ») s'affiche en
anglais plutôt que de prendre 謂 (いい, « sens »), rare mais traduit.

### Détection des bulles

> TODO (Romain). Mesure : …

### Serveur API

Code : [`server/api.py`](server/api.py). FastAPI, sur le PC.

| Point d'accès | Entrée | Sortie |
|---|---|---|
| `GET /health` | — | `{"ok": true}` |
| `POST /read` | photo + cadre de la bulle (`box`, fractions de 0 à 1) | texte, mots, temps de chaque étape |
| `POST /analyze` | `{"text": "..."}` (texte corrigé à la main) | mots |

- **Clé d'accès** : en-tête `X-API-Key`, comparée en temps constant. Pas de comptes.
- La photo est tournée selon son étiquette EXIF, puis recadrée sur la bulle.
- **Limite connue** : en `http://` sur le Wi-Fi de la maison, la clé circule en
  clair sur le réseau local. Acceptable chez soi ; HTTPS si le serveur sort du réseau local.

**Mesure** (`scripts/bench_api.py`) : temps de réponse médian et 90e centile : à mesurer.

### Appli mobile

Code : [`app/lib/`](app/lib/). Trois onglets :

- **Lire** : photo (ou capture d'écran), on entoure la bulle du doigt, « Lire ».
  La phrase s'affiche mot par mot avec la lecture au-dessus ; un appui ouvre la
  fiche (sens, auxiliaires) et le bouton « Ajouter à mes révisions ». Un crayon
  permet de corriger le texte si l'OCR s'est trompé.
- **Mots** : révision des mots ajoutés (FSRS-6, paquet Dart `fsrs`), avec la
  bulle d'origine en contexte.
- **Kana** : l'entraîneur de l'étape 1.

## Données, modèles et licences

Le code de ce dépôt est sous licence **MIT** (voir [`LICENSE`](LICENSE)). Les données et modèles tiers gardent leur propre licence ; ils sont téléchargés par script et ne sont pas versionnés ici.

| Brique | Rôle | Licence | Obligation |
|---|---|---|---|
| [JMdict](https://www.edrdg.org/jmdict/j_jmdict.html) (EDRDG) | Dictionnaire japonais multilingue | CC BY-SA 4.0 | Attribution à l'EDRDG, partage à l'identique des données dérivées |
| [Jibiki](https://jibiki.fr/data/) | Dictionnaire japonais-français | CC0 (données), LGPL (plateforme) | Aucune ; on cite la source |
| [manga-ocr](https://github.com/kha-white/manga-ocr) (code et modèle `kha-white/manga-ocr-base`) | OCR du texte de manga | Apache-2.0 | Garder l'avis de licence |
| [SudachiPy](https://github.com/WorksApplications/sudachi.rs) + SudachiDict core | Découpage en mots, lectures | Apache-2.0 | Garder l'avis de licence |
| [FastAPI](https://fastapi.tiangolo.com) | API | MIT | — |
| Modèle de détection des bulles | Repérer les bulles sur la page | à confirmer (étape 3) | à confirmer |

Le dictionnaire fusionné `data/dict.sqlite` dérive de JMdict : s'il était un
jour publié, ce serait sous CC BY-SA 4.0, avec attribution à l'EDRDG.

Ce tableau est complété à chaque brique intégrée, en vérifiant la licence à la source.

## Droits d'auteur

- **Aucune page de manga n'est stockée dans ce dépôt**, ni dans les tests ni dans les exemples.
- L'appli ne distribue aucun contenu : elle sert uniquement à lire des mangas que l'on possède (papier ou numérique acheté).

## Licence

[MIT](LICENSE) © 2026 Romain Langlois
