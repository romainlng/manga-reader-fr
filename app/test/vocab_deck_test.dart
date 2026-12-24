// Tests du paquet de vocabulaire (vocab_deck.dart).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/vocab_deck.dart';

final t0 = DateTime.utc(2027, 1, 4, 9);

VocabWord? addTaberu(VocabDeck d, [DateTime? now]) => d.add(
      word: '食べる',
      reading: 'たべる',
      meanings: ['manger'],
      lang: 'fr',
      sentence: '食べられなかった',
      now: now ?? t0,
    );

void main() {
  test('un mot ajouté est dû tout de suite, une seule fois', () {
    final d = VocabDeck();
    expect(addTaberu(d)!.id, 1);
    expect(addTaberu(d), isNull); // déjà présent
    expect(d.dueNow(t0).single.word, '食べる');
  });

  test('« Je savais » repousse la carte, « Oublié » la garde proche', () {
    final d = VocabDeck();
    final w = addTaberu(d)!;
    d.review(w, true, t0);
    expect(d.dueNow(t0), isEmpty);
    expect(d.cards[w.id]!.due.isAfter(t0), isTrue);

    final d2 = VocabDeck();
    final w2 = addTaberu(d2)!;
    d2.review(w2, false, t0);
    expect(d2.dueNow(t0.add(const Duration(minutes: 2))), hasLength(1));
  });

  test('les ids restent uniques après une suppression', () {
    final d = VocabDeck();
    addTaberu(d);
    final b = d.add(word: '猫', reading: 'ねこ', meanings: ['chat'], lang: 'fr', sentence: '', now: t0)!;
    d.remove(1);
    final c = d.add(word: '犬', reading: 'いぬ', meanings: ['chien'], lang: 'fr', sentence: '', now: t0)!;
    expect(c.id, greaterThan(b.id));
  });

  test('un nouveau mot n\'hérite pas des révisions d\'un mot retiré', () {
    final now = DateTime.utc(2026, 12, 24, 12);
    final deck = VocabDeck();
    VocabWord add(String w) =>
        deck.add(word: w, reading: w, meanings: const [], lang: 'fr', sentence: 's', now: now)!;
    final old = add('猫');
    deck.review(old, true, now);
    deck.remove(old.id);
    expect(deck.reviewsOf(add('犬')), 0); // donc « nouveau », avec le modèle à suivre
  });

  test('toJson puis fromJson redonne le même paquet', () {
    final d = VocabDeck();
    final w = addTaberu(d)!;
    d.review(w, true, t0);
    final copy = VocabDeck.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
    expect(copy.words[1]!.meanings, ['manger']);
    expect(copy.cards[1]!.due, d.cards[1]!.due);
    expect(copy.logs, hasLength(1));
  });
}
