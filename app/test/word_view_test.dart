// Test d'affichage : la phrase découpée, puis la fiche d'un mot.

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/reading.dart';
import 'package:kana_app/word_view.dart';
import 'package:material_ui/material_ui.dart';

import 'reading_test.dart' show sample;

void main() {
  testWidgets('la phrase affiche les mots et leur lecture ; un appui ouvre le mot',
      (tester) async {
    final reading = Reading.fromJson(sample);
    Word? tapped;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SentenceView(words: reading.words, onTap: (w) => tapped = w)),
    ));
    expect(find.text('食べられなかった'), findsOneWidget);
    expect(find.text('たべられなかった'), findsOneWidget);
    await tester.tap(find.text('食べられなかった'));
    expect(tapped!.base, '食べる');
  });

  testWidgets('la fiche montre sens et auxiliaires, et le bouton Ajouter', (tester) async {
    final word = Reading.fromJson(sample).words.first;
    var added = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: WordSheet(word: word, alreadyAdded: false, onAdd: () => added = true),
      ),
    ));
    expect(find.text('1. manger'), findsOneWidget);
    expect(find.textContaining('négation'), findsOneWidget);
    await tester.tap(find.text('Ajouter à mes révisions'));
    expect(added, isTrue);
  });

  testWidgets('la fiche signale une définition rédigée par une IA', (tester) async {
    Word word(String source) => Word(
          surface: '先生', reading: 'せんせい', base: '先生', pos: 'nom', aux: const [],
          entries: [
            DictEntry(kanji: const ['先生'], kana: const ['せんせい'], common: true, lang: 'fr', senses: [
              Sense(glosses: const ['professeur, maître'], pos: const [], source: source),
            ]),
          ],
        );
    for (final (source, shown) in [('yonde', findsOneWidget), ('jibiki', findsNothing)]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: WordSheet(word: word(source), alreadyAdded: false, onAdd: null)),
      ));
      expect(find.text('Traduction rédigée par une IA'), shown);
    }
  });
}
