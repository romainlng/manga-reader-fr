// Le paquet de cartes kana et sa planification FSRS.
//
// Ce fichier n'importe pas Flutter : c'est du Dart pur, testé par
// test/deck_test.dart.
//
// Le paquet fsrs exige des DateTime en UTC : toutes les méthodes ci-dessous
// reçoivent `now` déjà en UTC (DateTime.now().toUtc()).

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
  /// introduire est `kanaRows[rowsIntroduced]`.
  int rowsIntroduced;

  /// Date locale (sans l'heure) du jour où la dernière rangée a été introduite.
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

  /// Les kana à réviser maintenant (date d'échéance passée), mélangés.
  List<Kana> dueNow(DateTime now) {
    final due = [
      for (final entry in cards.entries)
        if (!entry.value.due.isAfter(now)) allKana[entry.key],
    ];
    due.shuffle();
    return due;
  }

  /// Introduit la rangée suivante si c'est permis : au plus une par jour,
  /// et seulement si 50 cartes ou moins sont dues. Renvoie true si une rangée
  /// a été ajoutée.
  bool maybeIntroduceNewRow(DateTime now) {
    final today = _localDay(now);
    if (rowsIntroduced == kanaRows.length) return false; // tout est appris
    if (lastNewRowDay == today) return false; // déjà fait aujourd'hui
    if (dueNow(now).length > maxDueForNewRow) return false; // trop de retard
    return introduceNextRow(now);
  }

  /// Introduit la rangée suivante tout de suite, sans les limites de
  /// [maybeIntroduceNewRow] : c'est l'élève qui la demande, depuis la leçon
  /// de cette rangée (onglet Cours). Renvoie false si tout est déjà appris.
  bool introduceNextRow(DateTime now) {
    if (rowsIntroduced == kanaRows.length) return false;
    for (final kana in kanaRows[rowsIntroduced]) {
      // due: now -> la nouvelle carte est à réviser tout de suite.
      cards[kana.id] = Card(cardId: kana.id, due: now);
    }
    rowsIntroduced++;
    lastNewRowDay = _localDay(now);
    return true;
  }

  /// Enregistre une réponse : bonne -> Rating.good, fausse -> Rating.again.
  void review(Kana kana, bool correct, DateTime now) {
    final card = cards[kana.id]!;
    cardBeforeLastReview = card;

    final rating = correct ? Rating.good : Rating.again;
    // reviewCard ne modifie pas `card` : il renvoie une nouvelle carte, avec
    // sa nouvelle date d'échéance, et une ligne de journal.
    final result = scheduler.reviewCard(card, rating, reviewDateTime: now);

    cards[kana.id] = result.card;
    logs.add(result.reviewLog);
  }

  /// Combien de fois ce kana a été révisé.
  int reviewsOf(Kana kana) => logs.where((l) => l.cardId == kana.id).length;

  /// Bouton « faute de frappe » : la dernière réponse a compté comme fausse,
  /// on la remplace par une bonne. Renvoie false s'il n'y a rien à corriger.
  bool fixTypo(DateTime now) {
    final before = cardBeforeLastReview;
    if (before == null) return false;

    // 1. Annuler la dernière révision.
    cards[before.cardId] = before;
    logs.removeLast();
    // 2. La refaire comme une bonne réponse.
    review(allKana[before.cardId], true, now);
    // 3. On ne corrige qu'une fois.
    cardBeforeLastReview = null;
    return true;
  }

  /// Transforme le paquet en Map, prête pour jsonEncode (voir storage.dart).
  Map<String, dynamic> toJson() => {
        // Une liste plutôt qu'une Map : jsonEncode refuse les clés int, et
        // chaque carte contient déjà son cardId.
        'cards': [for (final card in cards.values) card.toMap()],
        'rowsIntroduced': rowsIntroduced,
        'lastNewRowDay': lastNewRowDay?.toIso8601String(),
        'logs': [for (final log in logs) log.toMap()],
      };

  /// L'inverse de toJson.
  static Deck fromJson(Map<String, dynamic> json) {
    final cardList = [
      for (final m in json['cards'] as List)
        Card.fromMap(m as Map<String, dynamic>),
    ];
    final day = json['lastNewRowDay'] as String?;
    return Deck(
      cards: {for (final card in cardList) card.cardId: card},
      rowsIntroduced: json['rowsIntroduced'] as int,
      lastNewRowDay: day == null ? null : DateTime.parse(day),
      logs: [
        for (final m in json['logs'] as List)
          ReviewLog.fromMap(m as Map<String, dynamic>),
      ],
    );
  }
}

/// Le jour local (sans l'heure) correspondant à l'instant [now].
DateTime _localDay(DateTime now) {
  final local = now.toLocal();
  return DateTime(local.year, local.month, local.day);
}
