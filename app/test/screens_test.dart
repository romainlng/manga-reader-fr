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
import 'package:kana_app/ui/cartoon.dart';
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

    await tester.tap(find.text('Révision').last);
    await tester.pumpAndSettle();
    expect(find.text('Cartes du jour'), findsOneWidget);
    expect(find.text('0 jour'), findsOneWidget);

    await tester.tap(find.text('Cours').last);
    await tester.pumpAndSettle();
    expect(find.text('Hiragana'), findsOneWidget);
    expect(find.text('Premiers kanji'), findsOneWidget);

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Badges'), findsOneWidget);
    expect(find.text('0 / 6'), findsOneWidget);
  });

  testWidgets('Réglages : passer en mode sombre', (tester) async {
    final data = emptyData();
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MangaApp(data: data));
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
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Traduction visible'));
    await tester.pumpAndSettle();
    expect(data.prefs.showTranslation, isTrue);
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
            bottom: const SizedBox.shrink(),
          ),
        ),
      ),
    ));
    expect(find.text('BULLE 2 / 5'), findsOneWidget);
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
    expect(find.text('Premiers kanji'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Cartes du jour'), findsOneWidget);
    // La barre suit : toucher Profil saute directement au dernier onglet.
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Badges'), findsOneWidget);
  });
}
