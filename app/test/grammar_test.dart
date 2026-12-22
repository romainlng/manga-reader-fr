// Cours de grammaire : cohérence du contenu (palier 1), mots pris dans la
// liste JLPT N5/N4, histoire du palier lisible à 98 %, et une unité de bout
// en bout à l'écran.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/course/grammar.dart';
import 'package:kana_app/course/grammar_units.dart';
import 'package:kana_app/course/romaji.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/course_screen.dart';
import 'package:kana_app/screens/grammar_unit_screen.dart';
import 'package:kana_app/speech.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Voix muette pour les tests : retient ce qu'on lui a demandé de lire.
class FakeSpeech implements Speech {
  final said = <String>[];
  @override
  Future<bool> available() async => true;
  @override
  Future<void> say(String jp) async => said.add(jp);
}

/// Mots du palier 1 absents des listes JLPT telles quelles, et pourquoi.
const notInJlptList = {
  'にほんじん': 'pays + じん (personne de…)',
  'フランスじん': 'pays + じん',
  'アメリカじん': 'pays + じん',
  'かいしゃいん': 'かいしゃ (entreprise, N5) + いん (membre)',
  'はじめまして': 'formule de politesse',
  'よろしく おねがいします': 'formule de politesse',
  'すみません': 'formule de politesse',
  'よん': 'autre lecture de 四 (し dans la liste)',
  'なんさい': 'なん + さい',
  'あります': 'forme polie de ある',
  'います': 'forme polie de いる',
  'すし': 'hors liste JLPT, mais très courant',
  'なんじ': 'なん + じ (heure)',
  'べんきょうします': 'べんきょう + します (勉強(する) dans la liste)',
  'ゲーム': 'emprunt à l’anglais, très courant',
  'カラオケ': 'emprunt, très courant',
  'なにも': 'なに + も',
  'いっしょに': 'いっしょ (一緒) + に',
  'いいですね': 'いい + です + ね',
  'にほん': 'nom de pays',
  'あるいて': 'あるく (歩く) en forme て',
  'ひとりで': 'ひとり (一人) + で',
  'なんで': 'なん + で',
  'にほんご': 'にほん + ご (langue)',
  'りんご': 'N5 (林檎), écrit en kana dans la liste',
  'ラーメン': 'emprunt, très courant',
  'ううん': 'うん (oui) au négatif, familier',
  'おれ': 'pronom familier des mangas (俺)',
  'ねえ': 'interjection (ね allongé)',
  'もういちど': 'もう + いちど (一度)',
  'ゆっくり': 'N4 (ゆっくり(と))',
  'けっこん': 'N4 (結婚(する))',
  'そうじ': 'N5 (掃除(する))',
  'さんぽ': 'N5 (散歩(する))',
  'はやく': 'はやい en adverbe',
  'ゆうれい': 'hors liste JLPT, très courant dans les mangas',
  'ありがとう': 'formule (N5 : ありがとう ございます)',
  'うんてん': 'N4 (運転(する))',
  'よし': 'interjection',
  'メール': 'emprunt, très courant',
  'やばい': 'familier, très courant dans les mangas',
  'まじ': 'familier, très courant dans les mangas',
  'ほんと': 'ほんとう raccourci',
  'じゃん': 'じゃない raccourci (familier)',
  // Mini-cours des onomatopées : hors listes JLPT, partout dans les mangas.
  'ドキドキ': 'onomatopée', 'ワクワク': 'onomatopée', 'ニコニコ': 'onomatopée', 'イライラ': 'onomatopée',
  'ペラペラ': 'onomatopée', 'ゴロゴロ': 'onomatopée', 'ザーザー': 'onomatopée', 'シーン': 'onomatopée',
};

/// Petits mots de grammaire et noms des personnages, connus sans être des
/// « mots de l'unité ».
const grammarWords = {'は', 'が', 'も', 'の', 'に', 'か', 'を', 'で', 'へ', 'と', 'ね', 'です', 'この', 'な', 'レオ', 'ユキ'};

/// Formes enseignées dans les remarques, et morceaux de formules apprises
/// d'un bloc (よろしく お ねがい します).
const taughtForms = {
  'ありません', 'いません', 'お', 'ねがい', 'します', 'いい', 'いっしょ',
  'いち', 'なな', 'はち', 'きゅう', // unité 4, remarque
  'よじ', 'しちじ', 'くじ', // unité 10, lectures spéciales
  'ひゃく', 'びゃく', 'せん', // unité 21, remarque
  'じゃない', 'じゃなかった', 'よかった', // unité 17
};

/// Adjectifs au passé (unité 17) : たのしかったです -> たのしい.
const adjectiveEndings = {'くなかったです': 'い', 'かったです': 'い', 'かった': 'い', 'そうな': 'い', 'そう': 'い'};

/// Terminaisons enseignées : un verbe conjugué est connu si sa forme en ます
/// l'est (たべました -> たべます).
const verbEndings = ['ませんでした', 'ました', 'ませんか', 'ません', 'ましょう', 'たくないです', 'たいです', 'たい'];

/// Formes de dictionnaire possibles d'un verbe en ます (la liste JLPT donne
/// たべる, pas たべます) : たべます -> たべる ; のみます -> のむ ;
/// べんきょうします -> べんきょう, べんきょうする ; きます -> くる.
List<String> dictionaryForms(String masu) {
  if (!masu.endsWith('ます')) return const [];
  final stem = masu.substring(0, masu.length - 2);
  if (stem.isEmpty) return const [];
  const iToU = {'き': 'く', 'ぎ': 'ぐ', 'し': 'す', 'ち': 'つ', 'に': 'ぬ', 'び': 'ぶ', 'み': 'む', 'い': 'う', 'り': 'る'};
  final last = stem.substring(stem.length - 1), head = stem.substring(0, stem.length - 1);
  return [
    '$stemる',
    if (iToU.containsKey(last)) '$head${iToU[last]}',
    if (stem.endsWith('し')) ...[head, '$headする'],
    if (stem == 'き') 'くる',
  ];
}

/// Formes d'un verbe donné en forme du dictionnaire (unités 25 à 32) :
/// たべる -> たべない, たべた, たべて, たべている… Les verbes du groupe 1 qui
/// finissent en る sont listés à part (はいる, かえる, しる…).
const _godanRu = {'はいる', 'かえる', 'しる', 'はしる', 'とる', 'すわる', 'おわる', 'ふる', 'のぼる', 'わかる', 'ある', 'つくる'};
Set<String> plainForms(String dict) {
  final forms = <String>{dict};
  if (dict.length < 2) return forms;
  void add(String stem, String nai, String ta, String te) {
    final n = nai.substring(0, nai.length - 2); // たべ(ない)
    forms.addAll([
      nai, '$nなかった', ta, te, '$teいる', '$teる', '$teいた', '$teいます', '$teも', '$teは', '$stemます', '$naiで', //
      '$taり', '$stemそう', '$nなければ', '$nなければならない', '$nなければならなかった', '$nなくても', '$nなきゃ', // palier 5
      '$taら', '$teた', '$teあげる', '$teくれる', '$teもらう', '$teくれて', // palier 6
    ]);
    // たべて しまう -> たべちゃう ; のんで しまう -> のんじゃう.
    final cha = '${te.substring(0, te.length - 1)}${te.endsWith('で') ? 'じゃ' : 'ちゃ'}';
    forms.addAll(['$chaう', '$chaった', '$chaって']);
  }

  if (dict.endsWith('する')) {
    final h = dict.substring(0, dict.length - 2);
    add('$hし', '$hしない', '$hした', '$hして');
    forms.addAll(['$hしよう', '$hすれば', '$hされる', '$hできる']);
  } else if (dict == 'くる') {
    add('き', 'こない', 'きた', 'きて');
    forms.addAll(['こよう', 'くれば', 'こられる', 'これる']);
  } else if (dict.endsWith('る') && !_godanRu.contains(dict) && 'いきぎしじちぢにひびぴみりえけげせぜてでねへべぺめれ'.contains(dict[dict.length - 2])) {
    final st = dict.substring(0, dict.length - 1);
    add(st, '$stない', '$stた', '$stて');
    forms.addAll(['$stられる', '$stれる', '$stよう', '$stれば', '$stられた']); // palier 6
  } else {
    final h = dict.substring(0, dict.length - 1), u = dict[dict.length - 1];
    const toA = {'う': 'わ', 'く': 'か', 'ぐ': 'が', 'す': 'さ', 'つ': 'た', 'ぬ': 'な', 'ぶ': 'ば', 'む': 'ま', 'る': 'ら'};
    const toI = {'う': 'い', 'く': 'き', 'ぐ': 'ぎ', 'す': 'し', 'つ': 'ち', 'ぬ': 'に', 'ぶ': 'び', 'む': 'み', 'る': 'り'};
    const ta = {'う': 'った', 'つ': 'った', 'る': 'った', 'む': 'んだ', 'ぶ': 'んだ', 'ぬ': 'んだ', 'く': 'いた', 'ぐ': 'いだ', 'す': 'した'};
    if (!toA.containsKey(u)) return forms;
    final past = dict == 'いく' ? 'いった' : '$h${ta[u]}';
    final nai = dict == 'ある' ? 'ない' : '$h${toA[u]}ない';
    add('$h${toI[u]}', nai, past, '${past.substring(0, past.length - 1)}${past.endsWith('だ') ? 'で' : 'て'}');
    const toE = {'う': 'え', 'く': 'け', 'ぐ': 'げ', 'す': 'せ', 'つ': 'て', 'ぬ': 'ね', 'ぶ': 'べ', 'む': 'め', 'る': 'れ'};
    const toO = {'う': 'お', 'く': 'こ', 'ぐ': 'ご', 'す': 'そ', 'つ': 'と', 'ぬ': 'の', 'ぶ': 'ぼ', 'む': 'も', 'る': 'ろ'};
    final a = nai.substring(0, nai.length - 2);
    forms.addAll(['$h${toE[u]}る', '$h${toE[u]}ば', '$h${toO[u]}う', '$aれる', '$aれた']); // palier 6
  }
  return forms;
}

void main() {
  test('paliers écrits : 8 unités chacun, numérotées à la suite, 8 mots au plus', () {
    final written = paliers.where((p) => p.available).toList();
    expect(written.length, greaterThanOrEqualTo(2));
    for (final p in written) {
      final first = (p.number - 1) * 8 + 1;
      expect(p.units.map((u) => u.number), [for (var i = 0; i < 8; i++) first + i], reason: 'palier ${p.number}');
      expect(p.storyId, 'palier${p.number}');
    }
    for (final u in [...allUnits, ...miniCourses]) {
      expect(u.words.length, lessThanOrEqualTo(8), reason: 'unité ${u.number}');
      expect(u.scene.length, inInclusiveRange(3, 5), reason: 'unité ${u.number}');
      expect(u.exercises.length, inInclusiveRange(8, 12), reason: 'unité ${u.number}');
      // Les façons de s'exercer sont toutes présentes.
      expect(u.exercises.whereType<OrderExercise>(), isNotEmpty, reason: 'unité ${u.number}');
      expect(u.exercises.whereType<WriteExercise>(), isNotEmpty, reason: 'unité ${u.number}');
      expect(u.exercises.whereType<ChoiceExercise>().where((e) => e.mode == ChoiceMode.listen), isNotEmpty, reason: 'unité ${u.number}');
    }
    expect(paliers.length, 6);
    expect(miniCourses.every((m) => m.isMini), isTrue);
    expect(allUnits.any((u) => u.isMini), isFalse);
  });

  test('exercices bien formés', () {
    final kanaOnly = RegExp(r'^[\u3040-\u30ff ー〜、。]+$');
    for (final u in [...allUnits, ...miniCourses]) {
      for (final e in u.exercises) {
        switch (e) {
          case ChoiceExercise():
            expect(e.choices.toSet().length, e.choices.length, reason: 'choix en double, unité ${u.number}');
            expect(e.choices.length, inInclusiveRange(2, 4));
            if (e.mode != ChoiceMode.choose) expect(e.jp, isNotEmpty);
          case OrderExercise():
            expect(e.tiles.length, greaterThanOrEqualTo(3));
            for (final x in e.extra) {
              expect(e.tiles, isNot(contains(x)), reason: 'tuile piège identique à une vraie, unité ${u.number}');
            }
          case WriteExercise():
            for (final a in e.answers) {
              expect(kanaOnly.hasMatch(a), isTrue, reason: '« $a » doit être en kana (unité ${u.number})');
            }
        }
        expect(e.explanation, isNotEmpty);
      }
    }
  });

  test('chaque réponse à écrire peut se taper en romaji', () {
    // Une réponse en kana relue en romaji puis reconvertie doit être acceptée.
    expect(answerMatch('watashiha furansujindesu', ['わたしは フランスじんです']), AnswerMatch.exact);
    expect(answerMatch('kireijanaidesu', ['きれいじゃないです']), AnswerMatch.exact);
    expect(answerMatch('toshokanha dokodesuka', ['としょかんは どこですか']), AnswerMatch.exact);
    expect(answerMatch('nijuunisaidesu', ['にじゅうにさいです']), AnswerMatch.exact);
  });

  test('les mots viennent des listes JLPT N5/N4 (course/vocab_n5n4.tsv)', () {
    final lines = File('../course/vocab_n5n4.tsv').readAsLinesSync().skip(1);
    final known = <String>{};
    for (final l in lines) {
      final cols = l.split('\t');
      for (final col in [cols[2], cols[3]]) {
        known.addAll(col.split(';').map((s) => s.trim()));
      }
    }
    expect(known.length, greaterThan(1300));
    for (final u in [...allUnits, ...miniCourses]) {
      for (final w in u.words) {
        if (w.kana.startsWith('〜')) continue;
        final ok = known.contains(w.kana) || dictionaryForms(w.kana).any(known.contains) || notInJlptList.containsKey(w.kana);
        expect(ok, isTrue, reason: '« ${w.kana} » (unité ${u.number}) absent de la liste');
      }
    }
  });

  for (final palier in paliers.where((p) => p.available)) {
    test('histoire du palier ${palier.number} : au moins 98 % de mots connus', () {
      final known = <String>{...grammarWords, ...taughtForms};
      for (final p in paliers.where((p) => p.number <= palier.number)) {
        for (final u in p.units) {
          for (final w in u.words) {
            known.addAll(w.kana.replaceAll('〜', '').split(' '));
            if (w.kana.endsWith('します')) known.add(w.kana.substring(0, w.kana.length - 3)); // べんきょう(します)
            // À partir du palier 4, les formes courtes des verbes déjà vus.
            if (palier.number >= 4) {
              for (final d in [w.kana, ...dictionaryForms(w.kana)]) {
                known.addAll(plainForms(d));
              }
            }
          }
        }
      }
      // Un mot est connu s'il s'écrit comme une suite de mots connus
      // (じゅう + ろく + さい), ou si c'est un verbe conjugué connu.
      bool isKnown(String r) {
        if (r.isEmpty) return true;
        for (final MapEntry(key: e, value: base) in adjectiveEndings.entries) {
          if (r.endsWith(e) && r.length > e.length && isKnown('${r.substring(0, r.length - e.length)}$base')) return true;
        }
        for (final e in verbEndings) {
          if (r.endsWith(e) && r.length > e.length && isKnown('${r.substring(0, r.length - e.length)}ます')) return true;
        }
        for (var n = r.length; n > 0; n--) {
          if (known.contains(r.substring(0, n)) && isKnown(r.substring(n))) return true;
        }
        return false;
      }

      final story = jsonDecode(File('assets/catalog/stories/${palier.storyId}.json').readAsStringSync()) as Map<String, dynamic>;
      var total = 0, ok = 0;
      final unknown = <String>[];
      for (final p in story['paragraphs'] as List) {
        for (final s in p as List) {
          for (final t in s as List) {
            final r = ((t as List).length > 1 ? t[1] : t[0]) as String;
            if (RegExp(r'^[「」『』。、！？…]+$').hasMatch(r)) continue;
            total++;
            if (isKnown(r)) {
              ok++;
            } else {
              unknown.add(r);
            }
          }
        }
      }
      final coverage = ok / total;
      // ignore: avoid_print
      print('Histoire du palier ${palier.number} : $ok / $total mots connus (${(coverage * 100).toStringAsFixed(1)} %), inconnus : $unknown');
      expect(coverage, greaterThanOrEqualTo(0.98));
    });
  }

  test('avancée : une unité s’ouvre après la précédente', () {
    final g = GrammarProgress();
    expect(g.isUnlocked(1), isTrue);
    expect(g.isUnlocked(2), isFalse);
    g.done.add(1);
    expect(g.isUnlocked(2), isTrue);
    expect(g.isPalierDone(paliers.first), isFalse);
    g.done.addAll([2, 3, 4, 5, 6, 7, 8]);
    expect(g.isPalierDone(paliers.first), isTrue);
    expect(g.isPalierDone(paliers[1]), isFalse); // pas encore écrit
    expect(GrammarProgress.fromJson(jsonDecode(jsonEncode(g.toJson())) as List).done, g.done);
  });

  group('écran', () {
    late FakeSpeech fake;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      fake = FakeSpeech();
      speech = fake;
    });

    testWidgets('onglet Cours : quatre parties, chacune avec sa case « Premiers pas »', (t) async {
      await t.binding.setSurfaceSize(const Size(411, 891));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final data = AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(body: CourseScreen(data: data)),
        ),
      );
      await t.pumpAndSettle();
      for (final (group, card, dialog) in [
        ('Grammaire', 'Premiers pas en grammaire', 'La grammaire, pas à pas'),
        ('Kanji', 'Premiers pas en kanji', 'Les kanji, pas à pas'),
        ('Mini-cours', 'C’est quoi, un mini-cours ?', 'Les mini-cours'),
      ]) {
        await t.scrollUntilVisible(find.text(group), 200);
        expect(find.text(group), findsOneWidget);
        await t.scrollUntilVisible(find.text(card), 200);
        await t.ensureVisible(find.text(card));
        await t.pumpAndSettle();
        await t.tap(find.text(card));
        await t.pumpAndSettle();
        expect(find.text(dialog), findsOneWidget);
        await t.tap(find.text('Compris !'));
        await t.pumpAndSettle();
      }
      // Le mini-cours des compteurs s'ouvre sans avoir fini d'unité.
      await t.scrollUntilVisible(find.text('Les compteurs'), 200);
      await t.ensureVisible(find.text('Les compteurs'));
      await t.pumpAndSettle();
      await t.tap(find.text('Les compteurs'));
      await t.pumpAndSettle();
      expect(find.text('Mini-cours · Les compteurs'), findsOneWidget);
    });

    testWidgets('unité 1 de bout en bout : mots, scène, règle, exercices, bilan', (t) async {
      await t.binding.setSurfaceSize(const Size(411, 891));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final data = AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());
      final unit = paliers.first.units.first;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: GrammarUnitScreen(data: data, unit: unit, random: math.Random(3)),
        ),
      );
      await t.pumpAndSettle();

      // 1. Les mots : toucher un mot le fait lire.
      await t.tap(find.text('がくせい'));
      expect(fake.said, contains('がくせい'));
      await t.tap(find.text('Voir la scène'));
      await t.pumpAndSettle();

      // 2. La scène : traduction cachée, montrée au toucher.
      expect(find.text('Enchanté. Je suis Léo.'), findsNothing);
      await t.tap(find.text('はじめまして。わたしは レオです。'));
      await t.pumpAndSettle();
      expect(find.text('Enchanté. Je suis Léo.'), findsOneWidget);
      await t.tap(find.text('Voir la règle'));
      await t.pumpAndSettle();

      // 3. La remarque.
      expect(find.textContaining('annonce le thème'), findsOneWidget);
      await t.tap(find.text('Aux exercices'));
      await t.pumpAndSettle();

      // 4. Les exercices. Le premier est raté exprès : il revient à la fin.
      final first = unit.exercises.first as ChoiceExercise;
      expect(fake.said.last, first.jp); // une question d'écoute se lit toute seule
      await t.tap(find.text(first.choices[1]));
      await t.pumpAndSettle();
      expect(find.text('Pas tout à fait'), findsOneWidget);
      await t.tap(find.text('Continuer (il reviendra)'));
      await t.pumpAndSettle();

      const typed = {'わたしは フランスじんです': 'watashiha furansujindesu', 'はじめまして わたしは レオです': 'hajimemashite watashiha reodesu'};
      for (final e in [...unit.exercises.skip(1), first]) {
        switch (e) {
          case ChoiceExercise():
            await t.tap(find.text(e.answer));
          case OrderExercise():
            for (final tile in e.tiles) {
              await t.tap(find.widgetWithText(ActionChip, tile).last);
              await t.pumpAndSettle();
            }
            await t.tap(find.text('Vérifier'));
          case WriteExercise():
            await t.enterText(find.byType(TextField), typed[e.answers.first]!);
            await t.pumpAndSettle();
            await t.tap(find.text('Vérifier'));
        }
        await t.pumpAndSettle();
        expect(find.text('Juste !'), findsOneWidget, reason: e.explanation);
        await t.tap(find.text('Continuer'));
        await t.pumpAndSettle();
      }

      // 5. Le bilan.
      expect(find.text('Unité terminée !'), findsOneWidget);
      expect(find.textContaining('${unit.exercises.length - 1} / ${unit.exercises.length}'), findsOneWidget);
      expect(data.grammar.done, {1});
      expect(data.vocab.words.length, 7); // 8 mots, sauf 〜さん
    });
  });
}
