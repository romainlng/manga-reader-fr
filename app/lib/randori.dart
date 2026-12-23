// Le Randori : un entraînement au hasard et sans fin sur ce qu'on sait déjà.
// Au judo, le randori (乱取り) est le combat libre : 乱 désordre, 取り prise.
//
// Il ne touche pas au calendrier des révisions (FSRS) : revoir dix fois une
// carte dans la soirée ne dit rien de ce qu'on saura dans un mois.
//
// Dart pur, testé par test/randori_test.dart. L'écran est
// screens/randori_screen.dart.

import 'dart:math' as math;

import 'app_data.dart';
import 'course/kanji_lessons.dart';
import 'kana_data.dart';
import 'progress.dart' show kanjiIn;
import 'vocab_deck.dart';

/// Tire les cartes : toutes passent une fois dans le désordre, puis on
/// mélange à nouveau. Une carte ratée revient en plus, 3 cartes plus tard.
class Randori<T> {
  Randori(this.pool, [math.Random? random]) : assert(pool.isNotEmpty), _random = random ?? math.Random();

  final List<T> pool;
  final math.Random _random;
  final _bag = <T>[];
  T? _current;

  T next() {
    while (_bag.length < 4) {
      _bag.addAll([...pool]..shuffle(_random));
    }
    // Jamais deux fois la même de suite (sauf si c'est la seule).
    final i = _bag.indexWhere((x) => x != _current);
    return _current = _bag.removeAt(i < 0 ? 0 : i);
  }

  /// La carte en cours est ratée.
  void missed() {
    if (_current case final T current) _bag.insert(math.min(3, _bag.length), current);
  }
}

/// Ce qu'on peut demander.
sealed class Drill {
  const Drill();
}

class KanaDrill extends Drill {
  const KanaDrill(this.kana);

  final Kana kana;
}

class WordDrill extends Drill {
  const WordDrill(this.word, {this.say, this.note});

  final VocabWord word;
  final String? say; // à prononcer, si ce n'est pas word.reading
  final String? note; // sous la réponse
}

/// Les kana d'une écriture révisés au moins une fois.
List<Drill> kanaDrills(AppData data, {required bool katakana}) => [
  for (final id in {for (final l in data.deck.logs) l.cardId})
    if (allKana[id].isKatakana == katakana) KanaDrill(allKana[id]),
];

/// Les kana d'une seule rangée.
List<Drill> rowDrills(int row) => [for (final k in kanaRows[row]) KanaDrill(k)];

/// Un kanji du cours : son sens et ses lectures, avec son mot d'exemple.
WordDrill _courseDrill(KanjiInfo k) => WordDrill(
  VocabWord(
    id: 0, // hors du paquet : jamais planifié
    word: k.kanji,
    reading: [k.kun, k.on].where((r) => r.isNotEmpty).join(' · '),
    meanings: [k.meaning],
    lang: 'fr',
    sentence: '',
  ),
  say: k.exampleReading,
  note: '${k.example} (${k.exampleReading}) · ${k.exampleMeaning}',
);

/// Les kanji de base : ceux des leçons terminées.
List<Drill> lessonDrills(AppData data) => [
  for (final (i, l) in kanjiLessons.indexed)
    if (data.course.done.contains(i)) ...l.kanji.map(_courseDrill),
];

/// Les kanji de la collection : ceux des leçons, puis les mots à kanji
/// trouvés en lisant et déjà révisés.
List<Drill> kanjiDrills(AppData data) => [
  ...lessonDrills(data),
  for (final d in wordDrills(data))
    if (d case WordDrill(:final word) when !word.fromCourse && kanjiIn(word.word).isNotEmpty) d,
];

/// Tous les mots de la collection révisés au moins une fois.
List<Drill> wordDrills(AppData data) => [
  for (final id in {for (final l in data.vocab.logs) l.cardId})
    if (data.vocab.words[id] case final w?) WordDrill(w),
];
