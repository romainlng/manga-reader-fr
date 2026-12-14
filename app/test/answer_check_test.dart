// Tests de TODO 1. Ils échouent tant que isCorrect n'est pas écrit.
// Lancer : flutter test test/answer_check_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/answer_check.dart';
import 'package:kana_app/kana_data.dart';

Kana k(String char) => allKana.firstWhere((k) => k.char == char);

void main() {
  test('forme Hepburn acceptée', () {
    expect(isCorrect(k('し'), 'shi'), isTrue);
    expect(isCorrect(k('か'), 'ka'), isTrue);
  });

  test('variante acceptée', () {
    expect(isCorrect(k('し'), 'si'), isTrue);
    expect(isCorrect(k('ツ'), 'tu'), isTrue);
  });

  test('espaces et majuscules ignorés', () {
    expect(isCorrect(k('し'), ' SHI '), isTrue);
  });

  test('mauvaise réponse refusée', () {
    expect(isCorrect(k('し'), 'sa'), isFalse);
    expect(isCorrect(k('し'), 'shii'), isFalse);
  });

  test('réponse vide refusée', () {
    expect(isCorrect(k('し'), ''), isFalse);
    expect(isCorrect(k('し'), '   '), isFalse);
  });

  test('ん : n et nn acceptés', () {
    expect(isCorrect(k('ん'), 'n'), isTrue);
    expect(isCorrect(k('ん'), 'nn'), isTrue);
  });
}
