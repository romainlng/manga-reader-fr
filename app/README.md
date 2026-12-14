# app/ : l'appli mobile (Flutter, Android)

Première brique : **l'entraîneur de kana**. L'appli montre un kana, tu tapes sa
lecture en romaji, la correction est automatique et FSRS-6 (paquet
[`fsrs`](https://pub.dev/packages/fsrs), licence MIT) planifie la révision
suivante. Une nouvelle rangée (5 kana) arrive chaque jour : 142 kana en 30 jours.

Plus tard, l'appli photographiera la page, l'enverra au serveur et affichera les
bulles, les lectures et les définitions.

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

| Fichier | Rôle | Qui |
|---|---|---|
| `lib/main.dart` | point d'entrée : charge le paquet, ajoute la rangée du jour | fourni |
| `lib/kana_data.dart` | les 142 kana et les romaji acceptés | fourni |
| `lib/storage.dart` | sauvegarde du paquet sur le téléphone (`shared_preferences`) | fourni |
| `lib/answer_check.dart` | vérifier la réponse tapée | Romain (TODO 1) |
| `lib/review_screen.dart` | l'écran de révision | fourni, sauf TODO 2 |
| `lib/deck.dart` | le paquet, FSRS, nouvelles rangées, faute de frappe, JSON | Romain (TODO 3 à 7) |

## Les TODO, dans l'ordre

L'appli se lance dès le départ : des « bouchons » (valeurs provisoires) tiennent
la place de chaque TODO.

1. `isCorrect` (`answer_check.dart`) : 6 tests dans `test/answer_check_test.dart`.
2. `_onSubmit` (`review_screen.dart`) : à essayer sur le téléphone.
3. `dueNow` (`deck.dart`)
4. `review`
5. `maybeIntroduceNewRow`
6. `fixTypo`
7. `toJson` et `fromJson`

Les TODO 3 à 7 sont vérifiés par 9 tests dans `test/deck_test.dart`.
