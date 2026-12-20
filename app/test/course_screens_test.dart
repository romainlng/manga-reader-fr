// Écrans des cours : une leçon de kanji de bout en bout (fiches puis quiz),
// une leçon de rangée de kana, et aucun débordement avec le texte agrandi.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/course/kanji_lessons.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/kana_course_screen.dart';
import 'package:kana_app/screens/kanji_lesson_screen.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show font;

AppData emptyData() => AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());

Widget app(Widget home) => MaterialApp(theme: buildTheme(Brightness.light), home: home);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('leçon de kanji : 8 fiches, quiz, leçon terminée et mots ajoutés', (t) async {
    await t.binding.setSurfaceSize(const Size(411, 891));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final data = emptyData();
    await t.pumpWidget(app(KanjiLessonScreen(data: data, lesson: 0, random: math.Random(7))));
    expect(find.text('一'), findsOneWidget);
    for (var i = 0; i < 7; i++) {
      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
    }
    expect(find.text('八'), findsOneWidget);
    await t.tap(find.text('Passer au quiz'));
    await t.pumpAndSettle();

    // Même graine : mêmes questions, dans le même ordre.
    final quiz = buildQuiz(0, math.Random(7));
    // Première question ratée exprès : elle revient à la fin.
    final wrong = quiz.first.choices.firstWhere((c) => c != quiz.first.answer);
    await t.tap(find.text(wrong));
    await t.pumpAndSettle();
    expect(find.text('Continuer (elle reviendra)'), findsOneWidget);
    await t.tap(find.text('Continuer (elle reviendra)'));
    await t.pumpAndSettle();
    for (final q in [...quiz.skip(1), quiz.first]) {
      await t.tap(find.text(q.answer).last);
      await t.pumpAndSettle();
      await t.tap(find.text('Bien joué ! Continuer'));
      await t.pumpAndSettle();
    }
    expect(find.text('Leçon terminée !'), findsOneWidget);
    expect(find.textContaining('15 / 16'), findsOneWidget);
    expect(data.course.done, {0});
    expect(data.vocab.words.length, 8);
    expect(data.knownKanjiSet, containsAll(['一', '八']));
  });

  testWidgets('rangée de kana : « Apprendre cette rangée » l’ajoute aux révisions', (t) async {
    await t.binding.setSurfaceSize(const Size(411, 891));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final data = emptyData();
    await t.pumpWidget(app(KanaCourseScreen(data: data, katakana: false)));
    await t.tap(find.text('あ い う え お'));
    await t.pumpAndSettle();
    expect(find.text('あめ'), findsOneWidget); // mot d'exemple de あ
    await t.tap(find.text('Apprendre cette rangée'));
    await t.pumpAndSettle();
    expect(data.deck.rowsIntroduced, 1);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('cours : aucun débordement, 360 x 740, texte x$scale', (t) async {
      await t.runAsync(() async {
        await font('Rounded', ['assets/fonts/MPLUSRounded1c-Bold.ttf', 'assets/fonts/MPLUSRounded1c-ExtraBold.ttf']);
        await font('Bricolage', ['assets/fonts/BricolageGrotesque-Bold.ttf', 'assets/fonts/BricolageGrotesque-ExtraBold.ttf']);
      });
      await t.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => t.binding.setSurfaceSize(null));
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final data = emptyData();
      await t.pumpWidget(app(KanaCourseScreen(data: data, katakana: true)));
      await t.tap(find.text('ア イ ウ エ オ'));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox()); // repartir d'une appli neuve
      await t.pumpWidget(app(KanjiLessonScreen(data: data, lesson: 4, random: math.Random(1))));
      for (var i = 0; i < 7; i++) {
        await t.tap(find.text('Suivant'));
        await t.pumpAndSettle();
      }
      await t.tap(find.text('Passer au quiz'));
      await t.pumpAndSettle();
    });
  }
}
