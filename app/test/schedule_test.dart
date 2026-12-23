// Quand une carte apprise revient, et dans quel ordre on demande les cartes.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/schedule.dart';

void main() {
  test('appris à n’importe quelle heure : revu le soir ou le lendemain matin, en moins de 24 h', () {
    for (var h = 0; h < 24; h++) {
      final now = DateTime(2027, 1, 4, h, 30);
      final again = secondLook(now.toUtc()).toLocal();
      expect(again, h < 15 ? DateTime(2027, 1, 4, 18) : DateTime(2027, 1, 5, 8));
      final wait = again.difference(now);
      expect(wait, greaterThan(const Duration(hours: 2)));
      expect(wait, lessThan(const Duration(hours: 24)));
    }
  });

  test('kana appris : un passage dans les 24 h, puis FSRS compte en jours', () {
    final now = DateTime(2027, 1, 4, 10).toUtc();
    final deck = Deck()..introduceNextRow(now);
    final a = allKana[0];
    deck.review(a, true, now);
    expect(deck.cards[0]!.due, secondLook(now));
    final evening = deck.cards[0]!.due;
    deck.review(a, true, evening);
    expect(deck.cards[0]!.state, State.review);
    expect(deck.cards[0]!.due.difference(evening), greaterThan(const Duration(days: 1)));
  });

  test('annonce de fin de série', () {
    final now = DateTime(2027, 1, 4, 10).toUtc();
    Card at(DateTime d) => Card(cardId: 1, due: d.toUtc());
    expect(comingBack([], now), isNull);
    expect(comingBack([at(DateTime(2027, 1, 8))], now), isNull);
    expect(comingBack([at(DateTime(2027, 1, 4, 18))], now), '1 carte revient plus tard aujourd’hui.');
    expect(comingBack([at(DateTime(2027, 1, 5, 8)), at(DateTime(2027, 1, 5, 8))], now), '2 cartes reviennent demain.');
  });

  test('ordre : mélangé, sans reprendre les enchaînements de la série précédente', () {
    final ids = [for (var i = 0; i < 10; i++) i];
    for (var seed = 0; seed < 50; seed++) {
      final order = mixed(ids, ids, math.Random(seed));
      expect([...order]..sort(), ids);
      for (var i = 1; i < order.length; i++) {
        expect(order[i], isNot(order[i - 1] + 1));
      }
    }
    // Trop peu de cartes pour éviter l'enchaînement : on les demande quand même.
    expect(mixed([1], [1, 1]), [1]);
    expect(mixed([], []), isEmpty);
  });
}
