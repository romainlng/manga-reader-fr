// Mise en page sur petits et grands écrans, avec le texte agrandi dans les
// réglages du téléphone (x1,3 et x1,6, fréquent sur Samsung) : aucun écran ne
// doit déborder (bandes jaunes et noires en mode debug). Les vraies polices
// sont chargées, pour mesurer le texte comme sur le téléphone.

import 'dart:io';

import 'package:flutter/services.dart';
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
        final data = AppData(
          deck: deck,
          vocab: vocab,
          library: lib,
          prefs: AppPrefs(pseudo: 'Romain Langlois-Dupont'),
        );
        await t.pumpWidget(MangaApp(data: data));
        await t.pumpAndSettle();
        for (final i in ['Révision', 'Cours', 'Profil', 'Bibliothèque']) {
          await t.tap(find.text(i).last, warnIfMissed: false);
          await t.pumpAndSettle();
        }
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
                    height: size.height * 0.46,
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
                      bottom: Row(
                        children: [
                          const SquareIconButton(icon: Icons.arrow_back, tooltip: 'x', onPressed: null),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CartoonButton(label: 'Bulle suivante →', onPressed: () {}),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.textContaining('Kanji'));
        await t.pumpAndSettle();
        await t.tap(find.text('Grammaire'));
        await t.pumpAndSettle();
      });
    }
  }
}
