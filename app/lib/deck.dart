// Brique de Romain : le paquet de cartes kana et sa planification FSRS.
//
// Ce fichier n'importe pas Flutter : c'est du Dart pur, testable avec
// `flutter test test/deck_test.dart`.
//
// Attention aux heures : le paquet fsrs exige des DateTime en UTC. Toutes les
// fonctions ci-dessous reçoivent `now` déjà en UTC (DateTime.now().toUtc()).

import 'package:fsrs/fsrs.dart';

import 'kana_data.dart';

/// Au-delà de ce nombre de cartes dues, on n'ajoute pas de nouvelle rangée.
const int maxDueForNewRow = 50;

class Deck {
  /// Le planificateur FSRS-6 : rétention visée 90 %, étapes 1 min puis 10 min
  /// pour une carte nouvelle, 10 min pour une carte oubliée.
  final Scheduler scheduler = Scheduler(
    desiredRetention: 0.9,
    learningSteps: const [Duration(minutes: 1), Duration(minutes: 10)],
    relearningSteps: const [Duration(minutes: 10)],
  );

  /// Les cartes FSRS des kana déjà introduits. Clé = `Kana.id`.
  /// Un kana absent de cette table n'a pas encore été introduit.
  final Map<int, Card> cards;

  /// Nombre de rangées déjà introduites (0 à 30). La prochaine rangée à
  /// introduire est donc `kanaRows[rowsIntroduced]`.
  int rowsIntroduced;

  /// Date (locale) du jour où la dernière rangée a été introduite.
  DateTime? lastNewRowDay;

  /// Journal de toutes les révisions. Il servira plus tard à ajuster les
  /// paramètres FSRS à ta mémoire, et à comparer avec ton SM-2.
  final List<ReviewLog> logs;

  /// Pour le bouton « faute de frappe » : la dernière carte révisée, telle
  /// qu'elle était juste AVANT la révision. null s'il n'y a rien à annuler.
  Card? cardBeforeLastReview;

  Deck({
    Map<int, Card>? cards,
    this.rowsIntroduced = 0,
    this.lastNewRowDay,
    List<ReviewLog>? logs,
  })  : cards = cards ?? {},
        logs = logs ?? [];

  /// Les kana à réviser maintenant, mélangés.
  List<Kana> dueNow(DateTime now) {
    // TODO 3 : renvoie la liste des kana dont la carte est due.
    //  - Parcours `cards` : `for (final entry in cards.entries)` donne
    //    entry.key (l'id du kana) et entry.value (la Card).
    //  - Une carte est due si `card.due` n'est pas après `now`.
    //    Méthode de DateTime utile : isAfter(other) -> bool.
    //  - Retrouve le Kana à partir de son id : `allKana[id]`.
    //  - Mélange la liste avant de la renvoyer : `liste.shuffle()` (modifie
    //    la liste sur place, ne renvoie rien).
    return kanaRows.first; // bouchon à remplacer : affiche あいうえお
  }

  /// Introduit la rangée suivante si c'est permis. Renvoie true si une rangée
  /// a été ajoutée.
  bool maybeIntroduceNewRow(DateTime now) {
    // TODO 5 : trois conditions pour refuser (return false) :
    //  - toutes les rangées sont déjà là : rowsIntroduced == kanaRows.length ;
    //  - une rangée a déjà été ajoutée aujourd'hui : compare `lastNewRowDay`
    //    avec le jour d'aujourd'hui. Pour obtenir « aujourd'hui » sans l'heure,
    //    en heure locale : `final local = now.toLocal();` puis
    //    `DateTime(local.year, local.month, local.day)`. Deux DateTime se
    //    comparent avec ==.
    //  - plus de `maxDueForNewRow` cartes sont dues (réutilise dueNow).
    // Sinon :
    //  - pour chaque kana de `kanaRows[rowsIntroduced]`, crée sa carte :
    //    `Card(cardId: kana.id, due: now)` (due: now la rend due tout de
    //    suite) et range-la dans `cards[kana.id]` ;
    //  - augmente rowsIntroduced, mets à jour lastNewRowDay, return true.
    return false; // bouchon à remplacer
  }

  /// Enregistre une réponse : bonne -> Rating.good, fausse -> Rating.again.
  void review(Kana kana, bool correct, DateTime now) {
    // TODO 4 :
    //  - Récupère la carte : `cards[kana.id]!` (le ! dit à Dart « je sais
    //    qu'elle existe »).
    //  - Garde-la dans `cardBeforeLastReview` (pour TODO 6).
    //  - Appelle le planificateur :
    //      final result = scheduler.reviewCard(card, rating, reviewDateTime: now);
    //    `result.card` est la carte mise à jour (nouvelle date `due`), et
    //    `result.reviewLog` la ligne de journal. reviewCard ne modifie pas la
    //    carte que tu lui passes : il en renvoie une nouvelle.
    //  - Range result.card dans `cards` et ajoute result.reviewLog à `logs`.
  }

  /// Bouton « faute de frappe » : la dernière réponse comptait comme fausse,
  /// on la remplace par une bonne. Renvoie false s'il n'y a rien à corriger.
  bool fixTypo(DateTime now) {
    // TODO 6 :
    //  - Si cardBeforeLastReview est null, return false.
    //  - Annule la dernière révision : remets cardBeforeLastReview dans
    //    `cards` (son cardId est l'id du kana) et retire la dernière ligne
    //    du journal (`logs.removeLast()`).
    //  - Refais la révision avec Rating.good (tu peux appeler review avec
    //    `allKana[...]` et correct: true).
    //  - Mets cardBeforeLastReview à null (on ne corrige qu'une fois), return true.
    return false; // bouchon à remplacer
  }

  /// Transforme le paquet en Map, prête pour jsonEncode (voir storage.dart).
  Map<String, dynamic> toJson() {
    // TODO 7 : renvoie une Map avec 4 entrées :
    //  - 'cards' : une LISTE de `card.toMap()` (jsonEncode refuse les Map à
    //    clés int ; la liste suffit car chaque toMap contient déjà cardId) ;
    //    écriture courte : `[for (final c in cards.values) c.toMap()]` ;
    //  - 'rowsIntroduced' : l'entier ;
    //  - 'lastNewRowDay' : `lastNewRowDay?.toIso8601String()` (texte ou null) ;
    //  - 'logs' : la liste des `log.toMap()`.
    return {}; // bouchon à remplacer
  }

  /// L'inverse de toJson.
  static Deck fromJson(Map<String, dynamic> json) {
    // TODO 7 (suite) : reconstruis le Deck.
    //  - Card.fromMap(map) et ReviewLog.fromMap(map) refont les objets.
    //  - Après jsonDecode, une liste est une List<dynamic> : écris
    //    `for (final m in json['cards'] as List) Card.fromMap(m as Map<String, dynamic>)`.
    //  - DateTime.parse(texte) relit une date ; pense au cas null.
    return Deck(); // bouchon à remplacer : repart d'un paquet vide
  }
}
