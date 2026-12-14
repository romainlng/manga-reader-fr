// Tests de TODO 3 à 7. Ils échouent tant que deck.dart n'est pas écrit.
// Lancer : flutter test test/deck_test.dart

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/kana_data.dart';

// Un instant fixe, en UTC, pour que les tests ne dépendent pas de l'heure.
final t0 = DateTime.utc(2027, 1, 4, 9);
final a = allKana[0]; // あ

void main() {
  group('nouvelles rangées (TODO 5, avec TODO 3)', () {
    test('le 1er jour, les 5 kana de あ い う え お sont dus', () {
      final deck = Deck();
      expect(deck.maybeIntroduceNewRow(t0), isTrue);
      expect(deck.rowsIntroduced, 1);
      expect(deck.dueNow(t0).map((k) => k.char).toSet(),
          {'あ', 'い', 'う', 'え', 'お'});
    });

    test('une seule nouvelle rangée par jour', () {
      final deck = Deck();
      expect(deck.maybeIntroduceNewRow(t0), isTrue);
      expect(deck.maybeIntroduceNewRow(t0.add(const Duration(hours: 2))), isFalse);
      expect(deck.maybeIntroduceNewRow(t0.add(const Duration(days: 1))), isTrue);
      expect(deck.rowsIntroduced, 2);
    });

    test('pas de nouvelle rangée si plus de 50 cartes sont dues', () {
      final deck = Deck();
      // 11 jours sans réviser : 46 + 5 = 51 cartes dues.
      for (var day = 0; day < 11; day++) {
        expect(deck.maybeIntroduceNewRow(t0.add(Duration(days: day))), isTrue);
      }
      expect(deck.dueNow(t0.add(const Duration(days: 11))).length, 51);
      expect(deck.maybeIntroduceNewRow(t0.add(const Duration(days: 11))), isFalse);
    });
  });

  group('révisions (TODO 4)', () {
    test('bonne réponse : la carte n\'est plus due tout de suite', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      deck.review(a, true, t0);
      expect(deck.dueNow(t0).length, 4);
      expect(deck.dueNow(t0).contains(a), isFalse);
    });

    test('mauvaise réponse : la carte revient au bout d\'une minute', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      deck.review(a, false, t0);
      expect(deck.dueNow(t0).contains(a), isFalse);
      expect(deck.dueNow(t0.add(const Duration(minutes: 2))).contains(a), isTrue);
    });

    test('chaque révision est journalisée', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      deck.review(a, false, t0);
      deck.review(allKana[1], true, t0);
      expect(deck.logs.length, 2);
      expect(deck.logs.first.rating, Rating.again);
      expect(deck.logs.last.rating, Rating.good);
    });
  });

  group('faute de frappe (TODO 6)', () {
    test('rien à corriger au départ', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      expect(deck.fixTypo(t0), isFalse);
    });

    test('Again devient Good', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      deck.review(a, false, t0);
      expect(deck.fixTypo(t0), isTrue);
      expect(deck.logs.length, 1);
      expect(deck.logs.single.rating, Rating.good);
      // Comme une bonne réponse : pas de retour au bout d'une minute.
      expect(deck.dueNow(t0.add(const Duration(minutes: 2))).contains(a), isFalse);
      // On ne corrige qu'une fois.
      expect(deck.fixTypo(t0), isFalse);
    });
  });

  group('sauvegarde (TODO 7)', () {
    test('toJson puis fromJson redonne le même paquet', () {
      final deck = Deck()..maybeIntroduceNewRow(t0);
      deck.review(a, false, t0);
      final text = jsonEncode(deck.toJson());
      final copy = Deck.fromJson(jsonDecode(text) as Map<String, dynamic>);
      expect(copy.rowsIntroduced, deck.rowsIntroduced);
      expect(copy.lastNewRowDay, deck.lastNewRowDay);
      expect(copy.cards, deck.cards);
      expect(copy.logs, deck.logs);
    });
  });
}
