// Deuxième série de retours du 22 déc : badges et kanji dans l'ordre, fêtes,
// tutoriel, cartes du jour en deux cases, collection et fiche d'un kanji.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/achievements.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/course/kanji_lessons.dart';
import 'package:kana_app/course/kanji_notes.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/screens/kanji_screen.dart';
import 'package:kana_app/screens/tutorial_screen.dart';
import 'package:kana_app/sounds.dart';
import 'package:kana_app/ui/celebration.dart';
import 'package:kana_app/ui/intro.dart';
import 'package:kana_app/ui/kanji_stamp.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:kana_app/vocab_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'comfort_test.dart' show FakePlayer;
import 'screens_test.dart' show emptyData;

VocabWord addWord(AppData d, String word, String reading, {String sentence = ''}) => d.vocab.add(
  word: word,
  reading: reading,
  meanings: ['sens de $word'],
  lang: 'fr',
  sentence: sentence,
  now: DateTime.now().toUtc(),
)!;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> phone(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  group('Achievements', () {
    final now = DateTime.now();

    test('la première comparaison note ce qui est acquis sans le fêter', () {
      final d = emptyData()..course.done.add(0);
      expect(d.achievements.sync(d, now).isEmpty, isTrue);
      expect(d.achievements.badges, ['kanji_8']);
    });

    test('ensuite, chaque badge et chaque jour de série sont fêtés une fois', () {
      final d = emptyData();
      d.achievements.sync(d, now);
      final w = addWord(d, '山', 'やま');
      d.vocab.review(w, true, now.toUtc());
      d.course.done.add(0);
      final news = d.achievements.sync(d, now);
      expect(news.streak, 1);
      expect(news.badges.map((b) => b.id), contains('kanji_8'));
      expect(d.achievements.sync(d, now).isEmpty, isTrue);
    });

    test('un badge gagné le reste, même si on retire les mots', () {
      final d = emptyData();
      final words = [for (var i = 0; i < 10; i++) addWord(d, 'ことば$i', 'ことば$i')];
      d.achievements.sync(d, now);
      for (final w in words) {
        d.vocab.remove(w.id);
      }
      expect(d.earnedBadges.map((b) => b.id), ['words_10']);
    });

    test('kanji et badges : du plus récent au plus ancien, gardés en JSON', () {
      final d = emptyData();
      addWord(d, '山川', 'やまかわ');
      d.achievements.sync(d, now);
      addWord(d, '森', 'もり');
      expect(d.recentKanji, ['森', '川', '山']); // avant même la comparaison
      d.course.done.add(0);
      d.achievements.sync(d, now);
      final copy = Achievements.fromJson(jsonDecode(jsonEncode(d.achievements.toJson())) as Map<String, dynamic>);
      expect(copy.kanji, d.achievements.kanji);
      expect(copy.badges, d.achievements.badges);
      expect(copy.started, isTrue);
      expect(d.recentKanji.length, d.knownKanjiSet.length);
    });
  });

  test('modes d’emploi : les 80 kanji du cours, avec des mots qui les contiennent', () {
    final course = [
      for (final l in kanjiLessons)
        for (final k in l.kanji) k.kanji,
    ];
    expect(kanjiNotes.keys, course);
    for (final MapEntry(key: k, value: note) in kanjiNotes.entries) {
      expect(note.usage, isNotEmpty);
      expect(note.words.length, 2, reason: k);
      for (final (word, reading, _) in note.words) {
        expect(word, contains(k));
        expect(RegExp(r'^[ぁ-ゖー]+$').hasMatch(reading), isTrue, reason: reading);
      }
    }
  });

  test('mode d’emploi déduit d’un mot', () {
    final d = emptyData();
    expect(usageFromWord('食', addWord(d, '食べる', 'たべる')), contains('kun'));
    expect(usageFromWord('食', addWord(d, '食事', 'しょくじ')), contains('(on)'));
    expect(usageFromWord('猫', addWord(d, '猫', 'ねこ')), contains('tout seul'));
  });

  test('cartes du jour : lectures d’un côté, cours de l’autre', () {
    final d = emptyData();
    final now = DateTime.now();
    final manga = addWord(d, '猫', 'ねこ', sentence: '猫だ！');
    addWord(d, '山', 'やま');
    d.deck.introduceNextRow(now.toUtc());
    final later = DateTime.now();
    expect(d.readingCards(later), (due: 1, done: 0));
    expect(d.courseCards(later), (due: 6, done: 0));
    d.vocab.review(manga, true, later.toUtc());
    expect(d.readingCards(later), (due: 0, done: 1));
    expect(d.courseCards(later).done, 0);
  });

  testWidgets('première ouverture : le tutoriel, une seule fois', (t) async {
    await phone(t);
    final d = emptyData()..prefs.tutorialSeen = false;
    await t.pumpWidget(MangaApp(data: d));
    await t.pumpAndSettle();
    expect(find.byType(TutorialScreen), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('C’est parti !'));
    await t.pumpAndSettle();
    expect(find.byType(TutorialScreen), findsNothing);
    expect((await AppPrefs.load()).tutorialSeen, isTrue);
  });

  testWidgets('mise à jour d’une appli déjà utilisée : pas de tutoriel', (t) async {
    SharedPreferences.setMockInitialValues({'vocab_v1': '{}'});
    expect((await AppPrefs.load()).tutorialSeen, isTrue);
    SharedPreferences.setMockInitialValues({'deck_v1': '{}'}); // écrit dès le 1er lancement
    expect((await AppPrefs.load()).tutorialSeen, isFalse);
  });

  testWidgets('ouverture : le logo se dessine, puis l’accueil ; un toucher passe', (t) async {
    await phone(t);
    final d = emptyData()..prefs.tutorialSeen = false;
    await t.pumpWidget(MangaApp(data: d, intro: true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(Intro), findsOneWidget);
    expect(find.byType(TutorialScreen), findsNothing); // attend la fin du logo
    await t.tapAt(const Offset(200, 400));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(find.byType(Intro), findsNothing);
    expect(find.byType(TutorialScreen), findsOneWidget);
  });

  testWidgets('ouverture : rien si les animations du téléphone sont coupées', (t) async {
    await phone(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(MangaApp(data: emptyData(), intro: true));
    await t.pump();
    await t.pump();
    expect(find.byType(Intro), findsNothing);
  });

  testWidgets('ouverture : « yonde » se joue avec le logo, se tait si on passe ou si on le coupe', (t) async {
    final player = sounds.player = FakePlayer();
    addTearDown(() => sounds.player = null);
    await t.pumpWidget(MaterialApp(home: Intro(onDone: () {})));
    await t.pump();
    expect(player.played, [Sfx.intro]);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byType(Intro));
    expect(player.stopped, [Sfx.intro]);
    await t.pumpAndSettle();

    player.played.clear();
    await t.pumpWidget(MaterialApp(home: Intro(key: UniqueKey(), sound: false, onDone: () {})));
    await t.pumpAndSettle();
    expect(player.played, isEmpty);
  });

  group('fête', () {
    late FakePlayer player;
    setUp(() => sounds.player = player = FakePlayer());
    tearDown(() => sounds.player = null);

    Future<AppData> reviewOne(WidgetTester t, {bool celebrations = true}) async {
      await phone(t);
      final d = emptyData()..prefs.celebrations = celebrations;
      await t.pumpWidget(MangaApp(data: d));
      await t.pumpAndSettle();
      for (var i = 0; i < 9; i++) {
        final w = addWord(d, 'ことば$i', 'ことば$i', sentence: 'x');
        d.vocab.cards[w.id]!.due = DateTime.utc(2100);
      }
      addWord(d, '猫', 'ねこ', sentence: '猫だ！');
      await t.tap(find.byTooltip('Révision'));
      await t.pumpAndSettle();
      await t.tap(find.text('Réviser · 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('Passer le tracé'));
      await t.pumpAndSettle();
      await t.tap(find.text('Suivant'));
      await t.pumpAndSettle();
      expect(find.byType(CelebrationScreen), findsNothing); // jamais pendant la révision
      await t.tap(find.text('Terminer'));
      await t.pumpAndSettle();
      return d;
    }

    testWidgets('au retour de la révision : la série, puis le badge', (t) async {
      await reviewOne(t);
      expect(find.textContaining('ta série commence'), findsOneWidget);
      await t.tapAt(const Offset(200, 100)); // n'importe où
      await t.pumpAndSettle();
      expect(find.text('Nouveau badge !'), findsOneWidget);
      expect(find.text('10 mots'), findsOneWidget);
      await t.tap(find.text('Continuer'));
      await t.pumpAndSettle();
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(player.played.where((s) => s == Sfx.streak || s == Sfx.badge), [Sfx.streak, Sfx.badge]);
      expect(find.text('Cartes du jour'), findsOneWidget);
    });

    testWidgets('désactivée dans les réglages : le badge est noté sans écran', (t) async {
      final d = await reviewOne(t, celebrations: false);
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(d.achievements.badges, ['words_10']);
    });
  });

  testWidgets('case Cours : les mots des leçons, puis les kana', (t) async {
    await phone(t);
    final d = emptyData();
    addWord(d, '山', 'やま');
    d.deck.introduceNextRow(DateTime.now().toUtc());
    await t.pumpWidget(MangaApp(data: d));
    await t.tap(find.byTooltip('Révision'));
    await t.pumpAndSettle();
    await t.tap(find.text('Réviser · 6'));
    await t.pumpAndSettle();
    expect(find.byType(VocabScreen), findsOneWidget);
    await t.tap(find.text('Passer le tracé'));
    await t.pumpAndSettle();
    await t.tap(find.text('Suivant'));
    await t.pumpAndSettle();
    await t.tap(find.text('Continuer avec les kana'));
    await t.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);
    expect(find.text('Kana · nouveau'), findsOneWidget);
  });

  testWidgets('collection : tous les kanji, leur fiche, les cartes, retirer un mot', (t) async {
    await phone(t);
    final d = emptyData();
    addWord(d, '山', 'やま');
    addWord(d, '食べる', 'たべる', sentence: 'ご飯を食べる');
    await t.pumpWidget(MangaApp(data: d));
    await t.tap(find.byTooltip('Révision'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Tout voir →'));
    await t.tap(find.text('Tout voir →'));
    await t.pumpAndSettle();
    expect(find.byType(KanjiStamp), findsNWidgets(2));
    expect(find.text('montagne'), findsOneWidget);

    await t.tap(find.text('montagne'));
    await t.pumpAndSettle();
    expect(find.text('Comment l’utiliser'), findsOneWidget);
    expect(find.textContaining('le mont Fuji'), findsWidgets);
    await t.tap(find.byTooltip('Retour'));
    await t.pumpAndSettle();

    await t.tap(find.text('Mots · 2'));
    await t.pumpAndSettle();
    await t.tap(find.text('食べる'));
    await t.pumpAndSettle();
    expect(find.text('« ご飯を食べる »'), findsOneWidget);
    await t.tap(find.text('Retirer'));
    await t.pumpAndSettle();
    expect(find.text('Mots · 1'), findsOneWidget);
    expect(d.vocab.words.values.single.word, '山');
  });

  testWidgets('profil : 6 badges, et la liste complète à part', (t) async {
    await phone(t);
    final d = emptyData()..course.done.add(0);
    await t.pumpWidget(MangaApp(data: d));
    await t.tap(find.byTooltip('Profil'));
    await t.pumpAndSettle();
    expect(find.byType(KanjiStamp, skipOffstage: false), findsNothing); // dans Révision
    await t.scrollUntilVisible(find.textContaining('Badges · 1 / 39'), 200, scrollable: find.byType(Scrollable).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Tout voir →').last);
    await t.pumpAndSettle();
    expect(find.text('Lecture'), findsOneWidget);
    expect(find.text('Premier manga'), findsOneWidget);
  });
}
