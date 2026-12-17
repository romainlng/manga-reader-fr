# app/ : l'appli mobile (Flutter, Android)

L'appli a 4 onglets, dans une barre qui flotte en bas de l'écran :

- **Bibliothèque** : tes mangas en couvertures. Le « + » photographie une page
  ou importe des captures ; toucher un manga ouvre la lecture.
- **Lecture** : la page reste en japonais. Le serveur trouve les bulles ;
  toucher une bulle ouvre un panneau avec la phrase (furigana au choix), la
  traduction française (cachée : « Voir la traduction » la révèle) et trois
  onglets : Mots, Kanji (vert = déjà dans ta collection, rouge = nouveau)
  et Grammaire.
- **Révision** : la série de jours 🔥, les cartes du jour (mots puis kana) et
  ta collection.
- **Cours** : premiers pas, hiragana, katakana ; les leçons de premiers kanji
  arrivent ensuite.
- **Profil** : pseudo, chiffres, badges. La roue ⚙ ouvre les Réglages (thème
  clair / sombre / auto, furigana, traduction visible ou cachée, serveur).

Les pages restent sur le téléphone (dossier privé de l'appli), jamais sur
GitHub. Seule la page en cours de lecture est envoyée au serveur de ton PC.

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
| `lib/screens/reader_screen.dart` | lecture d'une page : bulles, cadre au doigt, pages suivantes |
| `lib/screens/bubble_panel.dart` | le panneau d'une bulle : phrase, Mots / Kanji / Grammaire |
| `lib/screens/revision_screen.dart` | onglet Révision (série, cartes du jour, collection) |
| `lib/screens/course_screen.dart` | onglet Cours (premiers pas, kana, kanji à venir) |
| `lib/screens/profile_screen.dart` | onglet Profil (chiffres, badges) |
| `lib/screens/app_settings_screen.dart` | Réglages : thème, furigana, serveur |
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

## Icône

Bulle jaune avec あ sur fond rose tramé, dans le style de l'appli. Source
vectorielle : `icon/icone.svg`. Android l'affiche comme icône adaptative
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
   calcule la nouvelle échéance : 1 puis 10 minutes pour une carte nouvelle,
   puis des jours, de plus en plus espacés, réglés pour 90 % de chances de
   s'en souvenir.
4. **« Faute de frappe »** annule le `Again` et le remplace par un `Good`.
5. **Chaque réponse est sauvegardée** (paquet et journal des révisions) : le
   journal servira à comparer FSRS avec SM-2 sur tes propres données.

## Mesure

63 tests (`flutter test`) : kana, réponses, planification, sauvegarde, dialogue
avec le serveur, bibliothèque, série de jours, affichage des 4 onglets, mode
sombre, panneau d'une bulle, boîtes de saisie, et mise en page avec le texte
agrandi (x1,3 et x1,6) sur deux tailles d'écran.
