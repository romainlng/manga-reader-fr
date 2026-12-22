// Le cours de grammaire : 48 unités courtes en 6 paliers, de zéro à A2.
// Plan et sources : Claude Doc « Plan du module grammaire de Yonde ».
//
// Une unité suit toujours 5 étapes : les mots (8 au plus), une petite scène
// (dialogue), la remarque (la règle en français simple), les exercices (effort
// croissant : reconnaître, choisir, construire, écrire), le bilan.
//
// Ce fichier décrit la forme des données ; le contenu est dans
// grammar_units.dart. Dart pur (testé par test/grammar_test.dart).

/// Un mot nouveau de l'unité, écrit en kana (les kanji viendront avec les
/// leçons de kanji).
class UnitWord {
  const UnitWord(this.kana, this.fr);

  final String kana; // がくせい
  final String fr; // étudiant(e)
}

/// Une réplique de la scène.
class SceneLine {
  const SceneLine(this.speaker, this.jp, this.fr);

  final String speaker; // レオ
  final String jp; // わたしは レオです。
  final String fr;
}

sealed class Exercise {
  const Exercise();

  /// Ce qu'on explique quand la réponse est fausse.
  String get explanation;
}

/// Comment une question à choix est posée.
enum ChoiceMode {
  /// On entend une phrase (texte caché jusqu'à la réponse), on choisit son sens.
  listen,

  /// On lit une phrase ou une consigne, on choisit (souvent une particule).
  choose,

  /// On lit un mini-texte, on répond à une question.
  read,
}

/// Question à choix. [choices] commence par la bonne réponse ; l'écran les
/// mélange.
class ChoiceExercise extends Exercise {
  const ChoiceExercise(this.mode, {required this.prompt, this.jp = '', required this.choices, required this.explanation});

  final ChoiceMode mode;
  final String prompt; // consigne en français
  final String jp; // phrase ou texte japonais (vide : seulement la consigne)
  final List<String> choices;
  @override
  final String explanation;

  String get answer => choices.first;

  /// Les choix sont-ils en japonais (police japonaise, voix) ?
  bool get japaneseChoices => choices.any((c) => RegExp(r'[\u3040-\u30ff]').hasMatch(c));
}

/// Remettre les mots dans l'ordre. [tiles] = la bonne phrase, mot par mot ;
/// [extra] = des tuiles pièges, pour qu'on ne puisse pas deviner par
/// élimination.
class OrderExercise extends Exercise {
  const OrderExercise({required this.fr, required this.tiles, this.extra = const [], required this.explanation});

  final String fr;
  final List<String> tiles;
  final List<String> extra;
  @override
  final String explanation;

  String get answer => tiles.join(' ');
}

/// Écrire la phrase en japonais, au clavier (romaji converti en kana).
/// [answers] : les réponses acceptées (la première est montrée en correction).
class WriteExercise extends Exercise {
  const WriteExercise({required this.fr, required this.answers, required this.explanation});

  final String fr;
  final List<String> answers;
  @override
  final String explanation;
}

class GrammarUnit {
  const GrammarUnit({
    required this.number,
    required this.title,
    required this.point,
    required this.canDo,
    required this.words,
    required this.scene,
    required this.note,
    required this.pitfall,
    required this.exercises,
  });

  final int number; // 1 à 48
  final String title; // en japonais : わたしは レオです
  final String point; // A は B です
  final String canDo; // « Je peux me présenter. »
  final List<UnitWord> words;
  final List<SceneLine> scene;
  final String note; // la règle, en quelques lignes
  final String pitfall; // le piège courant
  final List<Exercise> exercises;

  /// Un mini-cours (hors du parcours) plutôt qu'une unité : numéros 101 et plus.
  bool get isMini => number > 100;
}

/// Un palier : 8 unités, puis une histoire du catalogue à lire.
class Palier {
  const Palier(this.number, this.title, this.level, this.units, {this.storyId});

  final int number;
  final String title;
  final String level; // A1 ou A2
  final List<GrammarUnit> units; // vide : palier pas encore écrit
  final String? storyId; // id de l'histoire du catalogue

  bool get available => units.isNotEmpty;
}

/// Les unités terminées (numéros 1 à 48), gardées sur le téléphone (clé
/// grammar_v1, voir storage.dart).
class GrammarProgress {
  GrammarProgress([Set<int>? done]) : done = done ?? {};

  final Set<int> done;

  /// Une unité s'ouvre quand la précédente est terminée.
  bool isUnlocked(int unit) => unit == 1 || done.contains(unit - 1);

  /// Le palier est fini quand toutes ses unités le sont.
  bool isPalierDone(Palier p) => p.available && p.units.every((u) => done.contains(u.number));

  List<int> toJson() => done.toList()..sort();

  static GrammarProgress fromJson(List<dynamic> json) => GrammarProgress({for (final i in json) i as int});
}
