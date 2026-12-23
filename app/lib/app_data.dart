// Tout ce que l'appli garde en mémoire, chargé une fois au démarrage et
// partagé par les écrans.

import 'achievements.dart';
import 'app_prefs.dart';
import 'badges.dart';
import 'confusions.dart';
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
    Achievements? achievements,
    Confusions? confusions,
    this.reload,
  }) : course = course ?? CourseProgress(),
       grammar = grammar ?? GrammarProgress(),
       achievements = achievements ?? Achievements(),
       confusions = confusions ?? Confusions();

  final Deck deck; // les kana
  final VocabDeck vocab; // les mots ajoutés depuis les bulles
  final Library library; // les mangas et leurs pages
  final AppPrefs prefs;
  final CourseProgress course; // les leçons de kanji terminées
  final GrammarProgress grammar; // les unités de grammaire terminées
  final Achievements achievements; // badges et kanji gagnés, dans l'ordre
  final Confusions confusions; // les kana pris l'un pour l'autre

  /// Relit tout et rouvre l'accueil, après la reprise d'une sauvegarde.
  final Future<void> Function()? reload;

  Set<DateTime> get days => activeDays([...deck.logs, ...vocab.logs]);

  Map<DateTime, int> get reviewsByDay => reviewsPerDay([...deck.logs, ...vocab.logs]);

  int streak(DateTime now) => currentStreak(days, now);

  int get record => bestStreak(days);

  int kanaDue(DateTime nowUtc) => deck.dueNow(nowUtc).length;

  /// Cartes du jour, case « Kanji » : les mots trouvés en lisant.
  ({int due, int done}) readingCards(DateTime now) =>
      (due: vocab.dueNow(now.toUtc(), fromCourse: false).length, done: _wordsDone(now, fromCourse: false));

  /// Cartes du jour, case « Cours » : les kana et les mots des leçons.
  ({int due, int done}) courseCards(DateTime now) => (
    due: kanaDue(now.toUtc()) + vocab.dueNow(now.toUtc(), fromCourse: true).length,
    done: reviewsToday(deck.logs, now) + _wordsDone(now, fromCourse: true),
  );

  int _wordsDone(DateTime now, {required bool fromCourse}) =>
      reviewsToday(vocab.logs.where((l) => vocab.words[l.cardId]?.fromCourse == fromCourse), now);

  /// Kanji connus : appris dans une leçon, ou présents dans au moins un mot
  /// de la collection.
  Set<String> get knownKanjiSet => {...course.learnedKanji, ...knownKanji(vocab.words.values.map((w) => w.word))};

  /// Les mêmes, du plus récent au plus ancien.
  List<String> get recentKanji {
    final known = knownKanjiSet;
    final ordered = achievements.kanji.where(known.contains).toList();
    // Ceux appris depuis la dernière comparaison (Achievements.sync) à la fin.
    return [...ordered, ...known.difference(ordered.toSet())].reversed.toList();
  }

  /// Les mots de la collection qui contiennent [kanji], du plus récent au plus
  /// ancien.
  List<VocabWord> wordsWith(String kanji) =>
      vocab.words.values.where((w) => w.word.contains(kanji)).toList().reversed.toList();

  /// Badges gagnés, du plus récent au plus ancien.
  List<BadgeDef> get earnedBadges {
    final order = achievements.badges;
    return allBadges.where((b) => b.earned(this)).toList()
      ..sort((a, b) => order.indexOf(b.id).compareTo(order.indexOf(a.id)));
  }

  /// Le plus de cartes révisées en une seule journée.
  int get bestDay => reviewsByDay.values.fold(0, (a, b) => a > b ? a : b);

  int get hiraganaIntroduced => deck.cards.keys.where((id) => !allKana[id].isKatakana).length;

  int get katakanaIntroduced => deck.cards.keys.where((id) => allKana[id].isKatakana).length;

  static int get hiraganaTotal => allKana.where((k) => !k.isKatakana).length;

  static int get katakanaTotal => allKana.where((k) => k.isKatakana).length;

  int get cardCount => deck.cards.length + vocab.cards.length;

  int get reviewCount => deck.logs.length + vocab.logs.length;
}
