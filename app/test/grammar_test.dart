// Cours de grammaire : cohérence du contenu (palier 1), mots pris dans la
// liste JLPT N5/N4, histoire du palier lisible à 98 %, et une unité de bout
// en bout à l'écran.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/course/grammar.dart';
import 'package:kana_app/course/grammar_units.dart';
import 'package:kana_app/course/romaji.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/grammar_unit_screen.dart';
import 'package:kana_app/speech.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Voix muette pour les tests : retient ce qu'on lui a demandé de lire.
class FakeSpeech implements Speech {
  final said = <String>[];
  @override
  Future<bool> available() async => true;
  @override
  Future<void> say(String jp) async => said.add(jp);
}

/// Mots du palier 1 absents des listes JLPT telles quelles, et pourquoi.
const notInJlptList = {
  'にほんじん': 'pays + じん (personne de…)',
  'フランスじん': 'pays + じん',
  'アメリカじん': 'pays + じん',
  'かいしゃいん': 'かいしゃ (entreprise, N5) + いん (membre)',
  'はじめまして': 'formule de politesse',
  'よろしく おねがいします': 'formule de politesse',
  'すみません': 'formule de politesse',
  'よん': 'autre lecture de 四 (し dans la liste)',
  'なんさい': 'なん + さい',
  'あります': 'forme polie de ある',
  'います': 'forme polie de いる',
  'すし': 'hors liste JLPT, mais très courant',
};

/// Petits mots de grammaire et noms des personnages, connus sans être des
/// « mots de l'unité ».
const grammarWords = {'は', 'が', 'も', 'の', 'に', 'か', 'です', 'この', 'レオ', 'ユキ'};

/// Formes enseignées dans les remarques, et morceaux de formules apprises
/// d'un bloc (よろしく お ねがい します).
const taughtForms = {'ありません', 'いません', 'お', 'ねがい', 'します'};

void main() {
  test('palier 1 : 8 unités numérotées 1 à 8, 8 mots au plus chacune', () {
    final p1 = paliers.first;
    expect(p1.units.map((u) => u.number), [1, 2, 3, 4, 5, 6, 7, 8]);
    for (final u in p1.units) {
      expect(u.words.length, lessThanOrEqualTo(8), reason: 'unité ${u.number}');
      expect(u.scene.length, inInclusiveRange(3, 5), reason: 'unité ${u.number}');
      expect(u.exercises.length, inInclusiveRange(8, 12), reason: 'unité ${u.number}');
      // Les quatre façons de s'exercer sont toutes présentes.
      expect(u.exercises.whereType<OrderExercise>(), isNotEmpty);
      expect(u.exercises.whereType<WriteExercise>(), isNotEmpty);
      expect(u.exercises.whereType<ChoiceExercise>().where((e) => e.mode == ChoiceMode.listen), isNotEmpty);
    }
    expect(paliers.length, 6);
    expect(paliers.where((p) => p.available).length, 1);
  });

  test('exercices bien formés', () {
    final kanaOnly = RegExp(r'^[\u3040-\u30ff ー〜、。]+$');
    for (final u in allUnits) {
      for (final e in u.exercises) {
        switch (e) {
          case ChoiceExercise():
            expect(e.choices.toSet().length, e.choices.length, reason: 'choix en double, unité ${u.number}');
            expect(e.choices.length, inInclusiveRange(2, 4));
            if (e.mode != ChoiceMode.choose) expect(e.jp, isNotEmpty);
          case OrderExercise():
            expect(e.tiles.length, greaterThanOrEqualTo(3));
            for (final x in e.extra) {
              expect(e.tiles, isNot(contains(x)), reason: 'tuile piège identique à une vraie, unité ${u.number}');
            }
          case WriteExercise():
            for (final a in e.answers) {
              expect(kanaOnly.hasMatch(a), isTrue, reason: '« $a » doit être en kana (unité ${u.number})');
            }
        }
        expect(e.explanation, isNotEmpty);
      }
    }
  });

  test('chaque réponse à écrire peut se taper en romaji', () {
    // Une réponse en kana relue en romaji puis reconvertie doit être acceptée.
    expect(answerMatch('watashiha furansujindesu', ['わたしは フランスじんです']), AnswerMatch.exact);
    expect(answerMatch('kireijanaidesu', ['きれいじゃないです']), AnswerMatch.exact);
    expect(answerMatch('toshokanha dokodesuka', ['としょかんは どこですか']), AnswerMatch.exact);
    expect(answerMatch('nijuunisaidesu', ['にじゅうにさいです']), AnswerMatch.exact);
  });

  test('les mots viennent des listes JLPT N5/N4 (course/vocab_n5n4.tsv)', () {
    final lines = File('../course/vocab_n5n4.tsv').readAsLinesSync().skip(1);
    final known = <String>{};
    for (final l in lines) {
      final cols = l.split('\t');
      for (final col in [cols[2], cols[3]]) {
        known.addAll(col.split(';').map((s) => s.trim()));
      }
    }
    expect(known.length, greaterThan(1300));
    for (final u in allUnits) {
      for (final w in u.words) {
        if (w.kana.startsWith('〜')) continue;
        expect(known.contains(w.kana) || notInJlptList.containsKey(w.kana), isTrue, reason: '« ${w.kana} » (unité ${u.number}) absent de la liste');
      }
    }
  });

  test('histoire du palier 1 : au moins 98 % de mots connus', () {
    final known = <String>{...grammarWords, ...taughtForms};
    for (final u in paliers.first.units) {
      for (final w in u.words) {
        known.addAll(w.kana.replaceAll('〜', '').split(' '));
      }
    }
    // Un mot est connu s'il s'écrit comme une suite de mots connus
    // (じゅう + ろく + さい) suivie ou non de です.
    bool isKnown(String r) {
      if (r.isEmpty) return true;
      for (var n = r.length; n > 0; n--) {
        if (known.contains(r.substring(0, n)) && isKnown(r.substring(n))) return true;
      }
      return false;
    }

    final story = jsonDecode(File('assets/catalog/stories/palier1.json').readAsStringSync()) as Map<String, dynamic>;
    var total = 0, ok = 0;
    final unknown = <String>[];
    for (final p in story['paragraphs'] as List) {
      for (final s in p as List) {
        for (final t in s as List) {
          final r = ((t as List).length > 1 ? t[1] : t[0]) as String;
          if (RegExp(r'^[「」。、！？…]+$').hasMatch(r)) continue;
          total++;
          if (isKnown(r)) {
            ok++;
          } else {
            unknown.add(r);
          }
        }
      }
    }
    final coverage = ok / total;
    // ignore: avoid_print
    print('Histoire du palier 1 : $ok / $total mots connus (${(coverage * 100).toStringAsFixed(1)} %), inconnus : $unknown');
    expect(coverage, greaterThanOrEqualTo(0.98));
  });

  test('avancée : une unité s’ouvre après la précédente', () {
    final g = GrammarProgress();
    expect(g.isUnlocked(1), isTrue);
    expect(g.isUnlocked(2), isFalse);
    g.done.add(1);
    expect(g.isUnlocked(2), isTrue);
    expect(g.isPalierDone(paliers.first), isFalse);
    g.done.addAll([2, 3, 4, 5, 6, 7, 8]);
    expect(g.isPalierDone(paliers.first), isTrue);
    expect(g.isPalierDone(paliers[1]), isFalse); // pas encore écrit
    expect(GrammarProgress.fromJson(jsonDecode(jsonEncode(g.toJson())) as List).done, g.done);
  });

  group('écran', () {
    late FakeSpeech fake;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      fake = FakeSpeech();
      speech = fake;
    });

    testWidgets('unité 1 de bout en bout : mots, scène, règle, exercices, bilan', (t) async {
      await t.binding.setSurfaceSize(const Size(411, 891));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final data = AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());
      final unit = paliers.first.units.first;
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: GrammarUnitScreen(data: data, unit: unit, random: math.Random(3)),
      ));
      await t.pumpAndSettle();

      // 1. Les mots : toucher un mot le fait lire.
      await t.tap(find.text('がくせい'));
      expect(fake.said, contains('がくせい'));
      await t.tap(find.text('Voir la scène'));
      await t.pumpAndSettle();

      // 2. La scène : traduction cachée, montrée au toucher.
      expect(find.text('Enchanté. Je suis Léo.'), findsNothing);
      await t.tap(find.text('はじめまして。わたしは レオです。'));
      await t.pumpAndSettle();
      expect(find.text('Enchanté. Je suis Léo.'), findsOneWidget);
      await t.tap(find.text('Voir la règle'));
      await t.pumpAndSettle();

      // 3. La remarque.
      expect(find.textContaining('annonce le thème'), findsOneWidget);
      await t.tap(find.text('Aux exercices'));
      await t.pumpAndSettle();

      // 4. Les exercices. Le premier est raté exprès : il revient à la fin.
      final first = unit.exercises.first as ChoiceExercise;
      expect(fake.said.last, first.jp); // une question d'écoute se lit toute seule
      await t.tap(find.text(first.choices[1]));
      await t.pumpAndSettle();
      expect(find.text('Pas tout à fait'), findsOneWidget);
      await t.tap(find.text('Continuer (il reviendra)'));
      await t.pumpAndSettle();

      const typed = {
        'わたしは フランスじんです': 'watashiha furansujindesu',
        'はじめまして わたしは レオです': 'hajimemashite watashiha reodesu',
      };
      for (final e in [...unit.exercises.skip(1), first]) {
        switch (e) {
          case ChoiceExercise():
            await t.tap(find.text(e.answer));
          case OrderExercise():
            for (final tile in e.tiles) {
              await t.tap(find.widgetWithText(ActionChip, tile).last);
              await t.pumpAndSettle();
            }
            await t.tap(find.text('Vérifier'));
          case WriteExercise():
            await t.enterText(find.byType(TextField), typed[e.answers.first]!);
            await t.pumpAndSettle();
            await t.tap(find.text('Vérifier'));
        }
        await t.pumpAndSettle();
        expect(find.text('Juste !'), findsOneWidget, reason: e.explanation);
        await t.tap(find.text('Continuer'));
        await t.pumpAndSettle();
      }

      // 5. Le bilan.
      expect(find.text('Unité terminée !'), findsOneWidget);
      expect(find.textContaining('${unit.exercises.length - 1} / ${unit.exercises.length}'), findsOneWidget);
      expect(data.grammar.done, {1});
      expect(data.vocab.words.length, 7); // 8 mots, sauf 〜さん
    });
  });
}
