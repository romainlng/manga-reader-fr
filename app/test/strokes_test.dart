// Les traits de KanjiVG et la vérification d'un tracé.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/course/kanji_lessons.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/strokes.dart';

void main() {
  final book = StrokeBook(ByteData.sublistView(File('assets/strokes/kanjivg.bin').readAsBytesSync()));
  final course = [
    for (final l in kanjiLessons)
      for (final k in l.kanji) k.kanji,
    for (final k in allKana) k.char,
  ];

  test('nombre de traits', () {
    for (final (char, n) in [('一', 1), ('木', 4), ('本', 5), ('猫', 11), ('あ', 3), ('々', 3)]) {
      expect(book.of(char)!.length, n, reason: char);
    }
    expect(book.of('🙂'), isNull);
    expect(StrokeBook.empty().of('木'), isNull);
  });

  test('木 : le premier trait va de gauche à droite, le deuxième de haut en bas', () {
    final [bar, trunk, ...] = book.of('木')!;
    expect(bar.points.last.$1 - bar.start.$1, greaterThan(50));
    expect(trunk.points.last.$2 - trunk.start.$2, greaterThan(50));
  });

  test('tous les kanji des cours et tous les kana ont leurs traits', () {
    expect(course.where((c) => !book.has(c)), isEmpty);
  });

  test('chaque trait parfait est accepté, et refusé à l’envers', () {
    for (final char in course) {
      final strokes = book.of(char)!;
      for (var i = 0; i < strokes.length; i++) {
        final p = strokes[i].points;
        expect(judgeStroke(p, strokes, i), StrokeVerdict.good, reason: '$char, trait ${i + 1}');
        expect(judgeStroke(p.reversed.toList(), strokes, i), StrokeVerdict.reversed, reason: '$char, trait ${i + 1}');
      }
    }
  });

  test('une main qui tremble : plus de 9 traits sur 10 passent, aucun à l’envers', () {
    final r = math.Random(1);
    double noise(double s) => s * math.sqrt(-2 * math.log(1 - r.nextDouble())) * math.cos(2 * math.pi * r.nextDouble());
    // Décalage du trait entier (5 sur 109), arrivée qui dévie (3), tremblement.
    List<Pt> shaky(Iterable<Pt> p) {
      final (dx, dy, ex, ey) = (noise(5), noise(5), noise(3), noise(3));
      return [
        for (final (i, q) in p.indexed) (q.$1 + dx + ex * i / 23 + noise(0.6), q.$2 + dy + ey * i / 23 + noise(0.6)),
      ];
    }

    var total = 0, good = 0, backwards = 0;
    for (var round = 0; round < 10; round++) {
      for (final char in course) {
        final strokes = book.of(char)!;
        for (var i = 0; i < strokes.length; i++) {
          total++;
          if (judgeStroke(shaky(strokes[i].points), strokes, i) == StrokeVerdict.good) good++;
          if (judgeStroke(shaky(strokes[i].points.reversed), strokes, i) == StrokeVerdict.good) backwards++;
        }
      }
    }
    // ignore: avoid_print
    print('$total traits : ${(100 * good / total).toStringAsFixed(1)} % acceptés, '
        '${(100 * backwards / total).toStringAsFixed(2)} % acceptés à l’envers');
    expect(good / total, greaterThan(0.9));
    expect(backwards / total, lessThan(0.01));
  });

  test('un trait en avance, un simple toucher, un gribouillis', () {
    final strokes = book.of('木')!;
    expect(judgeStroke(strokes[1].points, strokes, 0), StrokeVerdict.tooEarly);
    expect(judgeStroke([(20, 40)], strokes, 0), StrokeVerdict.wrong);
    expect(judgeStroke([(20, 40), (21, 40)], strokes, 0), StrokeVerdict.wrong);
    expect(judgeStroke([(5, 5), (100, 100), (5, 100)], strokes, 0), StrokeVerdict.wrong);
  });

  test('la première fois guidée, puis lecture et écriture alternent', () {
    expect([for (var i = 0; i < 5; i++) modeAfter(i)], [
      CardMode.guided,
      CardMode.read,
      CardMode.write,
      CardMode.read,
      CardMode.write,
    ]);
  });

  test('caractères à tracer : les kanji, sinon les kana', () {
    expect(charsToWrite('食べる', book), ['食']);
    expect(charsToWrite('日本', book), ['日', '本']);
    expect(charsToWrite('ねこ', book), ['ね', 'こ']);
    expect(charsToWrite('レストランで', book), isEmpty); // trop long pour des kana
    expect(charsToWrite('猫', StrokeBook.empty()), isEmpty);
  });
}
