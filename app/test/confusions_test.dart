// Les kana confondus : ce qu'on retient, le face-à-face, et son écran.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/confusions.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/randori.dart';
import 'package:kana_app/screens/duel_screen.dart';
import 'package:kana_app/screens/kana_course_screen.dart';
import 'package:kana_app/screens/randori_screen.dart';
import 'package:kana_app/storage.dart';
import 'package:kana_app/strokes.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/review_card.dart';
import 'package:kana_app/ui/stroke_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show font;
import 'screens_test.dart' show emptyData;

Kana k(String char) => allKana.firstWhere((x) => x.char == char);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('les groupes : de vrais kana, d’une seule écriture', () {
    for (final group in lookAlikes) {
      expect(group.length, inInclusiveRange(2, 3));
      expect({for (final char in group.keys) k(char).isKatakana}.length, 1);
    }
    expect(rivalsOf('さ'), {'ち', 'き'});
    expect(rivalsOf('ん'), isEmpty);
    expect(rivalsOf('い'), isEmpty);
    expect(cueFor('ぬ', 'め'), contains('boucle'));
    expect(cueFor('ぬ', 'シ'), isNull);
  });

  test('le romaji tapé désigne un kana de la même écriture', () {
    expect(kanaTyped(' ME ', k('ぬ'))?.char, 'め');
    expect(kanaTyped('tsu', k('シ'))?.char, 'ツ');
    expect(kanaTyped('nu', k('ぬ')), isNull);
    expect(kanaTyped('zzz', k('ぬ')), isNull);
    expect(kanaTyped('ji', k('ぢ')), isNull); // juste, même si じ se lit pareil
  });

  test('deux confusions rapprochées : à travailler ; éloignées : non', () {
    final c = Confusions();
    expect(c.mixedUp('ぬ', 'め'), isFalse);
    c.right('ぬ');
    expect(c.mixedUp('め', 'ぬ'), isTrue); // dans l'autre sens aussi
    c.shown('ぬ', 'め');
    expect(c.mixedUp('ぬ', 'め'), isTrue);
    final copy = Confusions.fromJson(c.toJson());
    expect(copy.pairs, [('ぬ', 'め')]);
    c.settled(['ぬ', 'め', 'の']);
    expect(c.pairs, isEmpty);
    c.mixedUp('ぬ', 'め');
    for (var i = 0; i < 4; i++) {
      c.right('め');
    }
    expect(c.pairs, isEmpty);
    expect(c.mixedUp('ぬ', 'め'), isFalse);
  });

  test('face-à-face : 3 tours au moins, 8 au plus, lecture puis écriture', () {
    int play(bool Function(int) right, {int n = 2}) {
      final d = Duel(allKana.take(n).toList(), math.Random(1));
      var i = 0;
      final modes = <bool>[], asked = <Kana>[];
      while (d.next()) {
        modes.add(d.writing);
        asked.add(d.current);
        d.answered(right(i++));
      }
      expect(modes.take(2 * n), [for (var i = 0; i < 2 * n; i++) i >= n]);
      expect(asked.take(n).toSet().length, n);
      expect(d.won, right(0));
      return i;
    }

    expect(play((_) => true), 6);
    expect(play((_) => true, n: 3), 9);
    expect(play((_) => false), 16);
  });

  test('ce qu’on propose : ses confusions d’abord, puis les sosies appris', () {
    final c = Confusions()..mixedUp('あ', 'め');
    final known = [for (final char in ['あ', 'ぬ', 'め', 'ね', 'わ']) k(char)];
    expect(duelsFor(c, known).map((d) => d.map((x) => x.char).join()), ['あめ', 'ぬめ', 'ねわ']);
    expect(duelsFor(c, [k('あ')]), isEmpty);
  });

  Future<void> open(WidgetTester t, Widget screen, {Size size = const Size(384, 800)}) async {
    await t.runAsync(loadStrokes);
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

  Future<void> type(WidgetTester t, String romaji) async {
    await t.enterText(find.byType(TextField), romaji);
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
  }

  // Trace le trait [i] de [char] sur la carte affichée.
  Future<void> trace(WidgetTester t, String char, int i) async {
    final p = (await t.runAsync(loadStrokes))!.of(char)![i].points;
    final box = t.getRect(find.byType(WritingPad));
    Offset at(Pt q) => box.topLeft + Offset(q.$1, q.$2) * (box.width / strokeBox);
    final g = await t.startGesture(at(p.first));
    for (final q in p.skip(1)) {
      await g.moveTo(at(q));
    }
    await g.up();
    await t.pumpAndSettle();
  }

  String shown(WidgetTester t) => t.widget<StrokeStamp>(find.byType(StrokeStamp)).word;

  Future<void> answerRight(WidgetTester t) async {
    if (find.byType(TextField).evaluate().isNotEmpty) {
      await type(t, k(shown(t)).romaji.first);
      await t.tap(find.text('Suivant'));
    } else {
      await t.tap(find.text('Je ne sais plus'));
      await t.pumpAndSettle();
      await t.tap(find.text('Je savais'));
    }
    await t.pumpAndSettle();
  }

  testWidgets('Randori : la 2e confusion ouvre le face-à-face, qui se gagne', (t) async {
    final c = Confusions();
    await open(t, RandoriScreen(drills: [KanaDrill(k('ぬ')), KanaDrill(k('め'))], confusions: c, random: math.Random(1)));
    var wrong = 0;
    for (var i = 0; i < 30 && find.byType(DuelScreen).evaluate().isEmpty; i++) {
      if (find.byType(TextField).evaluate().isEmpty) {
        await answerRight(t);
        continue;
      }
      final other = shown(t) == 'ぬ' ? 'me' : 'nu';
      await type(t, other);
      expect(find.text('Tu as écrit « $other », c’est ${other == 'me' ? 'め' : 'ぬ'}'), findsOneWidget);
      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
      wrong++;
    }
    expect(wrong, greaterThan(1));
    expect(find.text('Ne les confonds plus'), findsOneWidget);
    expect(find.textContaining('nœud'), findsOneWidget);
    await t.tap(find.text('M’entraîner'));
    await t.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await answerRight(t);
    }
    expect(find.text('Tu les distingues !'), findsOneWidget);
    expect((await loadConfusions()).pairs, isEmpty);
    await t.tap(find.text('Continuer'));
    await t.pumpAndSettle();
    expect(find.byType(RandoriScreen), findsOneWidget);
  });

  testWidgets('une faute de frappe n’est pas une confusion', (t) async {
    final c = Confusions();
    await open(t, DuelScreen(kana: [k('ぬ'), k('め')], confusions: c));
    await t.tap(find.text('M’entraîner'));
    await t.pumpAndSettle();
    await type(t, shown(t) == 'ぬ' ? 'me' : 'nu');
    await t.tap(find.text('Faute de frappe'));
    await t.pumpAndSettle();
    await t.tap(find.text('Suivant'));
    await t.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    expect(c.pairs, isEmpty);
  });

  testWidgets('écrire め quand on demande ぬ : l’appli le dit', (t) async {
    final book = (await t.runAsync(loadStrokes))!;
    final mixed = <String>[];
    await open(
      t,
      WritingCard(
        word: 'ぬ', chars: const ['ぬ'], book: book, guided: false, series: (done: 0, left: 1, score: null),
        tag: '', color: Pastel.pink, question: const [], answer: const [], onAnswer: (_) {}, onMixedUp: mixed.add,
      ),
    );
    await trace(t, 'ぬ', 0);
    await trace(t, 'め', 1);
    expect(find.text('Là, tu écris め'), findsOneWidget);
    expect(find.textContaining('nœud'), findsOneWidget);
    expect(mixed, ['め']);
    await trace(t, 'ぬ', 1);
    expect(find.text('Tous les traits dans le bon sens'), findsNothing); // un trait repris
    expect(find.text('1 trait repris'), findsOneWidget);
  });

  testWidgets('petit écran, texte x1,6 : aucun débordement', (t) async {
    await t.runAsync(() async {
      await font('Rounded', ['assets/fonts/MPLUSRounded1c-Bold.ttf', 'assets/fonts/MPLUSRounded1c-ExtraBold.ttf']);
      await font('Bricolage', ['assets/fonts/BricolageGrotesque-Bold.ttf', 'assets/fonts/BricolageGrotesque-ExtraBold.ttf']);
    });
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final group in lookAlikes) {
      await open(t, DuelScreen(kana: group.keys.map(k).toList(), confusions: Confusions(), caught: true), size: const Size(360, 640));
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
    final book = (await t.runAsync(loadStrokes))!;
    Future<void> shoot(String name) => t.runAsync(() async {
      final image = await t.firstRenderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary)).toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await open(t, DuelScreen(kana: [k('ぬ'), k('め')], confusions: Confusions(), caught: true));
    await shoot('c1-face-a-face');
    await open(t, DuelScreen(kana: [k('ね'), k('れ'), k('わ')], confusions: Confusions()));
    await shoot('c2-trois');
    await open(
      t,
      WritingCard(
        word: 'ぬ', chars: const ['ぬ'], book: book, guided: false, series: (done: 3, left: 9, score: null),
        tag: 'Kana · écriture', color: Pastel.pink, question: const [CardText('nu', size: 27, bold: true), CardText('en hiragana', mute: true)],
        answer: const [], onAnswer: (_) {},
      ),
    );
    await trace(t, 'ぬ', 0);
    await trace(t, 'め', 1);
    await shoot('c3-ecriture');
    final d = emptyData();
    final now = DateTime.now().toUtc();
    for (var i = 0; i < 10; i++) {
      d.deck.introduceNextRow(now);
    }
    for (final x in d.deck.dueNow(now)) {
      d.deck.review(x, true, now);
    }
    await open(t, KanaCourseScreen(data: d, katakana: false));
    await shoot('c4-hiragana');
  });
}
