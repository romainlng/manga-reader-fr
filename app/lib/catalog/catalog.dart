// Le catalogue de contenus gratuits : histoires (texte) et BD (images).
//
// Les histoires sont dans l'appli (assets/catalog/, produites par
// scripts/build_catalog.py) : textes écrits pour le projet ou du domaine
// public. Les BD, elles, sont téléchargées depuis leur site officiel au moment
// de les lire (aucune page de BD ou de manga dans le dépôt).
//
// Dart pur (pas de Flutter) : testé par test/catalog_test.dart.

/// Niveau de lecture, du plus facile au plus difficile.
enum Level {
  debutant('Débutant'),
  debutantAvance('Débutant avancé'),
  avance('Avancé');

  const Level(this.label);
  final String label;

  static Level parse(String s) => switch (s) {
    'debutant' => Level.debutant,
    'debutant_avance' => Level.debutantAvance,
    _ => Level.avance,
  };
}

/// Une histoire du catalogue (sans son texte, chargé à l'ouverture).
class CatalogStory {
  const CatalogStory({
    required this.id,
    required this.title,
    required this.titleFr,
    required this.level,
    required this.author,
    required this.license,
    required this.credit,
    required this.ai,
    required this.chars,
    this.sourceUrl,
  });

  final String id;
  final String title; // titre japonais
  final String titleFr;
  final Level level;
  final String author;
  final String license;
  final String credit;
  final bool ai; // écrite par une IA (signalé dans l'appli)
  final int chars; // longueur en caractères japonais
  final String? sourceUrl;

  /// Temps de lecture estimé pour un débutant : ~100 caractères par minute.
  int get minutes => (chars / 100).ceil().clamp(1, 999);

  factory CatalogStory.fromJson(Map<String, dynamic> json) => CatalogStory(
    id: json['id'] as String,
    title: json['title'] as String,
    titleFr: json['titleFr'] as String,
    level: Level.parse(json['level'] as String),
    author: json['author'] as String,
    license: json['license'] as String,
    credit: json['credit'] as String,
    ai: json['ai'] as bool? ?? false,
    chars: json['chars'] as int? ?? 0,
    sourceUrl: json['sourceUrl'] as String?,
  );
}

/// Une BD du catalogue. [kind] : « peppercarrot » (disponible) ou « soon ».
class CatalogComic {
  const CatalogComic({
    required this.id,
    required this.kind,
    required this.title,
    required this.titleFr,
    required this.level,
    required this.author,
    required this.license,
    required this.credit,
    required this.sourceUrl,
  });

  final String id;
  final String kind;
  final String title;
  final String titleFr;
  final Level level;
  final String author;
  final String license;
  final String credit;
  final String sourceUrl;

  bool get available => kind != 'soon';

  factory CatalogComic.fromJson(Map<String, dynamic> json) => CatalogComic(
    id: json['id'] as String,
    kind: json['kind'] as String,
    title: json['title'] as String,
    titleFr: json['titleFr'] as String,
    level: Level.parse(json['level'] as String),
    author: json['author'] as String,
    license: json['license'] as String,
    credit: json['credit'] as String,
    sourceUrl: json['sourceUrl'] as String,
  );
}

class Catalog {
  const Catalog({required this.stories, required this.comics});

  final List<CatalogStory> stories;
  final List<CatalogComic> comics;

  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
    stories: [for (final s in json['stories'] as List) CatalogStory.fromJson(s as Map<String, dynamic>)],
    comics: [for (final c in json['comics'] as List) CatalogComic.fromJson(c as Map<String, dynamic>)],
  );
}

// ------------------------------------------------------------------ texte

/// Un mot de l'histoire : son écriture et, s'il contient un kanji, sa lecture.
/// La lecture garde les kana du mot tels quels (パン屋 -> パンや).
class Token {
  const Token(this.surface, [this.reading]);

  final String surface;
  final String? reading;

  bool get hasKanji => reading != null;

  factory Token.fromJson(List<dynamic> json) => Token(json[0] as String, json.length > 1 ? json[1] as String : null);
}

/// Une phrase = une liste de mots. C'est l'unité qu'on touche pour la lire.
typedef Sentence = List<Token>;

String sentenceText(Sentence s) => s.map((t) => t.surface).join();

class Story {
  const Story({required this.id, required this.title, required this.paragraphs, this.notice});

  final String id;
  final String title;
  final List<List<Sentence>> paragraphs;

  /// Notice de fin d'Aozora Bunko (édition source, bénévoles) : gardée pour le crédit.
  final String? notice;

  factory Story.fromJson(Map<String, dynamic> json) => Story(
    id: json['id'] as String,
    title: json['title'] as String,
    notice: json['notice'] as String?,
    paragraphs: [
      for (final p in json['paragraphs'] as List)
        [
          for (final s in p as List) [for (final t in s as List) Token.fromJson(t as List)],
        ],
    ],
  );
}

/// Les écritures proposées pour lire une même histoire.
enum Script {
  kana('かな', 'Tout en kana'),
  mine('Mes 漢字', 'Seulement les kanji appris dans les leçons'),
  kanji1('漢字 1', 'Kanji de 1re année'),
  original('原文', 'Texte original');

  const Script(this.short, this.label);
  final String short;
  final String label;
}

/// Les 80 kanji appris en 1re année d'école au Japon (学年別漢字配当表).
const grade1Kanji = '一右雨円王音下火花貝学気九休玉金空月犬見五口校左三山子四糸字耳七車手十出女小上森人水正生青夕石赤千川先早草足村大男竹中虫町天田土二日入年白八百文木本名目立力林六';

bool isKanji(int rune) =>
    (rune >= 0x4E00 && rune <= 0x9FFF) || (rune >= 0x3400 && rune <= 0x4DBF) || rune == 0x3005; // 々

/// Ce que l'écran affiche pour un mot : le texte et, au besoin, des furigana.
/// [parts] : morceaux (texte, lecture ou null), pour poser la lecture
/// seulement au-dessus des kanji (食べる -> 食 + た, べる).
/// [learned] : les kanji appris dans les leçons (écriture « Mes 漢字 ») ; un
/// mot ne garde ses kanji que s'ils sont tous appris, sinon il passe en kana.
List<(String, String?)> displayToken(Token t, Script script, {Set<String> learned = const {}}) {
  final reading = t.reading;
  if (reading == null) return [(t.surface, null)];
  final keepKanji = switch (script) {
    Script.kana => false,
    Script.mine => t.surface.runes.where(isKanji).every((r) => learned.contains(String.fromCharCode(r))),
    Script.kanji1 => t.surface.runes.where(isKanji).every((r) => grade1Kanji.contains(String.fromCharCode(r))),
    Script.original => true,
  };
  return keepKanji ? splitFurigana(t.surface, reading) : [(reading, null)];
}

/// 食べました + たべました -> [(食, た), (べました, null)] ; お母さん + おかあさん
/// -> [(お, null), (母, かあ), (さん, null)]. On retire les kana communs au
/// début et à la fin ; le reste du mot reçoit le reste de la lecture.
List<(String, String?)> splitFurigana(String surface, String reading) {
  final s = surface.runes.toList(), r = reading.runes.toList();
  bool same(int a, int b) => _hira(a) == _hira(b);
  var head = 0;
  while (head < s.length && head < r.length && !isKanji(s[head]) && same(s[head], r[head])) {
    head++;
  }
  var tail = 0;
  while (tail < s.length - head &&
      tail < r.length - head &&
      !isKanji(s[s.length - 1 - tail]) &&
      same(s[s.length - 1 - tail], r[r.length - 1 - tail])) {
    tail++;
  }
  final middle = String.fromCharCodes(s.sublist(head, s.length - tail));
  final ruby = String.fromCharCodes(r.sublist(head, r.length - tail));
  return [
    if (head > 0) (String.fromCharCodes(s.sublist(0, head)), null),
    if (middle.isNotEmpty) (middle, ruby.isEmpty ? null : ruby),
    if (tail > 0) (String.fromCharCodes(s.sublist(s.length - tail)), null),
  ];
}

/// Katakana -> hiragana, pour comparer les kana d'un mot et de sa lecture.
int _hira(int rune) => rune >= 0x30A1 && rune <= 0x30F6 ? rune - 0x60 : rune;

/// Les kanji d'une histoire, sans doublon (pour « tu en connais X sur Y »).
Set<String> storyKanji(Story story) => {
  for (final p in story.paragraphs)
    for (final s in p)
      for (final t in s)
        for (final r in t.surface.runes)
          if (isKanji(r)) String.fromCharCode(r),
};
