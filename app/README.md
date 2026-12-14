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

| Fichier | Rôle |
|---|---|
| `lib/main.dart` | point d'entrée : charge le paquet, ajoute la rangée du jour, ouvre l'écran |
| `lib/kana_data.dart` | les 142 kana (30 rangées) et les romaji acceptés |
| `lib/answer_check.dart` | vérifie la réponse tapée (espaces, majuscules, variantes comme « si » pour し) |
| `lib/deck.dart` | le paquet : cartes FSRS, cartes dues, nouvelle rangée, faute de frappe, JSON |
| `lib/storage.dart` | sauvegarde du paquet sur le téléphone (`shared_preferences`) |
| `lib/review_screen.dart` | l'écran de révision |

## Comment ça marche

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

19 tests (`flutter test`) : données des kana, vérification des réponses,
planification, faute de frappe, sauvegarde.
