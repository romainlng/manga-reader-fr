// Le paquet de vocabulaire : les mots ajoutés depuis une bulle de manga.
//
// Même planificateur FSRS-6 que les kana (deck.dart). Dart pur, testé par
// test/vocab_deck_test.dart. Toutes les dates sont en UTC (exigence de fsrs).

import 'package:fsrs/fsrs.dart';

/// Ce qu'on retient d'un mot pour la carte de révision.
class VocabWord {
  const VocabWord({
    required this.id,
    required this.word,
    required this.reading,
    required this.meanings,
    required this.lang,
    required this.sentence,
  });

  final int id; // = cardId de la carte FSRS
  final String word; // 食べる (forme de dictionnaire)
  final String reading; // たべる
  final List<String> meanings; // « manger », « se nourrir »
  final String lang; // « fr » ou « en »
  final String sentence; // la bulle d'origine, pour le contexte

  /// Deux mots sont le même s'ils ont la même écriture et la même lecture.
  String get key => '$word|$reading';

  /// Appris dans un cours (les leçons n'enregistrent pas de phrase), et non
  /// trouvé en lisant un manga ou une histoire.
  bool get fromCourse => sentence.isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'reading': reading,
        'meanings': meanings,
        'lang': lang,
        'sentence': sentence,
      };

  factory VocabWord.fromJson(Map<String, dynamic> json) => VocabWord(
        id: json['id'] as int,
        word: json['word'] as String,
        reading: json['reading'] as String,
        meanings: List<String>.from(json['meanings'] as List),
        lang: json['lang'] as String,
        sentence: json['sentence'] as String,
      );
}

class VocabDeck {
  VocabDeck({Map<int, VocabWord>? words, Map<int, Card>? cards, List<ReviewLog>? logs})
      : words = words ?? {},
        cards = cards ?? {},
        logs = logs ?? [];

  final Scheduler scheduler = Scheduler(
    desiredRetention: 0.9,
    learningSteps: const [Duration(minutes: 1), Duration(minutes: 10)],
    relearningSteps: const [Duration(minutes: 10)],
  );

  final Map<int, VocabWord> words;
  final Map<int, Card> cards;
  final List<ReviewLog> logs;

  bool contains(String word, String reading) =>
      words.values.any((w) => w.word == word && w.reading == reading);

  /// Ajoute un mot (à réviser tout de suite). Renvoie null s'il y est déjà.
  VocabWord? add({
    required String word,
    required String reading,
    required List<String> meanings,
    required String lang,
    required String sentence,
    required DateTime now,
  }) {
    if (contains(word, reading)) return null;
    final id = words.isEmpty ? 1 : words.keys.reduce((a, b) => a > b ? a : b) + 1;
    final v = VocabWord(
        id: id, word: word, reading: reading, meanings: meanings, lang: lang, sentence: sentence);
    words[id] = v;
    cards[id] = Card(cardId: id, due: now);
    return v;
  }

  /// Les mots à réviser maintenant, les plus en retard d'abord. [fromCourse] :
  /// seulement ceux des cours (true) ou seulement ceux de tes lectures (false).
  List<VocabWord> dueNow(DateTime now, {bool? fromCourse}) {
    final due = cards.values.where((c) => !c.due.isAfter(now)).toList()..sort((a, b) => a.due.compareTo(b.due));
    return [
      for (final c in due)
        if (fromCourse == null || words[c.cardId]!.fromCourse == fromCourse) words[c.cardId]!,
    ];
  }

  void review(VocabWord w, bool remembered, DateTime now) {
    final result = scheduler.reviewCard(
        cards[w.id]!, remembered ? Rating.good : Rating.again,
        reviewDateTime: now);
    cards[w.id] = result.card;
    logs.add(result.reviewLog);
  }

  /// Combien de fois ce mot a été révisé.
  int reviewsOf(VocabWord w) => logs.where((l) => l.cardId == w.id).length;

  void remove(int id) {
    words.remove(id);
    cards.remove(id);
  }

  Map<String, dynamic> toJson() => {
        'words': [for (final w in words.values) w.toJson()],
        'cards': [for (final c in cards.values) c.toMap()],
        'logs': [for (final l in logs) l.toMap()],
      };

  static VocabDeck fromJson(Map<String, dynamic> json) {
    final ws = [
      for (final m in json['words'] as List) VocabWord.fromJson(m as Map<String, dynamic>)
    ];
    final cs = [
      for (final m in json['cards'] as List) Card.fromMap(m as Map<String, dynamic>)
    ];
    return VocabDeck(
      words: {for (final w in ws) w.id: w},
      cards: {for (final c in cs) c.cardId: c},
      logs: [
        for (final m in json['logs'] as List) ReviewLog.fromMap(m as Map<String, dynamic>)
      ],
    );
  }
}
