// Vérifie les données fournies (ces tests passent déjà).

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/kana_data.dart';

void main() {
  test('142 kana en 30 rangées', () {
    expect(kanaRows.length, 30);
    expect(allKana.length, 142);
  });

  test('chaque id correspond à sa place dans allKana', () {
    for (var i = 0; i < allKana.length; i++) {
      expect(allKana[i].id, i);
    }
  });

  test('aucun kana en double', () {
    expect(allKana.map((k) => k.char).toSet().length, 142);
  });

  test('les katakana sont bien calculés', () {
    expect(allKana[0].char, 'あ');
    expect(allKana[71].char, 'ア');
    expect(allKana.firstWhere((k) => k.char == 'シ').romaji, ['shi', 'si']);
    expect(allKana.last.char, 'ポ');
    expect(allKana[71].isKatakana, isTrue);
    expect(allKana[0].isKatakana, isFalse);
  });
}
