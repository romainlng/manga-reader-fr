// Cours : données des 10 leçons de kanji, quiz, avancée, rangées de kana,
// badges.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/badges.dart';
import 'package:kana_app/catalog/catalog.dart' show grade1Kanji;
import 'package:kana_app/course/course_progress.dart';
import 'package:kana_app/course/kana_examples.dart';
import 'package:kana_app/course/kanji_lessons.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/kana_data.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/vocab_deck.dart';

void main() {
  group('leçons de kanji', () {
    test('10 leçons de 8 = exactement les 80 kanji de 1re année', () {
      expect(kanjiLessons.length, 10);
      for (final l in kanjiLessons) {
        expect(l.kanji.length, 8, reason: l.title);
      }
      final all = [for (final l in kanjiLessons) ...l.kanji.map((k) => k.kanji)];
      expect(all.toSet().length, 80);
      expect(all.toSet(), grade1Kanji.split('').toSet());
    });

    test('chaque fiche est complète, et son exemple contient le kanji', () {
      for (final l in kanjiLessons) {
        for (final k in l.kanji) {
          expect(k.meaning, isNotEmpty);
          expect(k.on.isNotEmpty || k.kun.isNotEmpty, isTrue, reason: k.kanji);
          expect(k.example, contains(k.kanji));
          expect(k.exampleReading, isNotEmpty);
          expect(k.exampleMeaning, isNotEmpty);
        }
      }
    });

    test('pas deux sens identiques (sinon le quiz aurait deux bonnes réponses)', () {
      final meanings = [for (final l in kanjiLessons) ...l.kanji.map((k) => k.meaning)];
      expect(meanings.toSet().length, meanings.length);
    });

    test('quiz : 16 questions, 4 réponses distinctes dont la bonne', () {
      for (var lesson = 0; lesson < kanjiLessons.length; lesson++) {
        final quiz = buildQuiz(lesson, math.Random(lesson));
        expect(quiz.length, 16);
        for (final q in quiz) {
          expect(q.choices.length, 4);
          expect(q.choices.toSet().length, 4);
          expect(q.choices, contains(q.answer));
        }
      }
    });
  });

  group('avancée des cours', () {
    test('leçons débloquées une à une, kanji appris', () {
      final c = CourseProgress();
      expect(c.isUnlocked(0), isTrue);
      expect(c.isUnlocked(1), isFalse);
      expect(c.nextLesson, 0);
      c.done.add(0);
      expect(c.isUnlocked(1), isTrue);
      expect(c.learnedKanji, '一二三四五六七八'.split('').toSet());
      expect(CourseProgress.fromJson(c.toJson()).done, {0});
    });

    test('les kanji appris comptent comme connus (vert dans les bulles)', () {
      final data = AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs(), course: CourseProgress({2}));
      expect(data.knownKanjiSet, containsAll(['山', '森']));
    });
  });

  group('kana', () {
    test('un mot d’exemple pour chacun des 142 kana', () {
      for (final k in allKana) {
        expect(kanaExamples[k.char], isNotNull, reason: k.char);
      }
    });

    test('introduceNextRow ajoute la rangée même déjà une aujourd’hui', () {
      final deck = Deck();
      final now = DateTime.utc(2026, 12, 20, 10);
      expect(deck.maybeIntroduceNewRow(now), isTrue);
      expect(deck.maybeIntroduceNewRow(now), isFalse); // limite d'une par jour
      expect(deck.introduceNextRow(now), isTrue); // demandée depuis la leçon
      expect(deck.rowsIntroduced, 2);
      expect(deck.cards.length, 10);
    });
  });

  group('badges', () {
    test('39 badges, aucun gagné au départ, gagnés avec les leçons', () {
      final data = AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());
      expect(allBadges.length, 39);
      expect(allBadges.map((b) => b.id).toSet().length, 39); // identifiants enregistrés : tous différents
      expect(allBadges.where((b) => b.earned(data)), isEmpty);
      data.course.done.addAll([0, 1, 2, 3, 4]);
      final earned = allBadges.where((b) => b.earned(data)).map((b) => b.name);
      expect(earned, containsAll(['Premiers kanji', '40 kanji']));
      expect(earned, isNot(contains('80 kanji')));
    });
  });
}
