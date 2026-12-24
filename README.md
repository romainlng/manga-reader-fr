# manga-reader-fr · Yonde (読んで, « lis ! »)

> Un lecteur de manga japonais pour francophones : on photographie une page de **son propre manga**, et l'appli affiche, bulle par bulle, la lecture des kanji, le découpage en mots, leur sens en français et la traduction de la bulle (cachée, pour chercher d'abord). Les mots inconnus rejoignent un paquet de révision espacée.

**v1 terminée** (17 déc. 2026) : la chaîne complète tourne, du téléphone au PC. Projet personnel d'apprentissage du japonais, pas un produit commercial. Prochaine étape : la v2, sans PC (voir [Versions](#versions)).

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
│  - traduction cachée     │   sens en français,   │  4. dictionnaire JMdict+Jibiki │
│  - révision FSRS         │   traduction          │  5. traduction (opus-mt-ja-fr) │
└──────────────────────────┘                       └────────────────────────────────┘
```

- **Pas de comptes utilisateurs en v1** : le serveur est protégé par une clé d'accès privée.
- **Aucun contenu distribué** : l'appli ne traite que les pages que l'utilisateur photographie lui-même.

## Structure du dépôt

| Dossier | Contenu |
|---|---|
| `server/` | Serveur Python : modèles, pipeline OCR → mots → dictionnaire, API |
| `app/` | Appli mobile Flutter (Dart) |
| `catalog/` | Sources du catalogue gratuit : histoires écrites pour le projet, liste des contes du domaine public |
| `course/` | Données du cours de grammaire : vocabulaire JLPT N5/N4 trié par fréquence (CC BY-SA 4.0) |
| `tests/` | Tests `pytest` |

## Feuille de route

| # | Étape | Résultat attendu | État |
|---|---|---|---|
| 1 | Socle + entraîneur kana | SM-2 testé, entraîneur kana FSRS sur le téléphone | ✅ |
| 2 | Une bulle lue en français | Photo → bulle entourée → mots, lectures, sens en français, ajout aux révisions | ✅ |
| 3 | Détection des bulles | Photo de la page → bulles trouvées seules, numérotées dans l'ordre de lecture → on touche pour lire | ✅ |
| 4 | Appli Flutter | Bibliothèque, lecture, panneau Mots / Kanji / Grammaire, interface « cartoon pastel » | ✅ |
| 5 | Révision dans l'appli | Mots ajoutés à la collection, révision FSRS sur le téléphone | ✅ |
| 6 | Traduction de la bulle, README | Phrase entière en français, cachée par défaut | ✅ |
| 7 | Mesures | CER de l'OCR, temps de l'API, qualité de la traduction sur mes bulles | ⏳ |

Chaque brique est mesurée par un chiffre (taux d'erreur, couverture, temps), reporté ci-dessous.

### Versions

| Version | But |
|---|---|
| **v1** (déc. 2026) | Tout marche, avec les modèles sur le PC et l'appli sur le téléphone |
| **v2** (terminée le 19 déc. 2026) | Appli indépendante du PC : détecteur, OCR, découpage, dictionnaire et traduction tournent sur le téléphone ([détails](#appli-autonome-v2--tout-sur-le-téléphone)) ; ensuite, un OCR allégé (distillation de l'encodeur ViT) |
| v3 | Version personnelle peaufinée, au fil des bugs et des envies |
| v4 | Ouverture au public, seulement si elle apporte une vraie différence |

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
uvicorn server.api:app --host 0.0.0.0 --port 8000     # 1er lancement : télécharge l'OCR (~450 Mo), le détecteur (~170 Mo) et le traducteur (~300 Mo)
```

Windows demande d'autoriser Python sur le réseau : accepter pour le réseau
**privé**. Dans l'appli, roue ⚙ → Réglages → Serveur : adresse du PC
(`ipconfig` → « Adresse IPv4 », par ex. `http://192.168.1.195:8000`) et clé.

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
                         ENCODEUR ViT  ▼  (taille ViT-base : 12 couches, ~86 M paramètres)
              chaque carré devient un vecteur ; les couches d'auto-attention
              laissent chaque carré « regarder » tous les autres
                                       │ 196 vecteurs
                      DÉCODEUR BERT    ▼  (cl-tohoku/bert-base-japanese-char-v2, 2 couches, ~25 M)
              écrit le texte caractère par caractère ; à chaque caractère,
              l'attention croisée choisit les carrés de l'image à lire ;
              recherche en faisceau : on garde les 4 meilleures lectures en cours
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
- **`francais.tsv`** donne une définition claire des 3 269 mots les plus courants,
  rédigée par une IA (Claude) à partir de JMdict. Elle remplace le français des
  deux autres sources : celui de Jibiki vient d'un dictionnaire ancien (Cesselin)
  et commence parfois par un sens rare (先生 : « naissance antérieure » avant
  « professeur »). L'appli signale ces définitions sous la fiche du mot. L'ordre
  du fichier départage aussi les homographes : こと donne 事 (chose) avant 琴
  (une cithare). Pour corriger une définition : modifier sa ligne, puis
  reconstruire.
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
| Mots trouvés avec un sens en français | **99,5 %** (93,4 % avec Jibiki seul) |
| Découpage + recherche, par phrase | **0,8 ms** (médiane) |

Sur les 60 000 mots les plus fréquents du japonais (wordfreq), pondérés par leur
fréquence, le dictionnaire publié passe de 90,6 % à **97,8 %** de français.
**Justesse de `francais.tsv`** : 2 000 de ses mots ont aussi une traduction
humaine dans JMdict (lue pour comparer, pas recopiée) ; 92 % partagent au moins
un mot avec elle. Les écarts relus sont presque tous des synonymes
(交差点 : « carrefour » / « intersection »).

**Limite connue** : quand plusieurs entrées partagent écriture et lecture, on
préfère le mot courant au mot traduit. Ainsi いい (« bon ») s'affiche en
anglais plutôt que de prendre 謂 (いい, « sens »), rare mais traduit.

### Détection des bulles

Code : [`server/bubbles.py`](server/bubbles.py), route `POST /detect` dans
[`server/api.py`](server/api.py), affichage dans [`app/lib/screens/reader_screen.dart`](app/lib/screens/reader_screen.dart) et [`app/lib/screens/bubble_panel.dart`](app/lib/screens/bubble_panel.dart).

**Pourquoi** : manga-ocr lit **un seul bloc de texte** à la fois. Si on lui
donne une page entière ou plusieurs bulles, il ne sait pas par où commencer
et invente une phrase plausible (test du 16 déc. : « それでも » au lieu des
5 bulles de la page). Il faut donc d'abord trouver chaque bulle, puis la lire seule.

**Le modèle** : [`ogkalu/comic-text-and-bubble-detector`](https://huggingface.co/ogkalu/comic-text-and-bubble-detector)
(Apache-2.0), un **RT-DETR-v2** de 43 M de paramètres entraîné sur ~11 000
pages de manga, webtoon et comics. RT-DETR est un détecteur d'objets à base de
Transformer (comme le ViT de manga-ocr) : un réseau ResNet-50 extrait les
motifs de l'image, puis 300 « requêtes » apprises cherchent chacune un objet
et renvoient un cadre, une classe et un score. Pas de seuil de chevauchement à
régler comme avec YOLO : le modèle apprend à ne pas sortir deux fois le même objet.

Il connaît trois classes : `bubble` (le contour de la bulle), `text_bubble`
(le texte dans une bulle) et `text_free` (narration, texte hors bulle). On garde
les deux classes de **texte** : leur cadre est serré sur les caractères, ce que
manga-ocr préfère.

**Étapes** :
1. La photo est remise à l'endroit (EXIF), réduite à 640 × 640 et passée au modèle.
2. On garde les cadres de texte de score ≥ 0,4 et on retire les doublons
   (un même texte vu deux fois, ou un petit cadre inclus dans un grand).
3. Chaque cadre reçoit une petite marge (10 % de son petit côté), pour ne pas
   couper les furigana.
4. **Ordre de lecture japonais** : on prend la bulle la plus haute ; toutes
   celles qui commencent au-dessus de son milieu forment une « rangée », lue de
   **droite à gauche** ; puis on passe à la rangée suivante.
5. La page s'affiche en grand ; l'appli entoure et numérote les bulles (réglage
   « Entourer les bulles », désactivable). Toucher une bulle envoie son cadre à
   `POST /read` (OCR + mots) et ouvre sa fiche, qui glisse du bas par-dessus la
   page (la page remonte pour garder la bulle visible) ; ses flèches passent à
   la bulle voisine dans l'ordre.
   Une bulle oubliée se tape à la main (menu ⋮, « Taper un texte ») ; l'ancien
   « Lire le cadre » (entourer la bulle au doigt) a été retiré le 20 déc.
6. **Page voisine visible** (livre ouvert) : « Choisir la page » (menu ⋮) permet
   d'entourer la page à lire. L'appli envoie ce cadre à `/detect`, qui ne
   cherche les bulles que dedans ; les bulles de la page voisine ne viennent
   plus se glisser en tête de l'ordre de lecture.

**Pourquoi ce modèle** :

| Candidat | Licence | Pour | Contre |
|---|---|---|---|
| **comic-text-and-bubble-detector** (choisi) | Apache-2.0 | Classes « texte dans / hors bulle », tourne avec `transformers` (déjà installé pour manga-ocr) | 172 Mo, ~0,4 s sur CPU |
| [comic-text-detector](https://github.com/dmMaze/comic-text-detector) (utilisé par mokuro) | GPL-3.0 | Éprouvé sur le manga, donne aussi les lignes | Licence GPL, incompatible avec un dépôt MIT si on l'intègre ; poids hors Hugging Face |
| Modèles YOLO entraînés sur Manga109 | souvent AGPL (Ultralytics) | Rapides | Bibliothèque Ultralytics en AGPL ; Manga109 limité à un usage académique |

**Mesures** ([`scripts/eval_detect.py`](scripts/eval_detect.py), 16 déc. 2026) :
11 pages numériques de *Black Jack ni Yoroshiku* (佐藤秀峰), manga que son
auteur a rendu libre de réutilisation en 2012, captures d'écran d'une
librairie numérique légale ; 71 textes (bulles, narration, panneaux).

| Mesure | Résultat |
|---|---|
| Précision (cadres justes / cadres trouvés) | **100 %** (71 / 71) |
| Rappel (textes trouvés / textes de la page) | **100 %** (71 / 71) |
| Temps de détection par page (CPU de mon PC) | **0,54 s** (médiane) |

Règles de comptage : un cadre est juste s'il entoure un texte entier et un
seul ; les onomatopées dessinées et les panneaux du décor non détectés ne
comptent pas comme manqués, mais un cadre posé sur une onomatopée (ガリッ,
プルルル) compte comme juste, car c'est bien du texte.

Ce score parfait vaut pour des **pages numériques nettes** d'une seule série,
sur un petit échantillon : il faut le confirmer sur des photos de tomes papier
(lumière, flou, page courbée) et sur d'autres styles. Sur les photos des
premiers essais, une bulle « …… » a été manquée sur une page.

**Pourquoi ne pas détecter les cases automatiquement ?** Essayé avec OpenCV
(seuillage et recherche des marges blanches entre cases) sur de vraies photos :
le papier gris et les dessins qui débordent des cases faussent le résultat. Les
modèles de cases fiables sont soit réservés à la recherche (Magi), soit
entraînés avec Ultralytics, dont la licence AGPL-3.0 s'étend aux modèles
produits et imposerait l'AGPL à tout le dépôt. Recadrer la page à la main est
plus simple et toujours juste.

**Limites connues** : l'ordre de lecture ne connaît pas les cases. Quand une
grande case à droite est à côté de deux petites cases empilées à gauche,
l'ordre peut se tromper ; on peut toujours toucher la bulle voulue. Les
onomatopées dessinées sont détectées une fois sur deux environ : ce n'est pas
du texte de police, et le modèle hésite.

### Traduction de la bulle

Code : [`server/translate.py`](server/translate.py), route `POST /translate`,
affichage dans [`app/lib/screens/bubble_panel.dart`](app/lib/screens/bubble_panel.dart).

**Pourquoi** : le dictionnaire donne le sens de chaque mot, pas celui de la
phrase. Avec « お前は猫を食べた », on obtient « toi / (sujet) / chat / (objet) /
manger, au passé » : il reste à recoller les morceaux. La traduction de la
bulle entière sert à **vérifier** ce qu'on a compris : elle est donc **cachée
par défaut** et un toucher sur « Voir la traduction » la révèle (un autre la
recache). Le réglage « Traduction visible » l'affiche d'office.

**Le modèle** : [`Helsinki-NLP/opus-mt-ja-fr`](https://huggingface.co/Helsinki-NLP/opus-mt-ja-fr)
(Apache-2.0), un Transformer **encodeur-décodeur** de la famille MarianMT,
~76 M de paramètres. Même principe que manga-ocr, mais avec du texte en entrée :

```
« お前は猫を食べた »
   │  SentencePiece : découpe en sous-mots (▁お前 / は / 猫 / を / 食べ / た) → numéros
   ▼
ENCODEUR : chaque sous-mot devient un vecteur qui « regarde » toute la phrase
   │
   ▼
DÉCODEUR : écrit le français sous-mot par sous-mot ; l'attention croisée
           choisit les mots japonais utiles à chaque pas
   │  recherche en faisceau : on garde les 4 meilleures phrases en cours
   ▼
« Tu as mangé le chat. »          (découpage et traduction donnés pour l'exemple)
```

C'est une traduction **directe** japonais → français, sans passer par
l'anglais. Avant la traduction, le texte lu par l'OCR est nettoyé : les
retours à la ligne des colonnes de la bulle sont recollés, et les suites de
signes (« ！！！！ », « ………… ») réduites à deux.

**Pourquoi ce modèle** (vérifié le 17 déc. 2026) :

| Candidat | Licence | Taille | Pour | Contre |
|---|---|---|---|---|
| **opus-mt-ja-fr** (choisi) | Apache-2.0 | 76 M (~300 Mo, ~80 Mo en int8) | Petit, rapide sur CPU, visable sur téléphone en v2 | Entraîné sur des sous-titres et des phrases simples : le langage des mangas (argot, onomatopées) le met en difficulté |
| TranslateGemma 4B (Google) | conditions Gemma | 4 milliards (~3 Go) | Bien meilleur sur les phrases difficiles | Trop gros pour le téléphone ; licence non standard |
| NLLB-200 (Meta) | CC BY-NC 4.0 | 600 M et plus | Couvre 200 langues | Usage non commercial seulement |

**Mesure** : BLEU 33,6 sur Tatoeba ja→fr (chiffre de l'auteur du modèle). Sur
mes propres bulles : temps par bulle et part de traductions jugées justes, à
mesurer.

**Limites connues** : le modèle traduit une bulle sans contexte (il ne voit ni
l'image ni les bulles précédentes), donc les sujets sous-entendus, très
fréquents en japonais, sont parfois mal devinés (« je » au lieu de « il »).
Il ne connaît pas non plus le ton des personnages (お前 « toi », familier,
voire rude). La traduction est une aide pour vérifier, pas une vérité.

### Serveur API

Code : [`server/api.py`](server/api.py). FastAPI, sur le PC.

| Point d'accès | Entrée | Sortie |
|---|---|---|
| `GET /health` | — | `{"ok": true}` |
| `POST /detect` | photo + page à lire (`box`, facultatif) | zones de texte (`box` en fractions de la photo), dans l'ordre de lecture |
| `POST /read` | photo + cadre de la bulle (`box`, fractions de 0 à 1) | texte, mots, temps de chaque étape |
| `POST /analyze` | `{"text": "..."}` (texte corrigé à la main) | mots |
| `POST /translate` | `{"text": "..."}` (texte de la bulle) | traduction française |

- **Clé d'accès** : en-tête `X-API-Key`, comparée en temps constant. Pas de comptes.
- La photo est tournée selon son étiquette EXIF, puis recadrée sur la bulle.
- **Limite connue** : en `http://` sur le Wi-Fi de la maison, la clé circule en
  clair sur le réseau local. Acceptable chez soi ; HTTPS si le serveur sort du réseau local.

**Mesure** (`scripts/bench_api.py`) : temps de réponse médian et 90e centile : à mesurer.

### Appli mobile

Code : [`app/lib/`](app/lib/), détails dans [`app/README.md`](app/README.md).
Quatre onglets dans une barre flottante (on passe de l'un à l'autre en
glissant le doigt) : **Bibliothèque** (ses mangas, photo ou import des pages,
dossiers pour regrouper les tomes, photos de couverture),
**Révision** (série de jours, historique par mois, mots et kana, FSRS-6 avec le
paquet Dart `fsrs`), **Cours** (premiers pas, leçons de kana, paliers de
grammaire repliables, 80 kanji en 10 leçons) et
**Profil** (12 avatars et 39 badges dessinés). Toucher un
manga ouvre la **lecture** : bulles numérotées, panneau Mots / Kanji /
Grammaire, traduction cachée. Les pages restent sur le téléphone.

**Sons et animations.** Un bouton touché s'enfonce, et son trait se redessine
avec une autre graine, comme deux images d'un dessin animé au crayon
(`ui/pressable.dart`). Le bruit vient d'un seul endroit, l'onde que Flutter crée
sous le doigt (`sounds.dart`) : aucun écran n'a à y penser. Les bruitages
sont calculés par `scripts/make_sounds.py` (marimba, koto, clochette, pinceau ;
gamme pentatonique). Les bonnes réponses d'affilée montent la gamme. Seul le son d'ouverture contient une voix humaine, le « yonde »
assemblé par `scripts/make_intro_sound.py` à partir de deux mots enregistrés par
Tofugu et WaniKani (CC BY-SA 4.0). Il se tait quand le téléphone est en
silencieux. Tout se coupe et se règle dans les
Réglages.

**Importer un manga.** Le « + » de la Bibliothèque ouvre le sélecteur de
fichiers d'Android. On peut aussi « Ouvrir avec Yonde » un fichier, ou le
partager à Yonde depuis une autre appli (Fichiers, Drive, navigateur). Formats
lus (`lib/import/`) : **PDF** (chaque page rendue par PDFium à 2 000 px de
large, puis JPEG), **CBZ / ZIP** et **CBT / TAR** (les images de l'archive, en
ordre naturel : page2 avant page10 ; un ZIP sans images mais rempli de PDF
ou de CBZ donne un tome par fichier), **EPUB à pages images** (l'ordre de la
« spine » du livre, pas celui des noms) et les images seules. Le format est
reconnu par les premiers octets du fichier, pas par son nom. Le titre et le
tome sont devinés d'après le nom (« ワンピース 第3巻.cbz » → ワンピース, tome 3) ;
chaque fichier devient un tome, et les tomes d'un même titre se rangent seuls
dans un dossier. Refusés avec une explication : Kindle (AZW, KFX, MOBI), EPUB
chiffré (DRM) : Yonde ne contourne aucune protection ; RAR (.cbr) et 7z (.cb7),
pas encore lus. Les pages sont lues une à une : un tome de 200 pages ne tient
jamais en entier en mémoire.

**Trouver un manga.** La loupe de la Bibliothèque : on tape le titre connu en
français (« L'Attaque des Titans »), Yonde cherche dans
[Wikidata](https://www.wikidata.org) (données CC0, interrogées en ligne,
rien d'embarqué ; `lib/find/wikidata.dart`) et donne le titre japonais
(進撃の巨人), l'auteur, l'éditeur et l'année. La fiche « Où le lire »
(`lib/find/where_to_read.dart`) propose le site de lecture gratuite de
l'éditeur (Jump+ pour Shūeisha, Magazine Pocket pour Kōdansha, ComicWalker
pour Kadokawa…), puis deux sites qui donnent un fichier à importer
(マンガ図書館Z, PDF après achat pour une partie des titres ; BOOTH, auteurs
indépendants), enfin BOOK☆WALKER (achat possible depuis la France, lecture
dans son appli) et Amazon.co.jp. Les liens s'ouvrent dans le navigateur intégré
(`screens/browser_screen.dart`, `webview_flutter`). Pour ménager l'API (qui
limite le nombre de requêtes), seuls les résultats qui ressemblent à un manga
sont lus en détail, et une recherche déjà faite reste en mémoire.

**Sauvegarde.** Désinstaller l'appli efface tout. Les Réglages enregistrent donc
la progression (cartes FSRS, mots, cours, badges, réglages) dans un fichier JSON,
et la reprennent (`backup.dart`). Le fichier est relu en entier avant de
remplacer quoi que ce soit, et l'ancien état revient en cas d'échec. Les pages de
mangas n'y sont pas. Le sélecteur de fichiers est celui d'Android
(`file_picker`, licence MIT) : aucune permission en plus.

**Cartes de révision.** Une carte à la fois, au milieu de l'écran
(`ui/review_card.dart`). La première fois, on trace le mot en suivant un modèle,
puis aussitôt de tête ; il revient une fois dans les 24 heures (`schedule.dart`).
Ensuite alternent la lecture (le dessin est montré) et l'écriture de mémoire.
Chaque trait est comparé à celui de KanjiVG (`strokes.dart`) : tracé et modèle
sont ramenés à 24 points, puis on compare d'abord la **forme**, une fois le tracé
recentré et remis à la bonne taille. La place et la taille ont une large
tolérance (32 sur un dessin de 109 ; de 0,45 à 2 fois la longueur), avec deux
garde-fous : le trait ne doit pas ressembler davantage à un autre trait du
caractère, et il reste plus long ou plus court que ses parallèles (土 et 士,
未 et 末). Un tracé qui ressemble plus au modèle une fois retourné est bon mais à
l'envers. Le trait accepté est redessiné à sa place.
*Mesure* (`test/strokes_test.dart`, 80 kanji et 142 kana, 8 190 traits simulés,
donc à confirmer avec de vrais tracés) :

| Bons traits acceptés | Avant | Maintenant |
|---|---|---|
| Kana, main qui tremble | 88,8 % | 100 % |
| Kana décalés, de 0,7 à 1,15 fois leur taille | 47,2 % | 97,2 % |
| Kanji, main qui tremble | 96,0 % | 99,8 % |
| Kanji décalés, de 0,7 à 1,15 fois leur taille | 50,8 % | 94,7 % |

En échange, quand le caractère est décalé, un autre de ses traits passe un peu
plus souvent pour le bon : 2,3 % des cas pour les kana (0,8 % avant), 5,0 % pour
les kanji (1,8 % avant). Les deux points de ゛ sont acceptés dans les deux ordres.
Moins de 0,1 % des traits à l'envers sont acceptés.

*Longs traits courbes.* De vrais tracés (relevés sur une photo de mes notes,
`test/romain_strokes.dart`) ont montré ce que la simulation ratait : み et ぬ bien
écrits étaient refusés. Comparer point à point suppose que chaque partie du trait
occupe la même part de la longueur ; une boucle un peu plus grande décale tout le
reste. Ces traits ont donc droit à une comparaison **élastique** (déformation
temporelle dynamique, ou DTW), qui cherche la meilleure correspondance entre les
deux lignes. En contrepartie, un tracé plus proche d'un caractère voisin est
refusé et nommé : « Là, tu écris め ».
*Mesure* : les 5 tracés relevés passent (2 sur 5 avant). Sur une écriture simulée
plus réaliste (proportions, inclinaison, boucles ; `test/handwriting.dart`), les
kana passent de 97,8 à 99,3 % acceptés et les kanji de 98,2 à 98,5 %. Sur 14 cas
de sosies (め pour ぬ, ろ pour る, ツ pour シ…), le mauvais caractère est accepté dans
0 à 2 % des essais, sauf れ écrit pour わ ou ね (7 à 10 %).

L'ordre est tiré au hasard en évitant les enchaînements déjà vus.

**Randori.** Un entraînement libre, au hasard et sans fin, sur les hiragana, les
katakana, les kanji de base ou toute la collection (`randori.dart`). Il ne
modifie pas le calendrier de FSRS.

**Kana confondus.** Vus un par un, deux sosies semblent connus ; il faut les
voir ensemble. L'appli retient le kana répondu à la place du bon, au clavier ou au
tracé (`confusions.dart`). Une confusion compte 4 points, une bonne réponse en
retire 1 ; à 6, donc à la deuxième confusion rapprochée, un **face-à-face** s'ouvre
(`screens/duel_screen.dart`) : les deux côte à côte avec ce qui les distingue, puis
des questions dans le désordre, lecture et écriture, jusqu'à deux tours de suite
sans faute. Les groupes de sosies appris se lancent aussi à la main, dans Hiragana
et Katakana. FSRS n'est pas touché.

**Historique.** Chaque jour prend une des 3 couleurs selon le nombre de cartes
revues : moins de 15, de 15 à 39, 40 et plus (`progress.dart`).

### Appli autonome (v2) : tout sur le téléphone

Le serveur du PC devient facultatif (réglage « Calcul sur le téléphone », le
serveur reste en repli). Les modèles sont convertis au format **ONNX** et
exécutés par **ONNX Runtime** dans l'appli (paquet Dart
[`flutter_onnxruntime`](https://pub.dev/packages/flutter_onnxruntime), MIT).

```
PC (une fois)                                   Téléphone (à chaque bulle)
scripts/export_mobile.py                        app/lib/local/
  détecteur  -> detector.onnx (float32)           détection   -> detect_decode.dart
  manga-ocr  -> ocr_encoder + ocr_decoder (int8)  OCR         -> onnx_models.dart
  opus-mt    -> mt_encoder + mt_decoder (int8)    découpage   -> deinflect.dart + segmenter.dart
  dict.sqlite (copie)                             dictionnaire-> sqlite_dict.dart
scripts/push_models.ps1 (câble USB, adb) ──────►  traduction  -> onnx_models.dart + text_tools.dart
```

**Encodeur-décodeur en deux graphes.** L'OCR et la traduction écrivent leur
réponse un morceau à la fois. L'encodeur tourne une fois ; le **pas de
décodeur** tourne à chaque caractère, avec une mémoire K/V de taille fixe pour
ne pas tout recalculer. Le décodeur est réécrit couche par couche
([`server/mobile/decoders.py`](server/mobile/decoders.py)) et vérifié :
même suite de caractères que `model.generate` (tests sur de petits modèles,
puis rapport sur les vrais modèles). L'appli refait aussi la **recherche en
faisceau** de l'original (4 phrases en cours, interdiction de répéter 3
caractères de suite pour l'OCR) : le pas de décodeur traite les 4 phrases à
la fois et renvoie leurs 16 meilleurs morceaux suivants. Une première version
gloutonne (un seul candidat) ratait 10 bulles sur 40, même sans int8.

**Quantification int8 = base de mesure.** Les poids des produits matriciels
passent de 4 octets à 1 (quantification dynamique d'ONNX Runtime, sans
calibration). C'est le point de départ chiffré (taille, vitesse, écart avec
l'original dans `data/mobile/rapport.md`) avant le vrai chantier : **alléger
manga-ocr** (distillation). Contrairement à ce qu'on pourrait croire, le poste
lourd est l'**encodeur ViT** (~86 M paramètres, 91 Mo en int8), pas le
décodeur (2 couches, ~25 M, 27 Mo) : c'est donc le ViT qu'il faut distiller
en premier.

**Découpage sans Sudachi.** Sudachi n'existe pas en Dart. Sur le téléphone,
chaque morceau de la phrase est **déconjugué par règles** (食べられなかった →
食べる + passif + négation + passé, comme les extensions Yomitan ou 10ten),
puis cherché dans le dictionnaire. Parmi tous les découpages possibles, on
garde le moins « cher » (un **treillis**, comme Sudachi ou MeCab, mais avec
des coûts écrits à la main au lieu d'un modèle appris) : 10 par mot, plus des
pénalités pour les pièges vus sur de vraies phrases (mot rare en kana qui
avale une particule, 今日は au lieu de 今日 + は…). S'y ajoute un coût de
**voisinage** entre deux mots qui se suivent : deux particules comme も + を ne
se collent pas, donc 大きいももを donne もも « pêche » et non も + も.

Trois cas sont traités à part, parce que le dictionnaire ne peut pas aider : les
noms de personnes devant くん, さん… (ゆうたくん), le bégaiement (べ、別に) et les
fins de mot étirées ou coupées (よっ！).

Mesure contre Sudachi (24 déc. 2026, `scripts/compare_segment.py`), sur 40
répliques de contrôle jamais utilisées pour régler les coûts :

| Frontières de mots, 40 répliques de contrôle | v1.5 | Maintenant |
|---|---|---|
| Accord brut (F1) | 77,6 % | 83,4 % |
| Accord hors conventions (F1) | 81,8 % | 88,3 % |
| Phrases découpées pareil, hors conventions | 19/40 | 25/40 |

« Hors conventions » : 好きです en un mot ou 好き + です, 五時 ou 五 + 時, ce n'est
une faute ni d'un côté ni de l'autre ; ces cas sont recollés avant de comparer.
Sudachi n'est pas parfait non plus : une partie des écarts restants vient de lui.
Le texte reste corrigeable à la main.

Mesures du 19 déc. 2026 (`data/mobile/rapport.md`, 40 bulles de 11 pages de
*Black Jack ni Yoroshiku*, PC 4 cœurs) :

| Mesure | Valeur |
|---|---|
| Taille sur le téléphone | ~523 Mo : détecteur 172 Mo (float32), OCR 118 Mo (int8, au lieu de 461), traduction 141 Mo (int8, au lieu de 559), dictionnaire 92 Mo |
| Détection : bulles identiques à l'original | 71/71 (cadres identiques) |
| OCR : bulles identiques à l'original | 40/40 en float32, 39/40 en int8 (CER 0,5 %) |
| OCR : temps par bulle (PC) | 142 ms en int8, contre 349 ms pour l'original PyTorch |
| Traduction : phrases identiques au serveur v1 | 20/20 en float32, 6/20 en int8 (surtout des reformulations : « ici » pour « là ») |
| Temps par bulle sur le téléphone (Galaxy A54, photo papier, 6 bulles) | OCR 0,9 à 2 s (~1,1 s en médiane), découpage 7 à 100 ms, traduction 0,4 à 0,9 s (réglage « Temps de calcul ») |

Défauts connus, à corriger en v3 :
- quand JMdict n'a pas de sens en français, la fiche affiche l'anglais
  (いい « good, excellent », そういう « such, like that ») ;
- quelques mots coupés bizarrement, surtout quand l'OCR d'une photo papier
  mélange l'ordre des colonnes ;
- l'OCR (encodeur ViT) reste le poste lent : c'est la cible de la distillation.

Deux pièges trouvés en route, utiles si tu exportes d'autres modèles :
- l'original ne garde pas le caractère le plus probable à chaque pas mais les
  4 meilleures lectures (recherche en faisceau) : une version gloutonne ratait
  10 bulles sur 40, en float32 comme en int8 ;
- opus-mt-ja-fr met souvent sa plus forte probabilité sur `<pad>`, interdit :
  il faut l'enlever **avant** le softmax, sinon le faisceau compare des scores
  incomparables et la traduction se répète.

**Vérifier le découpage sur le vrai dictionnaire** (sur le PC) :
`python scripts/compare_segment.py ref`, puis dans `app\` :
`flutter test test/real_dict_test.dart`, puis
`python scripts/compare_segment.py score` (résultat dans `data/mobile/segment.md`).

**Installer les fichiers de lecture.** L'appli télécharge elle-même modèles et
dictionnaire depuis une release GitHub (Réglages > Fichiers de lecture) : reprise
après une coupure, empreinte SHA-256 vérifiée, et seuls les fichiers changés sont
repris lors d'une mise à jour. Code : [`model_download.dart`](app/lib/local/model_download.dart).
Pour essayer un nouvel export sans le publier : `pip install -e ".[ocr,mobile,dev]"`,
`python scripts/export_mobile.py`, `flutter run`, puis `.\scripts\push_models.ps1`.

**Publication** : signature, tests entre amis et règles de Google Play sont
décrits dans [`docs/play-store.md`](docs/play-store.md).

### Catalogue de contenus gratuits

Pour lire sans avoir son manga sous la main, la Bibliothèque ouvre un **catalogue** (bouton livre vert) réservé aux niveaux **débutant** et **débutant avancé**.

| Contenu | Où il est | Licence |
|---|---|---|
| 7 histoires débutant (dont 2 contes simplifiés : ももたろう, かさじぞう), écrites par IA pour le projet et signalées comme telles | Dans l'appli (`app/assets/catalog/`) | CC BY 4.0 |
| 14 contes du domaine public : 楠山正雄 (桃太郎, 一寸法師, 浦島太郎…), 新美南吉 (手袋を買いに, ごん狐), 宮沢賢治 (注文の多い料理店, どんぐりと山猫) | Téléchargés sur [Aozora Bunko](https://www.aozora.gr.jp) par `scripts/build_catalog.py` (à lancer avec internet), puis intégrés à l'appli | Domaine public (auteurs morts avant 1967) |
| Bientôt : albums [Global Storybooks](https://global-asp.github.io/storybooks-english/) avec audio | — | CC BY 3.0 |

**Trois écritures pour une même histoire.** Un débutant lit les kana mais pas encore les kanji. Le script découpe chaque texte en mots avec Sudachi et garde la lecture de chaque mot qui contient un kanji. L'appli affiche alors, au choix :

- **かな** : chaque mot à kanji est remplacé par sa lecture (雨 → あめ), avec un petit espace entre les mots, comme dans les livres pour enfants japonais ;
- **漢字 1** : on garde les mots dont tous les kanji sont parmi les 80 kanji de 1re année d'école japonaise (雨, 大, 先生), avec furigana ; les autres passent en kana (家族 → かぞく) ;
- **原文** : le texte original, avec furigana.

Les furigana ne couvrent que les kanji : 食べました + たべました donne た au-dessus de 食 seulement (on retire les kana communs au début et à la fin du mot). Toucher une phrase l'analyse comme une bulle de manga : mots, sens, traduction, ajout à la collection.

**Lectures.** Sudachi se trompe parfois : sur les 180 mots à kanji des histoires débutant, la relecture a trouvé 2 lectures fausses (四人 lu よんにん au lieu de よにん, 宝物 lu ほうもつ au lieu de たからもの). On les impose avec la notation d'Aozora Bunko, `四人《よにん》` ; une lecture à cheval sur deux mots de Sudachi (四 / 人) les fusionne. Les textes d'Aozora contiennent déjà ces lectures, choisies par l'éditeur : elles priment sur Sudachi.

Mettre à jour le catalogue (depuis la racine, venv du serveur actif) :

```
python scripts/build_catalog.py            # télécharge les contes Aozora (cache : data/aozora/)
python scripts/build_catalog.py --offline  # sans réseau : histoires locales + contes déjà en cache
```

### Cours de grammaire

Sans grammaire, des kanji isolés ne font pas des phrases. L'onglet Cours propose donc un parcours de **48 unités de 5 à 8 minutes en 6 paliers, de zéro à A2** (à peu près le JLPT N4). Les 6 paliers sont écrits : 1 « Se présenter » ; 2 « La journée » (verbes en ます, を, で, へ, heures, inviter, 〜たいです) ; 3 « Décrire et comparer » (passé des adjectifs, は et が, できます, より, acheter, ね / よ, から / けど) ; 4 « Forme neutre et forme en て » (les 3 groupes de verbes, ない, た, parler entre amis, て, てください, ている, てもいい) ; 5 « Raconter et donner son avis » (décrire un nom, と おもう, た ことが ある, たり, とき / まえに / あとで, ので / んです, なければ ならない, そう / みたい) ; 6 « Échanger, et la langue des mangas » (あげる / くれる / もらう, rendre service, potentiel, volitif, たら, と / ば, passif, ちゃう / てる / じゃん / って).

**L'écran Cours** a quatre parties bien séparées : Débuter (kana), Grammaire, Kanji, Mini-cours. Chacune commence par une case « Premiers pas » qui explique en quelques lignes ce qu'on y fait et comment.

**Les mini-cours.** Hors du parcours et ouverts dès le début, ils traitent un point propre au japonais en une seule séance, sur le même modèle qu'une unité. Quatre pour l'instant : les compteurs (〜ひき pour les petits animaux, 〜ほん pour les objets longs, 〜まい, 〜さつ, 〜だい, 〜こ, 〜にん, 〜つ) ; l'heure et la date (minutes, mois, jours à part comme ついたち ou はつか) ; la famille (mots modestes pour la sienne, polis pour celle des autres) ; les onomatopées des mangas (ドキドキ, ザーザー, シーン…).

**Comment une unité marche.** Toujours 5 étapes : les mots (8 au plus, avec la voix) ; une petite scène à écouter, traduction cachée ; la règle en 3 lignes de français simple et le piège courant ; 8 à 9 exercices dont l'effort monte (écouter et choisir, choisir la particule, remettre les mots dans l'ordre, écrire la phrase) ; le bilan. Une réponse fausse montre pourquoi et la question revient à la fin. Les mots de l'unité rejoignent la collection et sont révisés avec FSRS.

**Pourquoi cet ordre.** Le plan s'appuie sur la recherche : se tester et espacer les révisions sont les techniques les plus efficaces (Dunlosky et al., 2013) ; une règle dite explicitement aide plus qu'une règle à deviner ; les apprenants du japonais acquièrent les formes dans un ordre fixe (forme en ます, puis forme en て, puis donner/recevoir et passif ; théorie de la processabilité, Iwasaki 2013), que les paliers suivent. La forme neutre, celle des mangas, arrive au palier 4, plus tôt que dans les manuels.

**Écrire sans clavier japonais.** On tape en romaji sur le clavier habituel et l'appli écrit en hiragana pendant la frappe (`app/lib/course/romaji.dart`) : « tabemasu » → たべます, « kitte » → きって, « konnichiha » → こんにちは. Les particules se tapent comme au clavier japonais (は = « ha ») ; « wa » est accepté, avec une remarque.

**La voix.** La synthèse vocale d'Android (paquet `flutter_tts`) lit les mots, la scène et les phrases d'écoute. Il suffit d'avoir téléchargé la voix japonaise dans les réglages du téléphone (Samsung : Paramètres > Gestion globale > Synthèse vocale).

**Le vocabulaire.** `scripts/build_vocab.py` prend les listes JLPT N5 et N4 de Jonathan Waller (1 386 mots) et les trie par fréquence réelle (wordfreq : sous-titres, Wikipédia, web) dans `course/vocab_n5n4.tsv`. Les mots des unités en viennent ; un test vérifie qu'aucun mot ne sort de la liste sans raison écrite (formules comme はじめまして, nationalités en 〜じん).

**Mesures.** Mots déjà vus dans les unités, mesuré par `app/test/grammar_test.dart` (cible 98 %) : histoire du palier 1 (« 新しい友達 ») 102 sur 103 (99 %) ; histoire du palier 2 (« 日曜日 ») 87 sur 87 (100 %) ; histoire du palier 3 (« 学校のパーティー ») 96 sur 96 (100 %) ; histoire du palier 4 (« 傘 », la première en langage courant) 70 sur 70 (100 %) ; histoire du palier 5 (« おじいさん ») 93 sur 93 (100 %) ; histoire du palier 6 (« がんばろう！ », répliques familières) 97 sur 97 (100 %). Un verbe conjugué compte comme connu quand sa forme en ます l'est (行きました → いきます), un adjectif au passé quand sa forme simple l'est (楽しかった → たのしい) ; à partir du palier 4, les formes des verbes vus comptent aussi (ない, た, て, ている, puis たり, なければ, そう, potentiel, volitif, passif, ちゃう…). À mesurer sur le téléphone : réussite au premier essai par unité (cible 75 à 90 %), durée d'une unité (cible 8 min ou moins).

## Données, modèles et licences

Le code de ce dépôt est sous licence **MIT** (voir [`LICENSE`](LICENSE)). Les données et modèles tiers gardent leur propre licence ; ils sont téléchargés par script et ne sont pas versionnés ici.

| Brique | Rôle | Licence | Obligation |
|---|---|---|---|
| [JMdict](https://www.edrdg.org/jmdict/j_jmdict.html) (EDRDG) | Dictionnaire japonais multilingue | CC BY-SA 4.0 | Attribution à l'EDRDG, partage à l'identique des données dérivées |
| [Jibiki](https://jibiki.fr/data/) | Dictionnaire japonais-français | CC0 (données), LGPL (plateforme) | Aucune ; on cite la source |
| [manga-ocr](https://github.com/kha-white/manga-ocr) (code et modèle `kha-white/manga-ocr-base`) | OCR du texte de manga | Apache-2.0 | Garder l'avis de licence |
| [SudachiPy](https://github.com/WorksApplications/sudachi.rs) + SudachiDict core | Découpage en mots, lectures | Apache-2.0 | Garder l'avis de licence |
| [FastAPI](https://fastapi.tiangolo.com) | API | MIT | — |
| [comic-text-and-bubble-detector](https://huggingface.co/ogkalu/comic-text-and-bubble-detector) (ogkalu) | Repérer les bulles sur la page | Apache-2.0 | Garder l'avis de licence |
| [opus-mt-ja-fr](https://huggingface.co/Helsinki-NLP/opus-mt-ja-fr) (Helsinki-NLP, OPUS-MT) | Traduire la bulle en français | Apache-2.0 | Garder l'avis de licence ; citer OPUS-MT |
| [transformers](https://github.com/huggingface/transformers) (Hugging Face) + [SentencePiece](https://github.com/google/sentencepiece) | Faire tourner les modèles | Apache-2.0 | Garder l'avis de licence |
| [ONNX Runtime](https://github.com/microsoft/onnxruntime) + [flutter_onnxruntime](https://pub.dev/packages/flutter_onnxruntime) | Modèles sur le téléphone (v2) | MIT | Garder l'avis de licence |
| [sqflite](https://pub.dev/packages/sqflite) | Dictionnaire SQLite sur le téléphone (v2) | BSD-2 | Garder l'avis de licence |
| [PDFium](https://pdfium.googlesource.com/pdfium/) + [pdfrx](https://pub.dev/packages/pdfrx) | Lire les PDF importés | BSD-3 (PDFium), MIT (pdfrx) | Garder l'avis de licence (`assets/legal/pdfium.txt`) |
| [archive](https://pub.dev/packages/archive) + [image](https://pub.dev/packages/image) | Ouvrir CBZ, ZIP, TAR, EPUB ; compresser les pages des PDF | MIT | Garder l'avis de licence |
| [Wikidata](https://www.wikidata.org) | Titre japonais d'un manga cherché en français | CC0 | Aucune ; on cite la source dans l'écran |
| [webview_flutter](https://pub.dev/packages/webview_flutter) | Navigateur intégré | BSD-3 | Garder l'avis de licence |
| [receive_sharing_intent](https://pub.dev/packages/receive_sharing_intent) | Recevoir un fichier partagé par une autre appli | Apache-2.0 | Garder l'avis de licence |
| [Aozora Bunko](https://www.aozora.gr.jp) | Contes du domaine public (catalogue) | Domaine public | On garde la notice de fin (édition source, bénévoles), visible dans « Crédits » |
| Histoires de `catalog/histoires/` | Catalogue débutant | CC BY 4.0 | Créditer « Yonde » |
| Listes JLPT N5/N4 de [Jonathan Waller](https://www.tanos.co.uk/jlpt/) (version CSV [elzup/jlpt-word-list](https://github.com/elzup/jlpt-word-list)) | Mots du cours de grammaire | CC BY | Créditer l'auteur (`course/LICENCE.md`) |
| [wordfreq](https://github.com/rspeer/wordfreq) (Robyn Speer) | Ordre des mots par fréquence | Données CC BY-SA 4.0 (code Apache-2.0) | `course/vocab_n5n4.tsv` est donc sous CC BY-SA 4.0 |
| [KanjiVG](https://kanjivg.tagaini.net) (Ulrich Apel) | Ordre et sens des traits de 6 744 caractères | CC BY-SA 3.0 | Créditer l'auteur ; `app/assets/strokes/kanjivg.bin`, converti par `scripts/build_strokes.py`, garde cette licence |
| [Enregistrements Tofugu / WaniKani](https://github.com/tofugu/japanese-vocabulary-pronunciation-audio) | La voix de `assets/sounds/intro.wav` | CC BY-SA 4.0 | Créditer Tofugu et WaniKani ; le son obtenu est sous la même licence |
| [audioplayers](https://pub.dev/packages/audioplayers) | Jouer les bruitages | MIT | Garder l'avis de licence |
| [flutter_tts](https://pub.dev/packages/flutter_tts) | Voix japonaise (synthèse du téléphone) | MIT | Garder l'avis de licence |

Le dictionnaire fusionné dérive de JMdict : sa version publiée est sous CC BY-SA
4.0, avec attribution à l'EDRDG. Elle se construit avec `--public`, qui laisse de
côté les traductions françaises de JMdict (droits de projets tiers, non couverts
par la licence de l'EDRDG) : son français vient de Jibiki et de
`server/dictionary/francais.tsv`, dérivé de JMdict et donc lui aussi sous
CC BY-SA 4.0 (et non MIT).

Ce tableau est complété à chaque brique intégrée, en vérifiant la licence à la source.

## Droits d'auteur

- **Aucune page de manga n'est stockée dans ce dépôt**, ni dans les tests ni dans les exemples. Le dépôt ne contient que des textes du domaine public ou écrits pour le projet.
- L'appli ne distribue aucun contenu : elle sert uniquement à lire des mangas que l'on possède (papier ou numérique acheté).

## Licence

[MIT](LICENSE) © 2026 Romain Langlois
