// Catalogue : lecture des fichiers, les trois écritures, écrans.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/catalog/catalog.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/screens/catalog_screen.dart';
import 'package:kana_app/screens/story_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens_test.dart' show emptyData;

String text(List<(String, String?)> parts) => parts.map((p) => p.$1).join();

void main() {
  group('fichiers du catalogue', () {
    final catalog = Catalog.fromJson(
      jsonDecode(File('assets/catalog/catalog.json').readAsStringSync()) as Map<String, dynamic>,
    );

    test('chaque histoire listée a son fichier, lisible', () {
      expect(catalog.stories, isNotEmpty);
      for (final s in catalog.stories) {
        final story = Story.fromJson(
          jsonDecode(File('assets/catalog/stories/${s.id}.json').readAsStringSync()) as Map<String, dynamic>,
        );
        expect(story.title, s.title);
        expect(story.paragraphs, isNotEmpty, reason: s.id);
      }
    });

    test('niveaux et licences renseignés', () {
      for (final s in catalog.stories) {
        expect(s.level, isNot(Level.avance), reason: 'catalogue réservé aux débutants : ${s.id}');
        expect(s.license, isNotEmpty);
        expect(s.credit, isNotEmpty);
      }
    });
  });

  group('écritures', () {
    test('80 kanji de 1re année, sans doublon', () {
      expect(grade1Kanji.runes.toSet().length, 80);
    });

    test('furigana seulement au-dessus des kanji', () {
      expect(splitFurigana('食べました', 'たべました'), [('食', 'た'), ('べました', null)]);
      expect(splitFurigana('お母さん', 'おかあさん'), [('お', null), ('母', 'かあ'), ('さん', null)]);
      expect(splitFurigana('パン屋', 'パンや'), [('パン', null), ('屋', 'や')]);
      expect(splitFurigana('今日', 'きょう'), [('今日', 'きょう')]);
    });

    test('kana : la lecture remplace le mot', () {
      expect(text(displayToken(const Token('雨', 'あめ'), Script.kana)), 'あめ');
      expect(text(displayToken(const Token('ミケ'), Script.kana)), 'ミケ');
    });

    test('kanji 1re année : 雨 et 大 restent, 鳥 passe en kana', () {
      expect(displayToken(const Token('雨', 'あめ'), Script.kanji1), [('雨', 'あめ')]);
      expect(text(displayToken(const Token('大きい', 'おおきい'), Script.kanji1)), '大きい');
      expect(displayToken(const Token('鳥', 'とり'), Script.kanji1), [('とり', null)]);
      // Un seul kanji hors liste suffit : 先生 (先 et 生 sont de 1re année) reste, 学校 aussi, 家族 non.
      expect(text(displayToken(const Token('先生', 'せんせい'), Script.kanji1)), '先生');
      expect(text(displayToken(const Token('家族', 'かぞく'), Script.kanji1)), 'かぞく');
    });

    test('Mes 漢字 : seulement les kanji appris, mot entier ou rien', () {
      const learned = {'雨', '大', '先'};
      expect(displayToken(const Token('雨', 'あめ'), Script.mine, learned: learned), [('雨', 'あめ')]);
      expect(text(displayToken(const Token('大きい', 'おおきい'), Script.mine, learned: learned)), '大きい');
      // 先 appris mais pas 生 : tout le mot passe en kana.
      expect(text(displayToken(const Token('先生', 'せんせい'), Script.mine, learned: learned)), 'せんせい');
      // Rien d'appris : comme « tout en kana ».
      expect(text(displayToken(const Token('雨', 'あめ'), Script.mine)), 'あめ');
    });

    test('storyKanji : les kanji d’une histoire, sans doublon', () {
      const story = Story(id: 'x', title: 't', paragraphs: [
        [
          [Token('雨', 'あめ'), Token('が'), Token('雨', 'あめ')],
          [Token('大きい', 'おおきい'), Token('パン屋', 'パンや')],
        ],
      ]);
      expect(storyKanji(story), {'雨', '大', '屋'});
    });

    test('original : tout reste', () {
      expect(text(displayToken(const Token('鳥', 'とり'), Script.original)), '鳥');
    });
  });

  group('écrans', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    // Les fichiers de l'appli se lisent hors du temps simulé des tests : on les
    // charge une fois pour de vrai (rootBundle les garde ensuite en cache).
    Future<void> warmUp(WidgetTester tester) => tester.runAsync(() async {
          await loadCatalog();
          await loadStory('mike');
        });

    testWidgets('Bibliothèque -> Catalogue -> histoire en kana puis en original', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await warmUp(tester);
      await tester.pumpWidget(MangaApp(data: emptyData()));
      await tester.tap(find.byTooltip('Catalogue gratuit'));
      await tester.pumpAndSettle();
      expect(find.text('Catalogue'), findsOneWidget);
      expect(find.text('ミケの一日'), findsOneWidget);

      await tester.tap(find.text('ミケの一日'));
      await tester.pumpAndSettle();
      // Débutant : s'ouvre tout en kana. 朝 (あさ) n'apparaît pas encore.
      expect(find.text('あさ'), findsWidgets);
      expect(find.text('朝'), findsNothing);
      await tester.tap(find.text('原文'));
      await tester.pumpAndSettle();
      expect(find.text('朝'), findsWidgets);
    });

    testWidgets('un seul niveau : pas de filtre ; plus de BD retirées le 22 déc', (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await warmUp(tester);
      await tester.pumpWidget(MangaApp(data: emptyData()));
      await tester.tap(find.byTooltip('Catalogue gratuit'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('Global Storybooks'), findsWidgets); // albums audio, à venir
      expect(find.textContaining('Pepper'), findsNothing);
      expect(find.textContaining('Blackjack'), findsNothing);
    });
  });
}
