// Les traits de KanjiVG et la vérification d'un tracé.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/confusions.dart';
import 'package:kana_app/course/kanji_lessons.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/strokes.dart';

import 'handwriting.dart';
import 'romain_strokes.dart';

void main() {
  final book = StrokeBook(ByteData.sublistView(File('assets/strokes/kanjivg.bin').readAsBytesSync()));
  final kana = [for (final k in allKana) k.char];
  final kanji = [
    for (final l in kanjiLessons)
      for (final k in l.kanji) k.kanji,
  ];
  final course = [...kanji, ...kana];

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

  // Des tracés simulés, sur les caractères [chars]. [shift] : décalage
  // du caractère entier (écart-type, sur 109) ; [small] à [big] : sa taille.
  // S'y ajoutent, trait par trait, un décalage de 5, une arrivée qui dévie de 3
  // et un tremblement. Rend les parts acceptées : bon trait, trait à l'envers,
  // et un autre trait du caractère (pas encore écrit) à la place du bon ; sans
  // compter les deux points de ゛, acceptés dans les deux ordres.
  bool dots(Stroke a, Stroke b) {
    bool short(Stroke s) => (s.points.last.$1 - s.start.$1).abs() + (s.points.last.$2 - s.start.$2).abs() < 26;
    return short(a) && short(b) && (a.start.$1 - b.start.$1).abs() < 16 && (a.start.$2 - b.start.$2).abs() < 16;
  }

  ({double good, double backwards, double other}) simulate(List<String> chars, {double shift = 0, double small = 1, double big = 1}) {
    final r = math.Random(1);
    double noise(double s) => s * math.sqrt(-2 * math.log(1 - r.nextDouble())) * math.cos(2 * math.pi * r.nextDouble());
    var total = 0, good = 0, backwards = 0, others = 0, other = 0;
    for (var round = 0; round < 10; round++) {
      for (final char in chars) {
        final strokes = book.of(char)!;
        final (sx, sy, k) = (noise(shift), noise(shift), small + (big - small) * r.nextDouble());
        List<Pt> shaky(Iterable<Pt> p) {
          final (dx, dy, ex, ey) = (sx + noise(5), sy + noise(5), noise(3), noise(3));
          double place(double v, double d, double e, int i) => strokeBox / 2 + (v - strokeBox / 2) * k + d + e * i / 23 + noise(0.6);
          return [for (final (i, q) in p.indexed) (place(q.$1, dx, ex, i), place(q.$2, dy, ey, i))];
        }

        for (var i = 0; i < strokes.length; i++) {
          bool passes(Iterable<Pt> p) => judgeStroke(shaky(p), strokes, i) == StrokeVerdict.good;
          total++;
          if (passes(strokes[i].points)) good++;
          if (passes(strokes[i].points.reversed)) backwards++;
          if (i + 1 < strokes.length) {
            final j = i + 1 + r.nextInt(strokes.length - i - 1);
            if (dots(strokes[i], strokes[j])) continue;
            others++;
            if (passes(strokes[j].points)) other++;
          }
        }
      }
    }
    final out = (good: good / total, backwards: backwards / total, other: other / others);
    // ignore: avoid_print
    print('${chars.first}…, décalage $shift, taille $small à $big, $total traits : '
        '${[out.good, out.backwards, out.other].map((x) => '${(100 * x).toStringAsFixed(1)} %').join(' / ')} '
        'acceptés (bon / à l’envers / un autre trait)');
    return out;
  }

  for (final (name, chars) in [('kana', kana), ('kanji', kanji)]) {
    test('$name : une main qui tremble', () {
      final s = simulate(chars);
      expect(s.good, greaterThan(0.95));
      expect(s.backwards, lessThan(0.01));
      expect(s.other, lessThan(0.1));
    });

    test('$name : le bon caractère, mais décalé et plus petit ou plus grand', () {
      final s = simulate(chars, shift: 10, small: 0.7, big: 1.15);
      expect(s.good, greaterThan(0.85));
      expect(s.backwards, lessThan(0.01));
    });
  }

  test('les vrais tracés de Romain sont acceptés, et refusés à l’envers', () {
    for (final (char, i, drawn) in romainStrokes) {
      final strokes = book.of(char)!, p = fitted(drawn, strokes[i].points);
      expect(judgeStroke(p, strokes, i), StrokeVerdict.good, reason: char);
      expect(judgeStroke(p.reversed.toList(), strokes, i), StrokeVerdict.reversed, reason: char);
      expect(writtenInstead(p, strokes, i, {for (final c in rivalsOf(char)) c: book.of(c)!}), isNull, reason: char);
    }
  });

  test('une écriture personnelle passe, un sosie non', () {
    final r = math.Random(3);
    for (final (name, chars) in [('kana', kana), ('kanji', kanji)]) {
      var total = 0, good = 0;
      for (var round = 0; round < 12; round++) {
        for (final char in chars) {
          final strokes = book.of(char)!, hand = Hand(r);
          final rivals = {for (final c in rivalsOf(char)) c: book.of(c)!};
          for (var i = 0; i < strokes.length; i++) {
            final p = hand.write(strokes[i].points);
            total++;
            if (judgeStroke(p, strokes, i) == StrokeVerdict.good && writtenInstead(p, strokes, i, rivals) == null) good++;
          }
        }
      }
      // ignore: avoid_print
      print('$name, écriture personnelle : ${(100 * good / total).toStringAsFixed(1)} % acceptés');
      expect(good / total, greaterThan(name == 'kana' ? 0.97 : 0.94));
    }
    // (demandé, écrit à la place, numéro du trait)
    for (final (asked, written, i) in [
      ('ぬ', 'め', 1), ('め', 'ぬ', 1), ('る', 'ろ', 0), ('ろ', 'る', 0), ('ね', 'わ', 1), ('わ', 'ね', 1),
      ('れ', 'わ', 1), ('わ', 'れ', 1), ('ね', 'れ', 1), ('れ', 'ね', 1), ('シ', 'ツ', 2), ('ツ', 'シ', 2),
      ('ソ', 'ン', 1), ('ン', 'ソ', 1),
    ]) {
      final strokes = book.of(asked)!;
      var passed = 0, named = 0;
      for (var k = 0; k < 200; k++) {
        final p = Hand(r).write(book.of(written)![i].points);
        final instead = writtenInstead(p, strokes, i, {for (final c in rivalsOf(asked)) c: book.of(c)!});
        if (instead == written) named++;
        if (instead == null && judgeStroke(p, strokes, i) == StrokeVerdict.good) passed++;
      }
      // ignore: avoid_print
      print('$written écrit pour $asked : accepté ${passed / 2} %, reconnu ${named / 2} %');
      expect(passed, lessThan(30), reason: '$written pour $asked');
    }
  });

  test('place très décalée : acceptée ; mais 土 n’est pas 士, 未 n’est pas 末', () {
    final tree = book.of('木')!;
    expect(judgeStroke([for (final (x, y) in tree[0].points) (x + 12, y + 22)], tree, 0), StrokeVerdict.good);
    // Le trait horizontal numéro [stroke], [k] fois sa longueur, au même endroit.
    StrokeVerdict bar(String char, int stroke, double k) {
      final p = book.of(char)![stroke].points;
      final middle = (p.first.$1 + p.last.$1) / 2;
      return judgeStroke([for (final (x, y) in p) (middle + (x - middle) * k, y)], book.of(char)!, stroke);
    }

    // Plus court que la barre du haut là où il doit la dépasser, et l'inverse.
    expect(bar('土', 2, 0.55), StrokeVerdict.tooShort);
    expect(bar('士', 2, 1.5), StrokeVerdict.tooLong);
    expect(bar('未', 1, 0.55), StrokeVerdict.tooShort);
    expect(bar('末', 1, 1.6), StrokeVerdict.tooLong);
    for (final (char, stroke) in [('土', 2), ('士', 2), ('未', 1), ('末', 1)]) {
      expect(bar(char, stroke, 0.85), StrokeVerdict.good, reason: char);
    }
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
