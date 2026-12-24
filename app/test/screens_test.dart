// Tests d'affichage de la nouvelle interface : les 4 onglets, le thème sombre,
// et le panneau d'une bulle (mots, kanji verts / rouges, grammaire).

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/reading.dart';
import 'package:kana_app/screens/bubble_panel.dart';
import 'package:kana_app/screens/reader_screen.dart' show pageShift;
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/snappy_physics.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reading_test.dart' show sample;

AppData emptyData() => AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  swipeTests();

  testWidgets('les 4 onglets s’ouvrent depuis la barre flottante', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: emptyData()));
    expect(find.text('Bibliothèque'), findsWidgets);
    expect(find.textContaining('Ta bibliothèque est vide'), findsOneWidget);

    await tester.tap(find.byTooltip('Révision'));
    await tester.pumpAndSettle();
    expect(find.text('Cartes du jour'), findsOneWidget);
    expect(find.text('0 jour'), findsOneWidget);

    await tester.tap(find.byTooltip('Cours'));
    await tester.pumpAndSettle();
    expect(find.text('Hiragana'), findsOneWidget);
    expect(find.text('Palier 1 · Se présenter'), findsOneWidget);

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Badges ·'), findsOneWidget);
    expect(find.text('Badges · 0 / 39'), findsOneWidget);
  });

  testWidgets('retour au premier plan un autre jour : la rangée de kana du jour arrive', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = emptyData();
    await tester.pumpWidget(MangaApp(data: data));
    expect(data.deck.rowsIntroduced, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(data.deck.rowsIntroduced, 1);
    // Le même jour, une seule rangée.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(data.deck.rowsIntroduced, 1);
  });

  testWidgets('Réglages : passer en mode sombre', (tester) async {
    final data = emptyData();
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: data));
    await tester.tap(find.byTooltip('Profil')); // la roue n'est que sur le Profil
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();
    expect(data.prefs.themeMode, ThemeMode.dark);
    final ctx = tester.element(find.text('Apparence'));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Cartoon.of(ctx).bg, Cartoon.dark.bg);
  });

  testWidgets('Réglages : traduction cachée par défaut, visible au choix', (tester) async {
    final data = emptyData();
    expect(data.prefs.showTranslation, isFalse);
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: data));
    await tester.tap(find.byTooltip('Profil')); // la roue n'est que sur le Profil
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Traduction visible'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Traduction visible'));
    await tester.pumpAndSettle();
    expect(data.prefs.showTranslation, isTrue);
  });

  testWidgets('Réglages : bulles entourées par défaut, enlevables', (tester) async {
    final data = emptyData();
    expect(data.prefs.showBubbles, isTrue);
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: data));
    await tester.tap(find.byTooltip('Profil')); // la roue n'est que sur le Profil
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Entourer les bulles'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entourer les bulles'));
    await tester.pumpAndSettle();
    expect(data.prefs.showBubbles, isFalse);
  });

  group('pageShift (la bulle lue reste au-dessus de la fiche)', () {
    // Photo dessinée sur 400 x 800 px à partir du haut de l'écran.
    const dest = Rect.fromLTWH(0, 0, 400, 800);
    test('bulle déjà visible : la page ne bouge pas', () {
      expect(pageShift(const Rect.fromLTRB(0.1, 0.1, 0.3, 0.2), dest, visibleHeight: 360), 0);
    });
    test('bulle cachée par la fiche : la page remonte juste assez', () {
      // Bas de la bulle à 640 px, 360 px visibles, marge 12 : 640 + 12 - 360.
      expect(pageShift(const Rect.fromLTRB(0.1, 0.7, 0.3, 0.8), dest, visibleHeight: 360), 292);
    });
    test('bulle plus haute que la zone visible : son haut reste à l’écran', () {
      // Haut à 160 px : on remonte au plus de 160 - 12.
      expect(pageShift(const Rect.fromLTRB(0.1, 0.2, 0.3, 0.9), dest, visibleHeight: 300), 148);
    });
  });

  testWidgets('panneau de bulle : kanji nouveau en rouge, ajout, grammaire', (tester) async {
    final reading = Reading.fromJson(sample);
    List<Word>? added;
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          height: 600,
          child: BubblePanel(
            reading: reading,
            error: null,
            loading: false,
            furigana: true,
            translation: Future.value('Tu as mangé le chat.'),
            showTranslation: false,
            known: const {},
            number: 2,
            total: 5,
            onWord: (_) {},
            onAddWords: (w) => added = w,
            onEdit: () {},
            onClose: () {},
          ),
        ),
      ),
    ));
    expect(find.text('BULLE 2 / 5'), findsOneWidget);
    // Flèches de bulle : sans voisine fournie, désactivées (pas d'erreur).
    expect(find.byTooltip('Bulle suivante'), findsOneWidget);
    // Traduction cachée par défaut ; un toucher la révèle, un autre la recache.
    expect(find.textContaining('Tu as mangé'), findsNothing);
    await tester.tap(find.text('Voir la traduction'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tu as mangé le chat.'), findsOneWidget);
    await tester.tap(find.textContaining('Tu as mangé le chat.'));
    await tester.pumpAndSettle();
    expect(find.text('Voir la traduction'), findsOneWidget);
    expect(find.text('Kanji (1)'), findsOneWidget);
    expect(find.text('manger'), findsOneWidget); // onglet Mots

    await tester.tap(find.text('Kanji (1)'));
    await tester.pumpAndSettle();
    expect(find.text('+ nouveau'), findsOneWidget);
    await tester.tap(find.text('Ajouter 1 mot à ma collection'));
    expect(added!.single.base, '食べる');

    await tester.tap(find.text('Grammaire'));
    await tester.pumpAndSettle();
    expect(find.text('négation'), findsOneWidget);
    expect(find.textContaining('c\'est'), findsOneWidget);
  });
}

void swipeTests() {
  // Glisser lentement puis s'arrêter avant de lâcher : aucun élan.
  Future<void> slowDrag(WidgetTester tester, double dx) async {
    final g = await tester.startGesture(tester.getCenter(find.byType(PageView)));
    for (var i = 1; i <= 10; i++) {
      await g.moveBy(Offset(dx / 10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await g.up();
    await tester.pumpAndSettle();
  }

  // Geste rapide : le doigt parcourt la distance en 80 ms (> 400 px/s).
  Future<void> fastDrag(WidgetTester tester, double dx) async {
    await tester.timedDrag(find.byType(PageView), Offset(dx, 0), const Duration(milliseconds: 80));
    await tester.pumpAndSettle();
  }

  // Distances en part de l'écran (420 px). La « zone morte » du doigt est
  // comptée (dragStartBehavior: down dans main.dart).
  testWidgets('geste lent : il faut la moitié de l’écran', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: emptyData()));
    await slowDrag(tester, -420 * 0.4); // 40 % : on reste
    expect(find.text('Cartes du jour'), findsNothing);
    await slowDrag(tester, -420 * 0.6); // 60 % : onglet suivant
    expect(find.text('Cartes du jour'), findsOneWidget);
  });

  testWidgets('geste rapide : 8 % de l’écran suffisent', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: emptyData()));
    await fastDrag(tester, -420 * 0.06); // 6 % : on reste
    expect(find.text('Cartes du jour'), findsNothing);
    await fastDrag(tester, -420 * 0.12); // 12 % : onglet suivant
    expect(find.text('Cartes du jour'), findsOneWidget);
    await fastDrag(tester, 420 * 0.12); // retour
    expect(find.text('Cartes du jour'), findsNothing);
  });

  test('targetPage : 50 % lent, 8 % rapide, dans le sens du lancer', () {
    double t(double page, double v) => SnappyPageScrollPhysics.targetPage(page, v);
    expect(t(0.45, 0), 0);
    expect(t(0.55, 0), 1);
    expect(t(0.3, 200), 0); // pas assez rapide
    expect(t(0.07, 800), 0);
    expect(t(0.09, 800), 1);
    expect(t(0.93, -800), 1);
    expect(t(0.91, -800), 0);
  });

  testWidgets('glisser vers la gauche passe à l’onglet suivant, vers la droite revient', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: emptyData()));
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Cartes du jour'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Palier 1 · Se présenter'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Cartes du jour'), findsOneWidget);
    // La barre suit : toucher Profil saute directement au dernier onglet.
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Badges ·'), findsOneWidget);
  });
}
