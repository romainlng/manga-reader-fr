// La carte de révision : tracer au doigt, se tromper de sens, répondre ; et la
// mise en page sur petit écran avec du texte agrandi.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' show Rating;
import 'package:kana_app/confusions.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/review_screen.dart';
import 'package:kana_app/strokes.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/stroke_art.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:kana_app/vocab_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show font;

void main() {
  final book = StrokeBook(ByteData.sublistView(File('assets/strokes/kanjivg.bin').readAsBytesSync()));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester t, Widget screen, {Size size = const Size(384, 800), Brightness mode = Brightness.light}) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(mode), home: RepaintBoundary(child: screen)),
    );
    await t.pumpAndSettle();
  }

  /// Trace le trait [i] de [char] dans le carré.
  Future<void> trace(WidgetTester t, String char, int i, {bool backwards = false}) async {
    final box = t.getRect(find.byType(WritingPad));
    final p = book.of(char)![i].points;
    final at = [for (final (x, y) in backwards ? p.reversed : p) box.topLeft + Offset(x, y) * (box.width / strokeBox)];
    final g = await t.startGesture(at.first);
    for (final o in at.skip(1)) {
      await g.moveTo(o);
    }
    await g.up();
    await t.pumpAndSettle();
  }

  /// Un paquet d'un mot, déjà révisé [reviews] fois et de nouveau à revoir.
  VocabDeck one(String word, String reading, String fr, {int reviews = 0, String sentence = ''}) {
    final now = DateTime.now().toUtc();
    final deck = VocabDeck();
    final w = deck.add(word: word, reading: reading, meanings: [fr], lang: 'fr', sentence: sentence, now: now)!;
    for (var i = 0; i < reviews; i++) {
      deck.review(w, true, now.subtract(const Duration(days: 1)));
    }
    deck.cards[w.id]!.due = now.subtract(const Duration(minutes: 1));
    return deck;
  }

  testWidgets('premier passage : on suit le modèle, puis on réécrit aussitôt de tête', (t) async {
    final deck = one('木', 'き', 'l’arbre');
    await open(t, VocabScreen(vocab: deck));
    expect(find.text('Trait 1 sur 4'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await trace(t, '木', i);
    }
    expect(find.text('Voilà, tu l’as tracé !'), findsOneWidget);
    expect(find.text('Suivant'), findsNothing); // pas moyen de sauter l'étape
    await t.tap(find.text('Maintenant, de tête'));
    await t.pumpAndSettle();
    expect(find.text('À toi, de tête'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await trace(t, '木', i);
    }
    await t.tap(find.text('Suivant'));
    await t.pumpAndSettle();
    expect(deck.logs.single.rating, Rating.good);
    expect(find.text('Tout est revu !'), findsOneWidget);
    expect(find.textContaining('1 carte revient'), findsOneWidget);
  });

  testWidgets('premier passage raté de tête : revoir le modèle, ou carte à revoir vite', (t) async {
    final deck = one('木', 'き', 'l’arbre');
    await open(t, VocabScreen(vocab: deck));
    Future<void> tap(String label) async {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    await tap('Passer le tracé');
    await tap('Maintenant, de tête');
    await tap('Je ne sais plus');
    await tap('Revoir le modèle');
    expect(find.text('Écriture · nouveau'), findsOneWidget);
    await tap('Passer le tracé');
    await tap('Maintenant, de tête');
    await tap('Je ne sais plus');
    await tap('Suivant');
    expect(deck.logs.single.rating, Rating.again);
  });

  testWidgets('écriture : un trait à l’envers est refusé, le mot se finit', (t) async {
    final deck = one('日本', 'にほん', 'le Japon', reviews: 2);
    await open(t, VocabScreen(vocab: deck));
    await trace(t, '日', 0, backwards: true);
    expect(find.text('Bon trait, mais à l’envers'), findsOneWidget);
    await trace(t, '日', 1);
    expect(find.text('Ce trait vient plus tard'), findsOneWidget);
    for (final char in ['日', '本']) {
      for (var i = 0; i < book.of(char)!.length; i++) {
        await trace(t, char, i);
      }
    }
    expect(find.text('2 traits repris'), findsOneWidget);
    expect(find.text('日 soleil ; jour · 本 livre ; origine'), findsOneWidget);
    await t.tap(find.text('Voir l’ordre des traits'));
    await t.pumpAndSettle();
    expect(find.text('Rejouer le tracé'), findsOneWidget);
    await t.tap(find.text('Oublié'));
    await t.pumpAndSettle();
    expect(deck.logs.length, 3);
  });

  testWidgets('écriture : « Je ne sais plus » montre la réponse', (t) async {
    await open(t, VocabScreen(vocab: one('猫', 'ねこ', 'le chat', reviews: 2)));
    await t.tap(find.text('Je ne sais plus'));
    await t.pumpAndSettle();
    expect(find.text('Voilà la réponse'), findsOneWidget);
    expect(find.text('Oublié'), findsOneWidget);
  });

  testWidgets('lecture : la réponse est cachée, puis montrée', (t) async {
    await open(t, VocabScreen(vocab: one('猫', 'ねこ', 'le chat', reviews: 1, sentence: '猫だ！')));
    expect(find.text('ねこ'), findsNothing);
    await t.tap(find.text('Voir la réponse'));
    await t.pumpAndSettle();
    expect(find.text('ねこ'), findsOneWidget);
    await t.tap(find.text('Je savais'));
    await t.pumpAndSettle();
    expect(find.text('Terminer'), findsOneWidget);
  });

  testWidgets('kana : écriture guidée, puis lecture au clavier avec faute de frappe', (t) async {
    final deck = Deck()..introduceNextRow(DateTime.now().toUtc());
    deck.cards.removeWhere((id, _) => id > 0); // seulement あ
    await open(t, ReviewScreen(deck: deck, confusions: Confusions()));
    for (var i = 0; i < 3; i++) {
      await trace(t, 'あ', i);
    }
    await t.tap(find.text('Maintenant, de tête'));
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await trace(t, 'あ', i);
    }
    await t.tap(find.text('Suivant'));
    await t.pumpAndSettle();
    deck.cards[0]!.due = DateTime.utc(2020);
    await open(t, ReviewScreen(key: UniqueKey(), deck: deck, confusions: Confusions()));
    await t.enterText(find.byType(TextField), 'o');
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text('Tu as écrit « o », c’est お'), findsOneWidget);
    await t.tap(find.text('Faute de frappe'));
    await t.pumpAndSettle();
    expect(find.text('Correct !'), findsOneWidget);
    expect(deck.logs.length, 2);
  });

  group('mise en page', () {
    for (final scale in [1.0, 1.6]) {
      testWidgets('petit écran, texte x$scale, clavier ouvert', (t) async {
        await t.runAsync(() async {
          await font('Rounded', ['assets/fonts/MPLUSRounded1c-Medium.ttf', 'assets/fonts/MPLUSRounded1c-ExtraBold.ttf']);
          await font('Bricolage', ['assets/fonts/BricolageGrotesque-Bold.ttf', 'assets/fonts/BricolageGrotesque-ExtraBold.ttf']);
        });
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        const long = 'de toutes ses forces, avec acharnement, en y mettant tout son cœur et sans jamais compter ses heures';
        const size = Size(360, 640);
        for (final reviews in [0, 1, 2]) {
          final deck = one('一生懸命', 'いっしょうけんめい', long, reviews: reviews, sentence: '一生懸命に生きる！' * 4);
          await open(t, VocabScreen(key: UniqueKey(), vocab: deck), size: size);
          await t.tap(find.text(['Passer le tracé', 'Voir la réponse', 'Je ne sais plus'][reviews]));
          await t.pumpAndSettle();
        }
        final kana = Deck()..introduceNextRow(DateTime.now().toUtc());
        for (final k in kana.dueNow(DateTime.now().toUtc())) {
          kana.review(k, true, DateTime.now().toUtc());
          kana.cards[k.id]!.due = DateTime.utc(2020);
        }
        t.view.viewInsets = FakeViewPadding(bottom: 280 * t.view.devicePixelRatio);
        addTearDown(t.view.resetViewInsets);
        await open(t, ReviewScreen(key: UniqueKey(), deck: kana, confusions: Confusions()), size: size);
        expect(find.byType(TextField), findsOneWidget);
      });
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
    Future<void> shot(String name) async {
      final b = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
      await t.runAsync(() async {
        final image = await b.toImage(pixelRatio: 1.5);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    VocabDeck three(int reviews) {
      final d = one('日本', 'にほん', 'le Japon', reviews: reviews);
      for (final w in ['山', '川']) {
        d.add(word: w, reading: w, meanings: ['x'], lang: 'fr', sentence: '', now: DateTime.now().toUtc());
      }
      return d;
    }

    await open(t, VocabScreen(key: UniqueKey(), vocab: three(0)));
    await trace(t, '日', 0);
    await shot('1');
    await open(t, VocabScreen(key: UniqueKey(), vocab: three(2)));
    for (var i = 0; i < 4; i++) {
      await trace(t, '日', i);
    }
    await trace(t, '本', 0, backwards: true);
    await shot('2');
    for (var i = 0; i < 5; i++) {
      await trace(t, '本', i);
    }
    await shot('3');
    await t.tap(find.text('Voir l’ordre des traits'));
    await t.pumpAndSettle();
    await shot('4');
    await open(t, VocabScreen(key: UniqueKey(), vocab: one('食べる', 'たべる', 'manger', reviews: 1, sentence: 'ご飯を食べる！')), mode: Brightness.dark);
    await shot('5');
    await t.tap(find.text('Voir la réponse'));
    await t.pumpAndSettle();
    await shot('6');
    final kana = Deck()..introduceNextRow(DateTime.now().toUtc());
    await open(t, ReviewScreen(key: UniqueKey(), deck: kana, confusions: Confusions()));
    await shot('7');
    for (final k in kana.dueNow(DateTime.now().toUtc())) {
      kana.review(k, true, DateTime.now().toUtc());
      kana.cards[k.id]!.due = DateTime.utc(2020);
    }
    await open(t, ReviewScreen(key: UniqueKey(), deck: kana, confusions: Confusions()));
    await shot('8');
  });
}
