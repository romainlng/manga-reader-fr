// Le paquet de vocabulaire : les mots ajoutés depuis une bulle de manga.
//
// Mêmes règles de révision que les kana (schedule.dart). Dart pur, testé par
// test/vocab_deck_test.dart. Toutes les dates sont en UTC (exigence de fsrs).

import 'dart:math' as math;

import 'package:fsrs/fsrs.dart';

import 'schedule.dart';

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
    // Jamais le numéro d'un mot retiré : son journal de révisions reste (il
    // compte dans la série de jours), et le nouveau mot en hériterait.
    final id = [0, ...words.keys, for (final l in logs) l.cardId].reduce(math.max) + 1;
    final v = VocabWord(
        id: id, word: word, reading: reading, meanings: meanings, lang: lang, sentence: sentence);
    words[id] = v;
    cards[id] = Card(cardId: id, due: now);
    return v;
  }

  /// Les mots à réviser maintenant. [fromCourse] : seulement ceux des cours
  /// (true) ou seulement ceux de tes lectures (false).
  List<VocabWord> dueNow(DateTime now, {bool? fromCourse}) => [
        for (final c in cards.values)
          if (!c.due.isAfter(now) && (fromCourse == null || words[c.cardId]!.fromCourse == fromCourse))
            words[c.cardId]!,
      ];

  /// Les mêmes, dans l'ordre où les demander : mélangés (voir [mixed]).
  List<VocabWord> series(DateTime now, {bool? fromCourse}) => [
        for (final id in mixed([for (final w in dueNow(now, fromCourse: fromCourse)) w.id], [for (final l in logs) l.cardId]))
          words[id]!,
      ];

  void review(VocabWord w, bool remembered, DateTime now) {
    final result = answerCard(cards[w.id]!, remembered, now);
    cards[w.id] = result.card;
    logs.add(result.log);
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
