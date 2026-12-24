// L'écran de lecture : tourner les pages, fermer la fiche, et surtout ne
// jamais mélanger deux pages quand on va plus vite que le calcul.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kana_app/bubbles.dart';
import 'package:kana_app/engine.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/reading.dart';
import 'package:kana_app/screens/reader_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens_test.dart' show emptyData;

Reading _reading(String text) => Reading(
  text: text,
  words: [Word(surface: text, reading: '', base: text, pos: 'nom', aux: const [], entries: const [])],
  timingsMs: const {},
);

/// Un calcul dont le test décide quand il se termine.
class FakeEngine implements ReadingEngine {
  final reads = <Completer<Reading>>[];

  @override
  Future<Detection> detect(Uint8List photo, {Rect? page}) async => const Detection(
    bubbles: [Bubble(box: Rect.fromLTRB(0.3, 0.3, 0.7, 0.7), score: 1, kind: 'text_bubble')],
    timingsMs: {},
  );

  @override
  Future<Reading> read(Uint8List photo, Rect box) => (reads..add(Completer())).last.future;

  @override
  Future<Reading> analyze(String text) async => _reading(text);

  @override
  Future<String> translate(String text) async => 'traduction';
}

void main() {
  late Directory dir;
  late Library library;
  late Manga manga;
  late FakeEngine engine;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('yonde');
    library = Library();
    manga = library.add('Test', now: DateTime.utc(2026, 12, 24));
    engine = FakeEngine();
    for (var i = 0; i < 3; i++) {
      final f = File('${dir.path}/$i.png')
        ..writeAsBytesSync(img.encodePng(img.fill(img.Image(width: 60, height: 90), color: img.ColorRgb8(250, 250, 250))));
      manga.pages.add(f.path);
    }
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Laisse passer les vraies lectures de fichier, puis redessine.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ReaderScreen(data: emptyData(), manga: manga, initialPage: 0, engine: engine),
          )),
          child: const Text('ouvrir'),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  }

  final page = find.byType(InteractiveViewer);
  Finder title(int n) => find.textContaining('page $n /');

  testWidgets('glisser vers la droite : page suivante ; vers la gauche : précédente', (tester) async {
    await open(tester);
    expect(title(1), findsOneWidget);
    await tester.fling(page, const Offset(200, 0), 1000);
    await settle(tester);
    expect(title(2), findsOneWidget);
    await tester.fling(page, const Offset(-200, 0), 1000);
    await settle(tester);
    expect(title(1), findsOneWidget);
    // Première page : rien avant.
    await tester.fling(page, const Offset(-200, 0), 1000);
    await settle(tester);
    expect(title(1), findsOneWidget);
  });

  testWidgets('page tournée pendant la lecture d\'une bulle : la fiche ne s\'ouvre pas', (tester) async {
    await open(tester);
    await tester.tap(page);
    await tester.pump();
    expect(engine.reads, hasLength(1));
    await tester.tap(find.byTooltip('Page suivante'));
    await settle(tester);
    engine.reads.single.complete(_reading('猫'));
    await settle(tester);
    expect(title(2), findsOneWidget);
    expect(find.text('猫'), findsNothing);
  });

  testWidgets('fiche fermée pendant la lecture : elle ne revient pas', (tester) async {
    await open(tester);
    await tester.tap(page);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pump();
    engine.reads.single.complete(_reading('猫'));
    await settle(tester);
    expect(find.text('猫'), findsNothing);
    // Et on peut toucher la bulle de nouveau.
    await tester.tap(page);
    await tester.pump();
    expect(engine.reads, hasLength(2));
  });

  testWidgets('bouton retour : ferme la fiche, puis la page', (tester) async {
    await open(tester);
    await tester.tap(page);
    engine.reads.single.complete(_reading('猫'));
    await settle(tester);
    expect(find.text('猫'), findsWidgets);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('猫'), findsNothing);
    expect(title(1), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('ouvrir'), findsOneWidget);
  });

  testWidgets('image abîmée : un message, et on peut supprimer la page', (tester) async {
    File(manga.pages[0]).writeAsStringSync('pas une image');
    await open(tester);
    expect(find.textContaining('Cette image est abîmée'), findsOneWidget);
    await tester.tap(find.byTooltip('Plus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer cette page'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await settle(tester);
    expect(manga.pages, hasLength(2));
    expect(File('${dir.path}/0.png').existsSync(), isFalse);
    expect(find.textContaining('page 1 / 2'), findsOneWidget);
    expect(find.textContaining('Cette image est abîmée'), findsNothing);
  });

  test('pageTurn : un quart de la largeur ou un geste vif, jamais en biais', () {
    expect(pageTurn(const Offset(120, 10), 0, 400), 1);
    expect(pageTurn(const Offset(-120, 10), 0, 400), -1);
    expect(pageTurn(const Offset(60, 0), 0, 400), 0);
    expect(pageTurn(const Offset(60, 0), 800, 400), 1);
    expect(pageTurn(const Offset(60, 0), -800, 400), 0); // revenu en arrière
    expect(pageTurn(const Offset(120, 110), 800, 400), 0);
  });
}
