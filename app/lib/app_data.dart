// Tout ce que l'appli garde en mémoire, chargé une fois au démarrage et
// partagé par les écrans.

import 'app_prefs.dart';
import 'course/course_progress.dart';
import 'course/grammar.dart';
import 'deck.dart';
import 'kana_data.dart';
import 'library.dart';
import 'progress.dart';
import 'vocab_deck.dart';

class AppData {
  AppData({
    required this.deck,
    required this.vocab,
    required this.library,
    required this.prefs,
    CourseProgress? course,
    GrammarProgress? grammar,
  }) : course = course ?? CourseProgress(),
       grammar = grammar ?? GrammarProgress();

  final Deck deck; // les kana
  final VocabDeck vocab; // les mots ajoutés depuis les bulles
  final Library library; // les mangas et leurs pages
  final AppPrefs prefs;
  final CourseProgress course; // les leçons de kanji terminées
  final GrammarProgress grammar; // les unités de grammaire terminées

  Set<DateTime> get days => activeDays([...deck.logs, ...vocab.logs]);

  Map<DateTime, int> get reviewsByDay => reviewsPerDay([...deck.logs, ...vocab.logs]);

  int streak(DateTime now) => currentStreak(days, now);

  int get record => bestStreak(days);

  int doneToday(DateTime now) => reviewsToday([...deck.logs, ...vocab.logs], now);

  int kanaDue(DateTime nowUtc) => deck.dueNow(nowUtc).length;

  int wordsDue(DateTime nowUtc) => vocab.dueNow(nowUtc).length;

  /// Kanji connus : appris dans une leçon, ou présents dans au moins un mot
  /// de la collection.
  Set<String> get knownKanjiSet => {...course.learnedKanji, ...knownKanji(vocab.words.values.map((w) => w.word))};

  int get hiraganaIntroduced => deck.cards.keys.where((id) => !allKana[id].isKatakana).length;

  int get katakanaIntroduced => deck.cards.keys.where((id) => allKana[id].isKatakana).length;

  static int get hiraganaTotal => allKana.where((k) => !k.isKatakana).length;

  static int get katakanaTotal => allKana.where((k) => k.isKatakana).length;

  int get cardCount => deck.cards.length + vocab.cards.length;

  int get reviewCount => deck.logs.length + vocab.logs.length;
}
