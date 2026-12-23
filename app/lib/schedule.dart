// Quand revoir une carte : les règles communes aux kana (deck.dart) et aux
// mots (vocab_deck.dart), autour du planificateur FSRS-6.
//
// Dart pur, testé par test/schedule_test.dart. Dates en UTC (exigence de fsrs).

import 'dart:math' as math;

import 'package:fsrs/fsrs.dart';

/// Rétention visée : 90 %. Une carte nouvelle passe deux étapes avant que FSRS
/// calcule ses intervalles ; la durée de la seconde est remplacée par
/// [secondLook]. Une carte oubliée revient au bout de 10 minutes.
final _scheduler = Scheduler(
  desiredRetention: 0.9,
  learningSteps: const [Duration(minutes: 1), Duration(minutes: 10)],
  relearningSteps: const [Duration(minutes: 10)],
);

/// Enregistre une réponse : la carte replanifiée et la ligne du journal.
/// [card] n'est pas modifiée.
({Card card, ReviewLog log}) answerCard(Card card, bool correct, DateTime now) {
  final result = _scheduler.reviewCard(card, correct ? Rating.good : Rating.again, reviewDateTime: now);
  // Encore en apprentissage après une bonne réponse : c'est la première fois
  // qu'on la sait. Elle revient une fois le soir même ou le lendemain matin.
  if (correct && result.card.state == State.learning) result.card.due = secondLook(now);
  return (card: result.card, log: result.reviewLog);
}

/// Le deuxième passage d'un caractère appris à l'instant [now] : à 18 h s'il
/// reste au moins 3 heures d'ici là, sinon le lendemain à 8 h. Toujours moins
/// de 24 heures après.
DateTime secondLook(DateTime now) {
  final l = now.toLocal();
  final evening = l.hour < 15;
  return DateTime(l.year, l.month, evening ? l.day : l.day + 1, evening ? 18 : 8).toUtc();
}

/// Ce qui revient dans les 24 heures, à annoncer en fin de série ; null s'il
/// n'y a rien.
String? comingBack(Iterable<Card> cards, DateTime now) {
  final soon = [
    for (final c in cards)
      if (c.due.isAfter(now) && c.due.difference(now) <= const Duration(hours: 24)) c.due.toLocal(),
  ];
  if (soon.isEmpty) return null;
  final today = soon.where((d) => d.day == now.toLocal().day).length;
  final when = today == soon.length
      ? 'plus tard aujourd’hui'
      : today == 0
      ? 'demain'
      : 'd’ici demain';
  return soon.length == 1 ? '1 carte revient $when.' : '${soon.length} cartes reviennent $when.';
}

/// Mélange les cartes [ids] en évitant les enchaînements déjà vus : si « to »
/// suivait « ta » dans [history] (les cartes révisées, dans l'ordre), il ne le
/// suit plus, sauf s'il reste trop peu de cartes. On tire 30 ordres au hasard
/// et on garde celui qui répète le moins d'enchaînements.
List<int> mixed(List<int> ids, List<int> history, [math.Random? random]) {
  final rng = random ?? math.Random();
  final recent = history.skip(math.max(0, history.length - 300)).toList();
  final seen = {for (var i = 1; i < recent.length; i++) (recent[i - 1], recent[i])};
  var best = ids, fewest = ids.length;
  for (var n = 0; n < 30 && fewest > 0; n++) {
    final order = [...ids]..shuffle(rng);
    var repeats = 0;
    for (var i = 1; i < order.length; i++) {
      if (seen.contains((order[i - 1], order[i]))) repeats++;
    }
    if (repeats < fewest) (best, fewest) = (order, repeats);
  }
  return best;
}
