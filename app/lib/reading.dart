// Les données renvoyées par le serveur (POST /read et /analyze).
//
// Dart pur (pas de Flutter) : testé par test/reading_test.dart. Chaque classe
// a un constructeur fromJson qui lit la Map produite par jsonDecode.

class Sense {
  const Sense({required this.glosses, required this.pos, required this.source});

  final List<String> glosses; // « manger », « se nourrir »
  final List<String> pos; // catégories JMdict (en anglais)
  final String source; // « jmdict », « jibiki » ou « yonde » (traduit par IA)

  factory Sense.fromJson(Map<String, dynamic> json) => Sense(
        glosses: List<String>.from(json['glosses'] as List),
        pos: List<String>.from(json['pos'] as List),
        source: json['source'] as String,
      );
}

class DictEntry {
  const DictEntry({
    required this.kanji,
    required this.kana,
    required this.common,
    required this.lang,
    required this.senses,
  });

  final List<String> kanji;
  final List<String> kana;
  final bool common;
  final String lang; // « fr », ou « en » si aucun sens en français
  final List<Sense> senses;

  /// L'écriture principale : 1er kanji, sinon 1re lecture.
  String get headword => kanji.isNotEmpty ? kanji.first : kana.first;

  factory DictEntry.fromJson(Map<String, dynamic> json) => DictEntry(
        kanji: List<String>.from(json['kanji'] as List),
        kana: List<String>.from(json['kana'] as List),
        common: json['common'] as bool,
        lang: json['lang'] as String,
        senses: [
          for (final s in json['senses'] as List)
            Sense.fromJson(s as Map<String, dynamic>),
        ],
      );
}

class AuxPart {
  const AuxPart({required this.surface, required this.base, required this.meaning});

  final String surface; // られ
  final String base; // られる
  final String meaning; // « passif / possible / respect »

  factory AuxPart.fromJson(Map<String, dynamic> json) => AuxPart(
        surface: json['surface'] as String,
        base: json['base'] as String,
        meaning: json['meaning'] as String,
      );
}

class Word {
  const Word({
    required this.surface,
    required this.reading,
    required this.base,
    required this.pos,
    required this.aux,
    required this.entries,
    this.grammar = '',
  });

  final String surface; // 食べられなかった
  final String reading; // たべられなかった
  final String base; // 食べる
  final String pos; // « verbe »
  final String grammar; // rôle d'un auxiliaire seul (だ : « c'est »), sinon vide
  final List<AuxPart> aux;
  final List<DictEntry> entries; // du plus probable au moins probable

  bool get found => entries.isNotEmpty;

  /// Particules, auxiliaires… : affichés plus discrètement dans la phrase.
  bool get isGrammar => pos == 'particule' || pos == 'auxiliaire';

  /// Afficher la lecture au-dessus du mot seulement si elle apporte quelque chose.
  bool get needsReading => reading.isNotEmpty && reading != surface;

  factory Word.fromJson(Map<String, dynamic> json) => Word(
        surface: json['surface'] as String,
        reading: json['reading'] as String,
        base: json['base'] as String,
        pos: json['pos'] as String,
        grammar: json['grammar'] as String? ?? '',
        aux: [
          for (final a in json['aux'] as List)
            AuxPart.fromJson(a as Map<String, dynamic>),
        ],
        entries: [
          for (final e in json['entries'] as List)
            DictEntry.fromJson(e as Map<String, dynamic>),
        ],
      );
}

class Reading {
  const Reading({required this.text, required this.words, required this.timingsMs});

  final String text; // la phrase lue par l'OCR
  final List<Word> words;
  final Map<String, double> timingsMs;

  factory Reading.fromJson(Map<String, dynamic> json) => Reading(
        text: json['text'] as String,
        words: [
          for (final w in json['words'] as List)
            Word.fromJson(w as Map<String, dynamic>),
        ],
        timingsMs: {
          for (final e in (json['timings_ms'] as Map).entries)
            e.key as String: (e.value as num).toDouble(),
        },
      );
}


/// Ligne de temps de calcul sous la bulle : « page 620 ms · OCR 850 ms ·
/// mots 12 ms · traduction 410 ms ». La 1re bulle inclut le chargement des
/// modèles : mesurer à partir de la 2e.
String timingLine(Reading r, {double? detectMs, double? translateMs}) {
  String ms(double v) => '${v.round()} ms';
  final t = r.timingsMs;
  return [
    if (detectMs != null) 'page ${ms(detectMs)}',
    if (t['ocr'] != null) 'OCR ${ms(t['ocr']!)}',
    if (t['segment'] != null) 'mots ${ms(t['segment']!)}',
    translateMs != null ? 'traduction ${ms(translateMs)}' : 'traduction…',
  ].join(' · ');
}
