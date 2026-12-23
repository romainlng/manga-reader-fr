# app/ : l'appli mobile (Flutter, Android)

L'appli a 4 onglets, dans une barre qui flotte en bas de l'écran :

- **Bibliothèque** : tes mangas en couvertures. Le « + » photographie une page
  ou importe des captures ; toucher un manga ouvre la lecture.
- **Lecture** : la page reste en japonais. Le serveur trouve les bulles ;
  toucher une bulle ouvre un panneau avec la phrase (furigana au choix), la
  traduction française (cachée : « Voir la traduction » la révèle) et trois
  onglets : Mots, Kanji (vert = déjà dans ta collection, rouge = nouveau)
  et Grammaire.
- **Révision** : la série de jours (flamme dessinée), les cartes du jour en
  deux cases (« Kanji » : les mots trouvés en lisant ; « Cours » : mots des
  leçons, puis kana) et ta collection (voir « Ma collection »).
- **Cours** : premiers pas, leçons de hiragana et de katakana (rangée par
  rangée), et les 80 premiers kanji en 10 leçons (voir « Les cours »).
- **Profil** : pseudo, chiffres, 6 derniers badges (sur 39). La roue ⚙ ouvre les Réglages (thème
  clair / sombre / auto, furigana, traduction visible ou cachée, serveur).

Les pages restent sur le téléphone (dossier privé de l'appli), jamais sur
GitHub. La version de développement peut encore envoyer la page en cours au
serveur de ton PC (v1) ; la version publiée fait tout sur le téléphone.

## Lancer l'appli sur le téléphone

Téléphone branché en USB, débogage USB activé :

```powershell
cd app
flutter pub get
flutter run
```

Pendant que l'appli tourne, touche `r` dans le terminal pour recharger après une
modification (hot reload), `R` pour la redémarrer et `q` pour quitter.

## Lancer les tests

```powershell
cd app
flutter test                            # tous les tests
flutter test test/answer_check_test.dart  # un seul fichier
```

## Fichiers

| Fichier | Rôle |
|---|---|
| `lib/main.dart` | point d'entrée : charge les données, applique le thème, ouvre les 4 onglets |
| `lib/ui/cartoon.dart` | la direction artistique : couleurs pastel, thème clair/sombre, boutons, cartes, barre d'onglets flottante |
| `lib/ui/text_prompt.dart` | boîte de saisie réutilisable (titre, pseudo, texte d'une bulle) |
| `lib/screens/library_screen.dart` | onglet Bibliothèque (couvertures, import de pages) |
| `lib/ui/book.dart`, `lib/ui/covers.dart` | livres en volume, couvertures dessinées, grille de deux par ligne |
| `lib/japanese_titles.dart` | titre japonais des couvertures (saisi, connu, ou numéro du tome) |
| `lib/screens/reader_screen.dart` | lecture d'une page : bulles, choix de la page au doigt, pages suivantes |
| `lib/screens/bubble_panel.dart` | le panneau d'une bulle : phrase, Mots / Kanji / Grammaire |
| `lib/screens/revision_screen.dart` | onglet Révision (série, cartes du jour, collection) |
| `lib/schedule.dart` | quand une carte revient (FSRS, 2e passage dans les 24 h) et dans quel ordre |
| `lib/ui/question_cards.dart` | une question sur un kana ou un mot, commune aux révisions et au Randori |
| `lib/randori.dart`, `lib/screens/randori_screen.dart` | l'entraînement sans fin |
| `lib/confusions.dart`, `lib/screens/duel_screen.dart` | les kana confondus : sosies, astuces, face-à-face |
| `lib/screens/course_screen.dart` | onglet Cours (premiers pas, kana, 10 leçons de kanji) |
| `lib/screens/kana_course_screen.dart` | leçons de kana : les rangées d'une écriture, puis une rangée (kana, romaji, mot d'exemple) |
| `lib/screens/kanji_lesson_screen.dart` | une leçon de kanji : 8 fiches puis un quiz |
| `lib/course/kanji_lessons.dart` | les 80 kanji de 1re année (sens, lectures, exemple) en 10 leçons, et le quiz |
| `lib/course/kana_examples.dart` | un mot d'exemple pour chacun des 142 kana |
| `lib/course/course_progress.dart` | les leçons de kanji terminées |
| `lib/screens/profile_screen.dart` | onglet Profil (chiffres, badges) |
| `lib/badges.dart` | les 39 badges : comment les gagner, leur dessin |
| `lib/achievements.dart` | badges et kanji dans l'ordre où tu les as eus, et ce qui reste à fêter |
| `lib/ui/celebration.dart` | la fête plein écran (série prolongée, badges) |
| `lib/screens/collection_screen.dart`, `kanji_screen.dart` | tous tes kanji et tes mots ; la fiche d'un kanji |
| `lib/course/kanji_notes.dart` | mode d'emploi et 2 mots de plus pour chacun des 80 kanji du cours |
| `lib/screens/tutorial_screen.dart` | les 4 pages de la première ouverture |
| `lib/ui/drawings.dart` | dessins peints en Dart : la flamme de la série, les médailles des badges |
| `lib/ui/snappy_physics.dart` | glissement entre onglets plus nerveux |
| `lib/screens/app_settings_screen.dart` | Réglages : thème, furigana, serveur |
| `lib/backup.dart`, `lib/screens/backup_tiles.dart` | la progression dans un fichier : l'enregistrer, la reprendre |
| `lib/screens/models_screen.dart`, `lib/local/model_download.dart` | téléchargement des modèles et du dictionnaire |
| `lib/screens/legal_screens.dart` | confidentialité, crédits et licences |
| `lib/app_data.dart` | les données partagées par les écrans (kana, mots, mangas, préférences) |
| `lib/app_prefs.dart` | thème, furigana, pseudo |
| `lib/library.dart` | la liste des mangas et de leurs pages (JSON) |
| `lib/page_files.dart` | enregistre les images des pages dans le dossier de l'appli |
| `lib/progress.dart` | série de jours, semaine en cours, kanji d'un texte, kanji connus |
| `lib/kana_data.dart` | les 142 kana (30 rangées) et les romaji acceptés |
| `lib/answer_check.dart` | vérifie la réponse tapée (espaces, majuscules, variantes comme « si » pour し) |
| `lib/deck.dart` | le paquet de kana : cartes FSRS, cartes dues, nouvelle rangée, faute de frappe, JSON |
| `lib/vocab_deck.dart` | le paquet de mots ajoutés depuis les bulles (FSRS aussi) |
| `lib/storage.dart` | sauvegarde sur le téléphone (`shared_preferences`) |
| `lib/api_client.dart`, `lib/bubbles.dart`, `lib/reading.dart` | dialogue avec le serveur (/detect, /read) et lecture des réponses |
| `lib/word_view.dart` | la phrase découpée en mots, et la fiche d'un mot |
| `lib/review_screen.dart`, `lib/vocab_screen.dart` | les écrans de révision (kana, mots) |
| `lib/settings.dart`, `lib/settings_screen.dart` | adresse du serveur et clé d'accès |

## Comment marche l'interface

1. **Un seul thème, deux jeux de couleurs.** `buildTheme` construit le thème
   Material ; l'extension `Cartoon` ajoute les couleurs qui changent entre
   clair et sombre (fond, cartes, contours, ombre). Un écran les lit avec
   `Cartoon.of(context)`. Les pastels (jaune, rose, ciel, menthe, lavande)
   restent les mêmes dans les deux modes.
2. **Le style tient en trois règles** : contours épais, ombre décalée sans
   flou (`CartoonBox`, `CartoonButton`), fond tramé de petits points
   (`Halftone`), comme les trames d'impression des mangas.
3. **Le thème change sans redémarrer** : `AppPrefs` est un `ChangeNotifier` ;
   `MangaApp` l'écoute avec un `ListenableBuilder` et se redessine dès que tu
   choisis Clair, Sombre ou Auto.
4. **La barre d'onglets flotte, et on glisse d'un onglet à l'autre** (`PageView`) : les onglets sont dans un `Stack`, la barre
   est posée par-dessus en bas, et chaque liste garde une marge en bas
   (`FloatingTabBar.reservedHeight`) pour que rien ne reste caché dessous.
5. **Kanji vert ou rouge** : un kanji est « connu » s'il apparaît dans un mot de
   ta collection (`knownKanji`). La couleur est toujours doublée d'un symbole
   (✓ appris, + nouveau) pour rester lisible sans distinguer le rouge du vert.
6. **La série 🔥** se calcule à partir du journal des révisions (kana et mots) :
   nombre de jours d'affilée avec au moins une carte, en finissant aujourd'hui
   ou hier (la série n'est pas perdue avant la fin de la journée).

À venir : la traduction de la bulle entière, dans la bulle. Le serveur n'a
pour l'instant qu'un dictionnaire mot à mot ; il faudra une route `/translate`
(modèle opus-mt-ja-fr, licence Apache-2.0).

## Les cours

**Kana.** Chaque écriture (hiragana, katakana) a 15 rangées : les 10 de base,
puis les 5 rangées avec ゛ ou ゜ (が, ざ, だ, ば, ぱ). La leçon d'une rangée montre
chaque kana, sa lecture en romaji et un mot d'exemple (hiragana : mots du
quotidien ; katakana : mots venus d'autres langues, leur usage principal).
« Apprendre cette rangée » l'ajoute au paquet de révision FSRS et lance
l'entraînement. Les rangées suivent l'ordre du paquet (hiragana d'abord) ;
l'appli continue aussi d'en ajouter une par jour toute seule.

**Kanji.** Les 80 kanji de 1re année d'école japonaise (学年別漢字配当表), en 10
leçons de 8, regroupés par thème (nombres, nature, corps…). Pour chaque kanji :
son sens, ses lectures kun (japonaise, en hiragana) et on (venue du chinois,
en katakana, surtout dans les mots composés), et un mot d'exemple qui
n'utilise, autant que possible, que des kanji déjà vus. Puis un quiz de 16
questions (le sens du kanji, la lecture du mot) ; une réponse fausse revient à
la fin. Une leçon terminée :
- débloque la suivante ;
- fait passer ses kanji au vert dans les bulles ;
- ajoute ses 8 mots d'exemple à la collection (révisés avec FSRS) ;
- les écrit en kanji dans les histoires, écriture « Mes 漢字 » : un mot ne garde
  ses kanji que s'ils ont tous été appris, sinon il s'écrit en kana.

Mesure : couverture = kanji appris / 80 (affichée dans l'onglet Cours), et
réponses justes du premier coup au quiz (affichées en fin de leçon).

## Badges

39 badges en 8 familles, chacune avec sa forme de médaille : lecture
(hexagone bleu), kana (rosette), kanji (hexagone vert), mots (rond jaune),
série de jours (sceau orange avec la flamme), révisions (écusson) et « Bases
complètes ». Les médailles sont peintes en Dart (`lib/ui/drawings.dart`), pas
des images : elles restent nettes à toutes les tailles et suivent le thème
sombre. Toucher un badge dit comment le gagner et où tu en es.

Un badge gagné le reste, même si tu retires des mots ensuite. Au retour à
l'accueil, une fête plein écran annonce la série prolongée puis les nouveaux
badges : deux pages au plus, un toucher suffit pour passer, et le réglage
« Fêtes plein écran » la désactive.

## Ma collection

Tous tes kanji (cours et lectures), du plus récent au plus ancien. Toucher un
kanji ouvre sa fiche : comment l'utiliser, des mots d'exemple, et tes cartes
qui le contiennent. Les 80 kanji du cours ont un mode d'emploi écrit à la main
(`lib/course/kanji_notes.dart`, lectures comparées à celles de Sudachi) ; pour les
autres, il est déduit de tes mots et du dictionnaire, donc plus général.

## Randori

L'entraînement au hasard et sans fin (au judo, le randori est le combat libre).
Le bouton est dans Hiragana, Katakana, Premiers kanji et Ma collection ; il ne
demande que ce que tu as déjà appris. Toutes les cartes passent une fois dans le
désordre, puis on mélange à nouveau ; une carte ratée revient 3 cartes plus tard
(`lib/randori.dart`). Rien n'est enregistré, ni calendrier FSRS ni série de jours,
sauf les kana pris l'un pour l'autre (`lib/confusions.dart`).

## Icône

Un seul trait, en léger dégradé de rose sur bleu ciel, d'après un croquis : la
boucle et la barre de よ (よんで, « lis ! ») fondues dans la forme arrondie de
l'anneau de révision. Le même tracé sert dans l'appli (`lib/ui/logo.dart`). À l'ouverture,
le logo se dessine tout seul en 1,2 s (`lib/ui/intro.dart`) pendant que l'accueil se
prépare dessous ; un toucher le passe, et il n'apparaît pas si les animations du
téléphone sont coupées. Générée par
`icon/make_icon.py` (Pillow) : `python icon/make_icon.py`
depuis `app/` refait toutes les tailles. Android l'affiche comme icône adaptative
(`android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`) : un fond, un
dessin réduit pour rester dans la zone visible quelle que soit la forme
(rond, carré arrondi…), et une version monochrome pour les icônes à thème
d'Android 13+.

## Polices

Fournies dans `assets/fonts/`, sous licence SIL Open Font License 1.1 (texte
de la licence à côté de chaque police) :

- **M PLUS Rounded 1c** : le texte, les kana et les kanji ;
- **Dela Gothic One** : les titres en lettres latines seulement (ses kanji
  sont trop gras : 一 ressemble à un tiret).

## Comment marche l'entraîneur de kana

1. **Au lancement**, l'appli relit le paquet sauvegardé et ajoute la rangée
   suivante (5 kana), sauf si une rangée a déjà été ajoutée aujourd'hui ou si
   plus de 50 cartes attendent.
2. **Chaque kana est une carte FSRS** : FSRS retient pour elle une stabilité
   (combien de jours le souvenir tient), une difficulté et une date
   d'échéance.
3. **Une réponse juste** compte comme `Good`, une fausse comme `Again`. FSRS
   calcule la nouvelle échéance. Un kana tout juste appris revient d'abord une
   fois à 18 h, ou le lendemain à 8 h s'il est plus de 15 h (`secondLook`, dans
   `lib/schedule.dart`) ; ensuite ce sont des jours, de plus en plus espacés, réglés pour 90 % de chances de
   s'en souvenir.
4. **« Faute de frappe »** annule le `Again` et le remplace par un `Good`.
5. **Chaque réponse est sauvegardée** (paquet et journal des révisions) : le
   journal servira à comparer FSRS avec SM-2 sur tes propres données.

## Mesure

63 tests (`flutter test`) : kana, réponses, planification, sauvegarde, dialogue
avec le serveur, bibliothèque, série de jours, affichage des 4 onglets, mode
sombre, panneau d'une bulle, boîtes de saisie, et mise en page avec le texte
agrandi (x1,3 et x1,6) sur deux tailles d'écran.
