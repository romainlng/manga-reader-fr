// Le Randori : tirage sans fin, ce qu'il demande, et son écran.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/course/grammar_units.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/randori.dart';
import 'package:kana_app/screens/collection_screen.dart';
import 'package:kana_app/screens/course_screen.dart';
import 'package:kana_app/screens/grammar_unit_screen.dart';
import 'package:kana_app/screens/kana_course_screen.dart';
import 'package:kana_app/screens/kanji_lesson_screen.dart';
import 'package:kana_app/screens/profile_screen.dart';
import 'package:kana_app/screens/randori_screen.dart';
import 'package:kana_app/screens/revision_screen.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/kanji_stamp.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'collection_test.dart' show addWord;
import 'layout_test.dart' show font;
import 'screens_test.dart' show emptyData;

/// Deux rangées de hiragana révisées, une leçon de kanji, deux mots lus.
AppData learned() {
  final now = DateTime.now().toUtc();
  final d = emptyData()..course.done.add(0);
  d.deck
    ..introduceNextRow(now)
    ..introduceNextRow(now);
  for (final k in d.deck.dueNow(now)) {
    d.deck.review(k, true, now);
  }
  for (final w in [addWord(d, '猫', 'ねこ', sentence: '猫だ！'), addWord(d, 'すごい', 'すごい', sentence: 'すごい！')]) {
    d.vocab.review(w, true, now);
  }
  return d;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('tirage', () {
    test('tout passe, jamais deux fois de suite, sans fin', () {
      for (var size = 2; size < 12; size++) {
        final pool = [for (var i = 0; i < size; i++) i];
        final r = Randori(pool, math.Random(size));
        final drawn = [for (var i = 0; i < 300; i++) r.next()];
        expect(drawn.take(size).toSet(), pool.toSet());
        for (var i = 1; i < drawn.length; i++) {
          expect(drawn[i], isNot(drawn[i - 1]));
        }
      }
      final one = Randori(['あ']);
      expect([one.next(), one.next()], ['あ', 'あ']);
    });

    test('une carte ratée revient vite', () {
      final r = Randori([for (var i = 0; i < 50; i++) i], math.Random(1));
      final missed = r.next();
      r.missed();
      expect([for (var i = 0; i < 4; i++) r.next()], contains(missed));
    });
  });

  test('ce qu’il demande : seulement ce qui est déjà su', () {
    expect(kanaDrills(emptyData(), katakana: false), isEmpty);
    final d = learned();
    addWord(d, '犬', 'いぬ', sentence: '犬だ！'); // ajouté, pas encore révisé
    d.deck.introduceNextRow(DateTime.now().toUtc()); // idem
    expect(kanaDrills(d, katakana: false).length, 10);
    expect(kanaDrills(d, katakana: true), isEmpty);
    expect(lessonDrills(d).length, 8);
    expect(kanjiDrills(d).cast<WordDrill>().map((x) => x.word.word), ['一', '二', '三', '四', '五', '六', '七', '八', '猫']);
    expect(wordDrills(d).cast<WordDrill>().map((x) => x.word.word), ['猫', 'すごい']);
  });

  Future<void> open(WidgetTester t, Widget screen, {Size size = const Size(384, 800)}) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        home: RepaintBoundary(child: screen),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('depuis Hiragana : 30 cartes de suite, sans toucher aux révisions', (t) async {
    final d = learned();
    final logs = d.deck.logs.length, due = {for (final c in d.deck.cards.values) c.cardId: c.due};
    await open(t, KanaCourseScreen(data: d, katakana: false));
    await t.tap(find.text('Randori'));
    await t.pumpAndSettle();
    for (var i = 0; i < 30; i++) {
      if (find.byType(TextField).evaluate().isNotEmpty) {
        await t.enterText(find.byType(TextField), 'zzz');
        await t.tap(find.text('Valider'));
        await t.pumpAndSettle();
        await t.tap(find.text('Faute de frappe')); // compte comme juste
        await t.pumpAndSettle();
        await t.tap(find.text('Suivant'));
      } else {
        await t.tap(find.text('Je ne sais plus'));
        await t.pumpAndSettle();
        await t.tap(find.text('Je savais'));
      }
      await t.pumpAndSettle();
    }
    expect(find.text('30 / 30 · 30 d’affilée'), findsOneWidget);
    expect(d.deck.logs.length, logs);
    expect({for (final c in d.deck.cards.values) c.cardId: c.due}, due);
    await t.tap(find.byTooltip('Arrêter'));
    await t.pumpAndSettle();
    expect(find.text('Hiragana'), findsOneWidget);
  });

  testWidgets('rangée apprise : on s’entraîne même si rien n’est à réviser', (t) async {
    final d = learned();
    expect(d.deck.dueNow(DateTime.now().toUtc()), isEmpty);
    await open(t, KanaRowScreen(data: d, row: 0));
    await t.tap(find.text('S’entraîner sur cette rangée'));
    await t.pumpAndSettle();
    expect(find.byType(RandoriScreen), findsOneWidget);
  });

  testWidgets('rien d’appris : le bouton est grisé et dit pourquoi', (t) async {
    await open(t, KanaCourseScreen(data: emptyData(), katakana: true));
    expect(find.text('S’ouvre dès que tu as appris une première carte ici.'), findsOneWidget);
    await t.tap(find.text('Randori'));
    await t.pumpAndSettle();
    expect(find.byType(RandoriScreen), findsNothing);
  });

  testWidgets('leçon de kanji terminée : fiches ou quiz au choix', (t) async {
    await open(t, KanjiLessonScreen(data: learned(), lesson: 0));
    await t.tap(find.text('Quiz'));
    await t.pumpAndSettle();
    expect(find.text('Passer au quiz'), findsNothing);
    await t.tap(find.text('Fiches'));
    await t.pumpAndSettle();
    expect(find.text('Suivant'), findsOneWidget);
    await open(t, KanjiLessonScreen(data: emptyData(), lesson: 0));
    expect(find.text('Fiches'), findsNothing); // première fois : dans l'ordre
  });

  testWidgets('unité terminée : on va droit à la règle', (t) async {
    final unit = paliers.first.units.first;
    await open(t, GrammarUnitScreen(data: learned()..grammar.done.add(unit.number), unit: unit));
    await t.tap(find.text('Règle'));
    await t.pumpAndSettle();
    expect(find.text(unit.note), findsOneWidget);
    await open(t, GrammarUnitScreen(data: emptyData(), unit: unit));
    expect(find.text('Règle'), findsNothing);
  });

  testWidgets('la collection n’est que dans Révision', (t) async {
    final d = learned();
    await open(t, Scaffold(body: ProfileScreen(data: d)), size: const Size(420, 2400));
    expect(find.byType(KanjiStamp), findsNothing);
    await open(t, Scaffold(body: RevisionScreen(data: d)), size: const Size(420, 2400));
    expect(find.byType(KanjiStamp), findsWidgets);
    expect(find.text('Randori'), findsOneWidget);
  });

  testWidgets('petit écran, texte x1,6 : aucun débordement', (t) async {
    await t.runAsync(() async {
      await font('Rounded', ['assets/fonts/MPLUSRounded1c-Bold.ttf', 'assets/fonts/MPLUSRounded1c-ExtraBold.ttf']);
      await font('Bricolage', ['assets/fonts/BricolageGrotesque-Bold.ttf', 'assets/fonts/BricolageGrotesque-ExtraBold.ttf']);
    });
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final d = learned()..grammar.done.add(1);
    const size = Size(360, 640);
    for (final screen in [
      KanaCourseScreen(data: d, katakana: false),
      KanaRowScreen(data: d, row: 0),
      CollectionScreen(data: d),
      KanjiLessonScreen(data: d, lesson: 0),
      GrammarUnitScreen(data: d, unit: paliers.first.units.first),
      for (var seed = 0; seed < 4; seed++) RandoriScreen(drills: kanjiDrills(d), random: math.Random(seed)),
    ]) {
      await open(t, screen, size: size);
    }
  });

  // Captures pour relire le rendu : CAPTURES=/un/dossier flutter test …
  final out = Platform.environment['CAPTURES'];
  testWidgets('captures', skip: out == null, (t) async {
    await t.runAsync(() async {
      await font('Rounded', ['assets/fonts/MPLUSRounded1c-Medium.ttf', 'assets/fonts/MPLUSRounded1c-Bold.ttf', 'assets/fonts/MPLUSRounded1c-ExtraBold.ttf']);
      await font('Bricolage', ['assets/fonts/BricolageGrotesque-Medium.ttf', 'assets/fonts/BricolageGrotesque-Bold.ttf', 'assets/fonts/BricolageGrotesque-ExtraBold.ttf']);
      final sdk = File(Platform.resolvedExecutable).parent.path.split('/bin/cache').first;
      await font('MaterialIcons', ['$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
    });
    final d = learned()..grammar.done.add(1);
    d.prefs.openSections = {'kanji'};
    final kana = [for (final k in allKana.take(10)) KanaDrill(k)];
    for (final (name, screen) in [
      ('r1-hiragana', KanaCourseScreen(data: d, katakana: false)),
      ('r2-rangee', KanaRowScreen(data: d, row: 0)),
      ('r3-randori-kana', RandoriScreen(drills: kana, random: math.Random(2))),
      ('r4-randori-kanji', RandoriScreen(drills: kanjiDrills(d), random: math.Random(3))),
      ('r5-revision', Scaffold(body: Halftone(child: SafeArea(child: RevisionScreen(data: d))))),
      ('r6-cours', Scaffold(body: Halftone(child: SafeArea(child: CourseScreen(data: d))))),
      ('r7-unite', GrammarUnitScreen(data: d, unit: paliers.first.units.first)),
      ('r8-collection', CollectionScreen(data: d)),
    ]) {
      await open(t, screen);
      if (name == 'r5-revision' || name == 'r6-cours') {
        await t.drag(find.byType(Scrollable).first, Offset(0, name == 'r5-revision' ? -900 : -1150));
        await t.pumpAndSettle();
      }
      final b = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
      await t.runAsync(() async {
        final png = await (await b.toImage(pixelRatio: 1.5)).toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  });
}
