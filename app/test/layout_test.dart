// Mise en page sur petits et grands écrans, avec le texte agrandi dans les
// réglages du téléphone (x1,3 et x1,6, fréquent sur Samsung) : aucun écran ne
// doit déborder (bandes jaunes et noires en mode debug). Les vraies polices
// sont chargées, pour mesurer le texte comme sur le téléphone.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/achievements.dart';
import 'package:kana_app/badges.dart';
import 'package:kana_app/screens/badges_screen.dart';
import 'package:kana_app/screens/collection_screen.dart';
import 'package:kana_app/screens/kanji_screen.dart';
import 'package:kana_app/screens/tutorial_screen.dart';
import 'package:kana_app/ui/celebration.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/reading.dart';
import 'package:kana_app/screens/bubble_panel.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/covers.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reading_test.dart' show sample;

Future<void> font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final size in [const Size(360, 740), const Size(411, 891)]) {
    for (final scale in [1.0, 1.3, 1.6]) {
      testWidgets('aucun débordement, écran $size, texte x$scale', (t) async {
        await t.runAsync(() async {
          await font('Rounded', [
            'assets/fonts/MPLUSRounded1c-Medium.ttf',
            'assets/fonts/MPLUSRounded1c-Bold.ttf',
            'assets/fonts/MPLUSRounded1c-ExtraBold.ttf',
          ]);
          await font('Dela', ['assets/fonts/DelaGothicOne-Regular.ttf']);
        });
        await t.binding.setSurfaceSize(size);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final vocab = VocabDeck();
        for (final (w, r) in [('食べる', 'たべる'), ('日本', 'にほん'), ('先生', 'せんせい'), ('一生懸命', 'いっしょうけんめい')]) {
          vocab.add(word: w, reading: r, meanings: ['x'], lang: 'fr', sentence: '', now: DateTime.now().toUtc());
        }
        final deck = Deck()..maybeIntroduceNewRow(DateTime.now().toUtc());
        final lib = Library();
        lib.add('Shingeki no Kyojin édition colossale', volume: 12, now: DateTime.now().toUtc()).pages.addAll([
          'a',
          'b',
        ]);
        lib.mangas.first.lastPage = 1;
        lib.add('ワンピース', volume: 104, now: DateTime.now().toUtc());
        final folder = lib.addFolder('Shingeki no Kyojin édition colossale');
        lib.add(folder.name, volume: 13, now: DateTime.now().toUtc()).folderId = folder.id;
        final data = AppData(
          deck: deck,
          vocab: vocab,
          library: lib,
          prefs: AppPrefs(pseudo: 'Romain Langlois-Dupont'),
        );
        await t.pumpWidget(MangaApp(data: data));
        await t.pumpAndSettle();
        for (final i in ['Révision', 'Cours', 'Profil', 'Bibliothèque']) {
          await t.tap(find.byTooltip(i), warnIfMissed: false);
          await t.pumpAndSettle();
        }
        // Écrans du 22 déc soir : tutoriel, fête, collection, fiche, badges.
        final nav = t.state<NavigatorState>(find.byType(Navigator).first);
        data.course.done.addAll([for (var i = 0; i < 10; i++) i]);
        for (final screen in <Widget>[
          const TutorialScreen(),
          CelebrationScreen(news: News(streak: 128, badges: allBadges), data: data),
          CelebrationScreen(news: News(badges: allBadges), data: data),
          CelebrationScreen(news: News(badges: allBadges.take(1).toList()), data: data),
          CollectionScreen(data: data),
          CollectionScreen(data: data, words: true),
          KanjiScreen(data: data, kanji: '日'),
          BadgesScreen(data: data),
        ]) {
          nav.push(MaterialPageRoute<void>(builder: (_) => screen));
          await t.pumpAndSettle();
          nav.pop();
          await t.pumpAndSettle();
          if (find.byType(CelebrationScreen).evaluate().isNotEmpty) nav.pop();
          await t.pumpAndSettle();
        }
        // Dossier, historique, puis choix de l'avatar.
        // La grille est sous l'écran quand le texte est très agrandi.
        final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
        await t.scrollUntilVisible(find.byType(FolderTile), 150, scrollable: page);
        await t.ensureVisible(find.textContaining('1 tome').first);
        await t.pumpAndSettle();
        await t.tap(find.textContaining('1 tome').first, warnIfMissed: false);
        await t.pumpAndSettle();
        expect(find.text('Tome 13'), findsOneWidget);
        await t.tap(find.byTooltip('Retour'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Révision'), warnIfMissed: false);
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Historique'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Retour'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Profil'), warnIfMissed: false);
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Choisir un avatar'));
        await t.pumpAndSettle();
        await t.tapAt(const Offset(180, 30));
        await t.pumpAndSettle();
        // Les réglages ne sont plus que sur le Profil.
        await t.tap(find.byTooltip('Profil'), warnIfMissed: false);
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Réglages').first);
        await t.pumpAndSettle();
        await t.pumpWidget(
          MaterialApp(
            theme: buildTheme(Brightness.light),
            home: Scaffold(
              body: Column(
                children: [
                  const Spacer(),
                  SizedBox(
                    height: size.height * 0.55,
                    child: BubblePanel(
                      reading: Reading.fromJson(sample),
                      error: null,
                      loading: false,
                      furigana: true,
                      translation: Future.value(
                          'Hé, toi là-bas ! Tu crois vraiment que tu vas t’en tirer comme ça, '
                          'après tout ce que tu as fait au village ?'),
                      showTranslation: true,
                      known: const {},
                      number: 2,
                      total: 15,
                      onWord: (_) {},
                      onAddWords: (_) {},
                      onEdit: () {},
                      onClose: () {},
                      onPrevious: () {},
                      onNext: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        // La fiche défile d'un bloc : on descend jusqu'aux pastilles d'onglets.
        await t.scrollUntilVisible(find.text('Grammaire'), 80);
        await t.tap(find.textContaining('Kanji'));
        await t.pumpAndSettle();
        await t.tap(find.text('Grammaire'));
        await t.pumpAndSettle();
      });
    }
  }
}
