// Découpage d'une phrase en mots + recherche dans le dictionnaire, sur le
// téléphone (remplace Sudachi et server/pipeline.py).
//
// Méthode : un « treillis » de mots possibles, comme Sudachi ou MeCab, mais
// avec des coûts écrits à la main au lieu d'un modèle statistique :
//   1. à chaque position, tous les morceaux de 1 à 12 caractères sont
//      déconjugués (deinflect.dart : 食べられなかった propose 食べる…) et
//      cherchés dans le dictionnaire, avec le bon type (verbe v1…) ;
//   2. chaque mot trouvé a un coût (wordCost : 10, plus des pénalités pour
//      les mots rares en kana, les expressions figées…) ;
//   3. on garde le découpage de coût total minimal (programmation dynamique).
// Sans pénalité, cela revient à « le moins de mots possible », la méthode des
// extensions de lecture (Yomitan, 10ten). Les pénalités évitent qu'un mot
// rare du dictionnaire « avale » une particule (があ + る au lieu de が + ある).
// Mesure : scripts/compare_segment.py (accord avec Sudachi). La correction du
// texte à la main reste possible dans l'appli.
//
// Dart pur : le dictionnaire passe par l'interface DictStore, que les tests
// remplacent par un faux dictionnaire en mémoire (test/segmenter_test.dart).

import '../reading.dart';
import 'deinflect.dart';
import 'text_tools.dart';

/// Une entrée du dictionnaire telle que stockée dans dict.sqlite.
class StoredEntry {
  const StoredEntry({
    required this.id,
    required this.kanji,
    required this.kana,
    required this.common,
    required this.senses,
  });

  final int id;
  final List<String> kanji;
  final List<String> kana;
  final bool common;
  final List<StoredSense> senses;

  Set<String> get allPos => {for (final s in senses) ...s.pos};

  /// Types de conjugaison. んだ (= のだ) se conjugue comme だ, mais JMdict le
  /// classe en « expression ».
  Set<WordType> get types =>
      {...typesFromPos(allPos), if (kana.contains('んだ')) WordType.cop};
  bool get hasFrench => senses.any((s) => s.lang == 'fre');
}

class StoredSense {
  const StoredSense({required this.lang, required this.pos, required this.glosses, required this.source});
  final String lang; // « fre » ou « eng »
  final List<String> pos;
  final List<String> glosses;
  final String source;
}

/// Accès au dictionnaire : toutes les entrées dont une écriture est dans [forms].
abstract interface class DictStore {
  Future<Map<String, List<StoredEntry>>> lookupForms(Set<String> forms);
}

const _maxWordLength = 12;

/// Particules courantes : en kana seul, on préfère le sens « particule »
/// (は = particule de thème, pas 歯 « dent »).
const particles = {
  'は',
  'が',
  'を',
  'に',
  'で',
  'と',
  'も',
  'の',
  'へ',
  'や',
  'か',
  'よ',
  'ね',
  'な',
  'わ',
  'ぞ',
  'ぜ',
  'さ',
  'から',
  'まで',
  'より',
  'けど',
  'って',
  'しか',
  'だけ',
  'ばかり',
  'など',
  'こそ',
  'でも',
  'ので',
  'のに',
  'じゃ',
  'ってば',
  'かな',
  'かしら',
  'よね',
};

/// Rôle des auxiliaires seuls (repris de server/segment.py).
const auxMeaning = {
  'だ': '« c\'est » (familier)',
  'です': 'politesse (« c\'est »)',
  'ます': 'politesse',
  'た': 'passé / action finie',
  'ない': 'négation',
  'でした': 'politesse + passé (« c\'était »)',
  'だった': '« c\'était » (familier)',
  'じゃない': '« ce n\'est pas »',
  'でしょう': 'probablement',
  'だろう': 'probablement (familier)',
};

/// Catégorie française du mot. Les catégories anglaises de JMdict sont les
/// plus sûres ; celles de Jibiki (en français) servent quand il n'y a qu'elles.
/// Un mot déconjugué est un verbe ou un adjectif, quoi que dise le premier sens.
String posFrench(StoredEntry e, String surface, [Set<WordType> conjugated = const {}]) {
  if (particles.contains(surface) && e.allPos.contains('particle')) return 'particule';
  if (conjugated.contains(WordType.adjI)) return 'adjectif en -i';
  if (e.types.contains(WordType.cop)) return 'auxiliaire'; // だ, です, んだ
  if (conjugated.isNotEmpty) return 'verbe';
  final english = _firstPos(e, 'eng');
  final pos = english.isNotEmpty ? english : _firstPos(e, 'fre');
  bool has(String prefix) => pos.any((p) => p.startsWith(prefix));
  if (has('copula') || has('auxiliary') || has('auxiliaire') || has('verbe auxiliaire')) return 'auxiliaire';
  if (has('particle') || has('particule') || has('postposition')) return 'particule';
  if (has('Ichidan') || has('Godan') || has('suru verb') || has('Kuru') || has('verbe')) return 'verbe';
  if (has('adjective (keiyoushi)')) return 'adjectif en -i';
  if (has('adjectival nouns')) return 'adjectif en -na';
  if (has('adjectif')) return 'adjectif';
  if (has('pronoun') || has('pronom')) return 'pronom';
  if (pos.isNotEmpty && pos.first.startsWith('noun (common)')) return 'nom';
  if (has('adverb') || has('locution adverbiale')) return 'adverbe';
  if (has('conjunction') || has('conjonction') || has('locution conjonctive')) return 'conjonction';
  if (has('interjection')) return 'interjection';
  if (has('onomatopée')) return 'onomatopée';
  if (has('pre-noun')) return 'déterminant';
  if (has('prefix') || has('préfixe')) return 'préfixe';
  if (has('suffix') || has('counter') || has('compteur')) return 'suffixe';
  if (has('expression')) return 'expression';
  return 'nom';
}

List<String> _firstPos(StoredEntry e, String lang) => e.senses
    .where((s) => s.lang == lang)
    .map((s) => s.pos)
    .firstWhere((p) => p.isNotEmpty, orElse: () => const []);

class Segmenter {
  Segmenter(this.store);

  final DictStore store;

  /// Découpe [text] et cherche chaque mot : même résultat que POST /analyze.
  Future<Reading> analyze(String text) async {
    final t0 = DateTime.now();
    final edges = await _edges(text);
    final words = <Word>[];
    final path = _bestPath(text, edges);
    for (final (k, e) in path.indexed) {
      final word = e.word ?? _unknown(e.surface);
      final next = k + 1 < path.length ? path[k + 1] : null;
      words.add(_isStutter(text, e, next) ? _stutter(e.surface) : word);
    }
    final ms = DateTime.now().difference(t0).inMicroseconds / 1000;
    return Reading(text: text, words: words, timingsMs: {'segment': ms});
  }

  /// Tous les mots possibles : pour chaque position et chaque longueur, le
  /// meilleur mot du dictionnaire (déconjugué), avec son coût. Une seule
  /// série de requêtes pour toute la phrase.
  Future<Map<int, List<_Edge>>> _edges(String text) async {
    final pieces = <(int, int, List<Candidate>)>[];
    final forms = <String>{};
    for (var i = 0; i < text.length; i++) {
      if (isPunctuation(text[i])) continue;
      for (var len = 1; len <= _maxWordLength && i + len <= text.length; len++) {
        final piece = text.substring(i, i + len);
        if (isPunctuation(piece[len - 1])) break;
        // Un nombre est un mot à part : pas de « ３時 » qui couperait 時間.
        if (len > 1 && piece.split('').any(isDigit) && !piece.split('').every(isDigit)) continue;
        final cands = deinflect(piece);
        pieces.add((i, len, cands));
        forms.addAll(cands.map((c) => c.term));
      }
    }
    final found = await store.lookupForms(forms);
    final edges = <int, List<_Edge>>{};
    for (final (i, len, cands) in pieces) {
      final surface = text.substring(i, i + len);
      final options = <(Candidate, List<StoredEntry>)>[];
      for (final c in cands) {
        final entries = [
          for (final e in found[c.term] ?? const <StoredEntry>[])
            if (c.isRaw || e.types.intersection(c.types).isNotEmpty) e,
        ];
        if (entries.isNotEmpty) options.add((c, entries));
      }
      if (options.isEmpty) continue;
      // Préférer : un mot courant, puis le moins de règles appliquées.
      // Un mot qui n'existe qu'en kana (すまん) passe avant une conjugaison
      // devinée (すむ, « habiter »).
      final kanaWord = len > 2 && isAllKana(surface) && options.first.$1.isRaw &&
          options.first.$2.any((e) => e.kanji.isEmpty);
      if (!kanaWord) {
        options.sort((a, b) {
          final ca = a.$2.any((e) => e.common) ? 0 : 1;
          final cb = b.$2.any((e) => e.common) ? 0 : 1;
          if (ca != cb) return ca - cb;
          return a.$1.steps.length - b.$1.steps.length;
        });
        // した, いた : する, いる conjugués, pas 下 « dessous » ou 板 « planche ».
        if (isAllKana(surface) && options.first.$2.every((e) => e.kanji.isNotEmpty)) {
          final verb = options.indexWhere((o) => !o.$1.isRaw && _kanaVerbs.contains(o.$1.term));
          if (verb > 0) options.insert(0, options.removeAt(verb));
        }
      }
      final (cand, entries) = options.first;
      edges
          .putIfAbsent(i, () => [])
          .add(_Edge(i, len, surface, _word(surface, cand, entries), 0, cand: cand, entries: entries));
    }
    _addNames(text, edges);
    // Coûts, une fois toutes les arêtes connues (certaines règles regardent
    // les mots plus courts qui commencent au même endroit).
    for (final list in edges.values) {
      final lengths = {for (final e in list) e.len};
      for (final e in list) {
        if (e.entries.isEmpty) continue; // nom propre deviné : coût déjà fixé
        e.cost = wordCost(e.surface, e.word!, e.entries, shorterWordExists: lengths.contains(e.len - 1));
        // 喧嘩はやめなさい : は + やめなさい, pas はやめなさい (早める).
        if (e.start > 0 &&
            e.word!.aux.isNotEmpty &&
            e.word!.pos == 'verbe' &&
            _endParticles.contains(e.surface[0]) &&
            isAllKana(e.surface) &&
            !isAllKana(text[e.start - 1]) &&
            !isPunctuation(text[e.start - 1]) &&
            (edges[e.start + 1]?.any((x) => x.len == e.len - 1 && x.word?.pos == 'verbe') ?? false)) {
          e.cost += 10.5;
        }
      }
    }
    return edges;
  }

  /// Noms de personnes, absents du dictionnaire : « ゆうた » dans ゆうたくん,
  /// « 斉藤 » dans 斉藤先生. Sans cela, ils éclatent en morceaux sans rapport
  /// (ゆう + た). On ne les devine que devant くん, ちゃん, さん…
  void _addNames(String text, Map<int, List<_Edge>> edges) {
    bool isWord(int start, int len, {bool common = false}) =>
        edges[start]?.any((e) =>
            e.len == len && (e.cand?.isRaw ?? false) && (!common || e.entries.any((x) => x.common))) ??
        false;
    for (var end = 2; end < text.length; end++) {
      if (!_honorifics.any((h) => text.startsWith(h, end))) continue;
      // レオさん : tout le bloc de katakana, même si レオ existe aussi dans le
      // dictionnaire comme mot rare (la constellation du Lion).
      var k = end;
      while (k > 0 && isKatakana(text[k - 1])) {
        k--;
      }
      if (end - k > 1 && !isWord(k, end - k, common: true)) {
        final piece = text.substring(k, end);
        edges[k]?.removeWhere((e) => e.len == end - k);
        edges.putIfAbsent(k, () => []).add(_Edge(k, end - k, piece, _name(piece), 12));
      }
      for (var len = 2; len <= 4 && len <= end; len++) {
        final start = end - len;
        final piece = text.substring(start, end);
        final chars = piece.split('');
        final kana = chars.every(isHiragana);
        if (!kana && !chars.every(isKanji)) continue;
        // En hiragana, un prénom ne commence qu'au début de la phrase ou
        // après une particule (はみか n'est pas un prénom, みか si).
        final free = start == 0 || isPunctuation(text[start - 1]) || _beforeName.contains(text[start - 1]);
        if (kana && (!free || piece.startsWith('お') && !text.startsWith('さま', end) || !text.startsWith(_kanaHonorific, end))) continue;
        if (isWord(start, len)) continue;
        edges.putIfAbsent(start, () => []).add(_Edge(start, len, piece, _name(piece), 14.0 + 2 * len));
      }
    }
  }

  /// Le découpage le moins « cher » (programmation dynamique, comme le
  /// treillis de Sudachi ou MeCab, avec des coûts écrits à la main) : coût de
  /// chaque mot, plus coût de chaque voisinage (_linkCost).
  List<_Edge> _bestPath(String text, Map<int, List<_Edge>> edges) {
    final n = text.length;
    // ends[i] : les meilleurs chemins qui s'arrêtent à i, un par dernier mot
    // (le coût du mot suivant dépend de celui d'avant).
    final ends = List.generate(n + 1, (_) => <_Path>[]);
    ends[0].add(const _Path(null, 0, null));
    for (var i = 0; i < n; i++) {
      if (ends[i].isEmpty) continue;
      if (isPunctuation(text[i]) || _isDrawnOut(text, i)) {
        final p = _cheapest(ends[i], null);
        ends[i + 1].add(_Path(_Edge(i, 1, text[i], null, 0, skip: true), p.cost, p));
        if (isPunctuation(text[i])) continue;
      }
      // Inconnu du dictionnaire : un caractère seul (ou une suite de
      // katakana, souvent un mot étranger ou une onomatopée ; ou un nombre).
      // Un nombre garde ses unités : ３万８千, １０万.
      var j = i + 1;
      final number = isDigit(text[i]);
      bool same(String c) =>
          number ? isDigit(c) || _numberUnits.contains(c) : isKatakana(text[i]) && isKatakana(c);
      while (j < n && same(text[j])) {
        j++;
      }
      final unknownCost = number || j - i > 1 ? 12.0 : 30.0;
      // Un mot du dictionnaire de même longueur passe toujours avant
      // l'inconnu, même rare (カレー, カラオケ).
      final known = edges[i]?.any((e) => e.len == j - i) ?? false;
      final all = [
        for (final e in edges[i] ?? const <_Edge>[])
          if (e.len == j - i && e.len > 1 && isKatakana(text[i]) && e.cost > unknownCost) e..cost = unknownCost else e,
        if (!known) _Edge(i, j - i, text.substring(i, j), null, unknownCost),
      ];
      for (final e in all) {
        final p = _cheapest(ends[i], e);
        final end = i + e.len;
        var cost = p.cost + e.cost + _linkCost(p.last, e);
        // Une bulle « すまん！ » ou « わあ… » : si le mot, même rare, remplit
        // tout l'espace entre deux ponctuations, c'est bien lui.
        if (e.cand?.isRaw == true &&
            e.len > 1 &&
            isAllKana(e.surface) &&
            e.entries.any((x) => x.kanji.isEmpty && !x.common) &&
            (p.last == null || p.last!.skip) &&
            _gapAt(text, end)) {
          cost -= 15;
        }
        ends[end].add(_Path(e, cost, p));
      }
    }
    final path = <_Edge>[];
    for (_Path? p = _cheapest(ends[n], null); p?.last != null; p = p.previous) {
      if (!p!.last!.skip) path.add(p.last!);
    }
    return path.reversed.toList();
  }

  /// Le chemin le moins cher auquel accrocher [next]. À coût égal, celui dont
  /// le dernier mot est le plus long.
  _Path _cheapest(List<_Path> paths, _Edge? next) {
    var best = paths.first;
    var bestCost = double.infinity;
    for (final p in paths) {
      final c = p.cost + (next == null ? 0 : _linkCost(p.last, next));
      if (c < bestCost || (c == bestCost && (p.last?.len ?? 0) > (best.last?.len ?? 0))) {
        best = p;
        bestCost = c;
      }
    }
    return best;
  }

  bool _gapAt(String text, int i) => i >= text.length || isPunctuation(text[i]) || _isDrawnOut(text, i);

  /// Fin de mot étirée ou coupée net : よっ！, だよぉ…, ねー。 Ce signe seul
  /// n'est pas un mot, on le saute.
  bool _isDrawnOut(String text, int i) =>
      i > 0 && _drawnOut.contains(text[i]) && !isPunctuation(text[i - 1]) && _gapAt(text, i + 1);

  /// « べ、別に » : le début du mot suivant répété, parce que le personnage
  /// bégaie.
  bool _isStutter(String text, _Edge e, _Edge? next) {
    if (next == null || e.len != 1 || !isAllKana(e.surface)) return false;
    if (e.start > 0 && !isPunctuation(text[e.start - 1])) return false;
    if (next.start == e.start + 1) return false; // rien entre les deux
    final reading = next.word?.reading ?? toHiragana(next.surface);
    return reading.length > 1 && reading.startsWith(toHiragana(e.surface));
  }

  Word _stutter(String s) => Word(
      surface: s, reading: toHiragana(s), base: s, pos: 'bégaiement', grammar: 'début du mot suivant, répété (hésitation)', aux: const [], entries: const []);

  Word _name(String s) => Word(
      surface: s, reading: isAllKana(s) ? toHiragana(s) : '', base: s, pos: 'nom propre', grammar: 'sans doute le nom de quelqu\'un', aux: const [], entries: const []);

  Word _unknown(String s) =>
      Word(surface: s, reading: toHiragana(s), base: s, pos: '', aux: const [], entries: const []);

  Word _word(String surface, Candidate cand, List<StoredEntry> entries) {
    final ranked = rankEntries(entries, surface);
    final best = ranked.first;
    final base = cand.term;
    final pos = posFrench(best, surface, cand.types);
    return Word(
      surface: surface,
      reading: surfaceReading(surface, base, baseReading(best, base)),
      base: base,
      pos: pos,
      grammar: pos == 'auxiliaire' ? auxMeaning[surface] ?? '' : '',
      aux: [
        for (final s in cand.steps)
          if (s.form.isNotEmpty) AuxPart(surface: s.form, base: s.form, meaning: s.meaning),
      ],
      entries: [for (final e in ranked.take(3)) toDictEntry(e)],
    );
  }
}

/// Un mot possible du treillis : de [start], sur [len] caractères.
class _Edge {
  _Edge(
    this.start,
    this.len,
    this.surface,
    this.word,
    this.cost, {
    this.cand,
    this.entries = const [],
    this.skip = false,
  });
  final int start, len;
  final String surface;
  final Word? word; // null = inconnu du dictionnaire
  final Candidate? cand; // comment il a été déconjugué
  double cost;
  final List<StoredEntry> entries;
  final bool skip; // ponctuation sautée

  bool get isParticle => word?.pos == 'particule';
  /// Radical de verbe seul (食べ).
  bool get isStem => cand?.steps.length == 1 && cand!.steps.single.form.isEmpty;
}

/// Un découpage du début de la phrase : le dernier mot, le coût total, et le
/// chemin d'avant.
class _Path {
  const _Path(this.last, this.cost, this.previous);
  final _Edge? last;
  final double cost;
  final _Path? previous;
}

const _honorifics = ['くん', 'ちゃん', 'さん', 'さま', '君', '様', '先生', '先輩', '殿'];
final _kanaHonorific = RegExp('くん|ちゃん|さん|さま|先生|先輩');
const _beforeName = {'は', 'が', 'を', 'に', 'と', 'も', 'の', 'で', 'へ'};
const _drawnOut = 'っッーぁぃぅぇぉァィゥェォ';

// Se collent à un radical de verbe : 食べに行く, 読みはしない.
const _afterStemWords = {'に', 'は', 'も', 'や', 'つつ', 'そうだ', 'そう', 'そうな', 'そうに'};
// Conjonctions qui n'ouvrent qu'une phrase ; ailleurs, ce sont deux mots
// (電話すると, 下手ですから).
const _sentenceStarters = {'すると', 'ですから', 'だから', 'だが', 'ですが', 'だけど', 'ですけど', 'とすると'};
const _afterNaAdjective = {'な', 'に', 'だ', 'です', 'でした', 'だった', 'じゃない', 'じゃなかった'};

/// Coût du voisinage de deux mots (0 = rien à redire).
double _linkCost(_Edge? prev, _Edge next) {
  if (prev == null || prev.skip) return 0;
  var cost = 0.0;
  // Après が ou を vient un vrai mot : が + や + みました est faux (がやみました).
  if (prev.isParticle && (prev.surface == 'が' || prev.surface == 'を') && next.isParticle) cost += 12;
  // Avant を, un nom : も + を est faux (もも + を).
  if (next.surface == 'を' && prev.isParticle && prev.surface.length == 1 && prev.surface != 'の' && prev.surface != 'と' && prev.surface != 'か') {
    cost += 12;
  }
  if (prev.surface == 'でも' && next.surface == 'も') cost += 12; // 家 / で / もも
  if (prev.isStem && !_afterStemWords.contains(next.surface)) cost += 6;
  if (next.surface == 'で' && prev.surface.endsWith('ない')) cost += 6; // しない + で = しないで
  if (_sentenceStarters.contains(next.surface)) cost += 11;
  if (prev.entries.any((e) => e.allPos.any((p) => p.startsWith('adjectival nouns'))) && _afterNaAdjective.contains(next.surface)) cost -= 4;
  return cost;
}

// Noms « grammaticaux » (形式名詞), presque toujours écrits en kana.
// 雨が降る, 剣を抜く : un nom, une particule, un verbe.
final _phrase = RegExp('[^ぁ-ん][がをに].');
// Entrées du dictionnaire qui sont en fait deux mots.
const _neverWhole = {
  'ですか', 'ないか', 'だと', 'ませんか', 'ましょうか', 'ます', 'てる', 'てない', 'てく', //
};
// Verbes que l'on écrit d'habitude en kana, même s'ils ont un kanji.
const _kanaVerbs = {
  'する', 'いる', 'ある', 'なる', 'できる', 'くれる', 'もらう', 'あげる', 'やる', 'わかる', 'しまう', 'やめる', //
};

const _formalNouns = {'こと', 'もの', 'ところ', 'とこ', 'ため', 'よう', 'はず', 'わけ', 'つもり', 'まま', 'ほう', 'うち', 'とき'};
const _oneKana = {'だ', 'え', 'あ', 'ん'};
const _numberUnits = {'十', '百', '千', '万', '億'};
const _endParticles = {'は', 'が', 'を', 'に', 'で', 'も', 'と', 'の', 'へ', 'か'};
const _toolPos = ['particle', 'pre-noun', 'adverb', 'conjunction', 'auxiliary', 'copula'];
// « adverb » suivi d'une espace : seulement les catégories de JMdict, pas
// « adverbe » de Jibiki, qui l'accorde à trop de noms (いって = 一手).
const _grammarPos = ['particle', 'conjunction', 'auxiliary', 'copula', 'pronoun', 'adverb ', 'interjection ('];

/// Coût d'un mot (plus bas = préféré). Un mot vaut 10 : à défaut d'autre
/// règle, le découpage en moins de mots gagne (le plus long d'abord). Les
/// pénalités corrigent les pièges du « plus long mot » :
/// - mot rare (pas « courant » dans JMdict) : +5, +10 de plus s'il est écrit
///   en kana (はいい, からもう, があ sont des entrées rares qui avalent une
///   particule) ;
/// - un seul kana qui n'est pas un mot-outil : +5 ;
/// - mot écrit en kana alors qu'il s'écrit d'habitude en kanji : +3
///   (べに = 紅 ne doit pas casser 食べに), +11 s'il est conjugué ;
/// - expression figée de plusieurs mots : +5 par caractère après le 1er
///   (今日は, 何があっても : on préfère montrer les mots un par un) ;
/// - mot qui finit par une particule alors que le début est déjà un mot :
///   +12 (それは = それ + は, 今日は = 今日 + は), sauf mots-outils.
double wordCost(String surface, Word word, List<StoredEntry> entries, {required bool shorterWordExists}) {
  var cost = 10.0;
  final common = entries.any((e) => e.common);
  final kana = isAllKana(surface);
  if (!common) cost += kana ? 15 : 5;
  final pos = {for (final e in entries) ...e.allPos};
  var grammar = pos.any((p) => _grammarPos.any(p.startsWith));
  // Un kana seul n'est un mot-outil que s'il est de la liste (い ne l'est pas,
  // même si le dictionnaire connaît un vieux mot-outil い) ; à deux kana, il
  // faut une entrée sans kanji (いな = 否 ne compte pas).
  if (kana && surface.length == 1) grammar = particles.contains(surface) || _oneKana.contains(surface);
  // Particule composée (ので, には) : à égalité, on garde le mot d'avant
  // entier (もの / で plutôt que も / ので).
  if (grammar && surface.length > 1 && surface.split('').every(_endParticles.contains)) cost += 1;
  // Un seul kana qui serait un nom (い = 胃, こ = 子) : presque toujours un
  // morceau d'autre chose.
  if (kana && surface.length == 1 && !grammar) cost += 5;
  if (kana &&
      surface.length > 1 &&
      !grammar &&
      !_formalNouns.contains(surface) &&
      entries.every((e) => e.kanji.isNotEmpty)) {
    // Conjugué en kana, c'est encore plus suspect : からもう n'est pas 絡もう.
    cost += word.base == surface ? 3 : (_kanaVerbs.contains(word.base) ? 0 : (word.pos == 'adjectif en -i' ? 3 : 11));
  }
  final onlyExpression = entries.every(
    (e) => e.senses.every((s) => s.pos.every((p) => p.startsWith('expressions'))),
  );
  // でしょう, 行ってきます : courantes et traduites, elles s'apprennent d'un bloc.
  final everyday = common && entries.any((e) => e.common && (e.hasFrench || kana && e.kanji.isEmpty));
  if (onlyExpression && word.aux.isEmpty && !everyday) cost += 5.0 * (surface.length - 1);
  // 雨が降る, 剣を抜く : un nom, une particule, un verbe. Mot à mot, on apprend
  // plus. Sauf avec 気 (気がする « avoir l'impression »), incompréhensible ainsi.
  if (_phrase.hasMatch(surface) &&
      !surface.startsWith('気') &&
      pos.any((p) => p.startsWith('expression')) &&
      cost < 40) {
    cost += 6.0 * surface.length;
  }
  if (_neverWhole.contains(surface)) cost += 20;
  // Sauf mots courants écrits en kana : mots-outils (この, しか, まで,
  // ちょっと), mots sans kanji, noms « grammaticaux » (こと, もの). Un mot
  // en kana d'habitude écrit en kanji reste suspect (いか = 烏賊 dans はいいか).
  final kanaForKanji = entries.every((e) => e.kanji.isNotEmpty);
  final tool = pos.any((p) => _toolPos.any(p.startsWith));
  // 別に, 本当に, 特に : adverbes à part entière, avec leur propre sens.
  final adverbNi = common && surface.endsWith('に') && pos.any((p) => p.startsWith('adverb '));
  final exempt = _formalNouns.contains(surface) || adverbNi || (kana && common && (tool || !kanaForKanji));
  if (surface.length > 1 &&
      _endParticles.contains(surface[surface.length - 1]) &&
      shorterWordExists &&
      word.aux.isEmpty &&
      !exempt) {
    cost += 12;
  }
  return cost;
}

/// Classement (comme server/dictionary/lookup.py) : particule d'abord pour
/// les particules en kana, puis mot courant, puis entrée avec du français.
List<StoredEntry> rankEntries(List<StoredEntry> entries, String surface) {
  int score(StoredEntry e) =>
      (particles.contains(surface) && e.allPos.contains('particle') ? 4 : 0) +
      (e.common ? 2 : 0) +
      (e.hasFrench ? 1 : 0);
  // List.sort n'est pas stable : on garde l'ordre JMdict à égalité.
  final indexed = entries.indexed.toList()
    ..sort((a, b) {
      final d = score(b.$2) - score(a.$2);
      return d != 0 ? d : a.$1 - b.$1;
    });
  return [for (final (_, e) in indexed) e];
}

/// Lecture de la forme du dictionnaire : 食べる -> たべる.
String baseReading(StoredEntry e, String base) {
  if (e.kana.contains(base) || isAllKana(base)) return toHiragana(base);
  return toHiragana(e.kana.first);
}

/// Lecture de la forme écrite, à partir de celle du dictionnaire :
/// 食べられなかった + (食べる, たべる) -> たべられなかった. On garde la partie
/// commune en kanji (食べ), dont la lecture est たべ, et on recolle la fin.
String surfaceReading(String surface, String base, String readingOfBase) {
  if (surface == base) return isAllKana(surface) ? toHiragana(surface) : readingOfBase;
  var common = 0;
  while (common < surface.length && common < base.length && surface[common] == base[common]) {
    common++;
  }
  final dropped = base.length - common; // fin du mot du dico remplacée
  if (dropped > readingOfBase.length) return toHiragana(surface);
  return readingOfBase.substring(0, readingOfBase.length - dropped) + toHiragana(surface.substring(common));
}

/// Forme envoyée à l'écran (comme entry_to_dict côté serveur) : français
/// d'abord, anglais en secours, 5 sens au plus.
DictEntry toDictEntry(StoredEntry e, {int maxSenses = 5}) {
  final fr = e.senses.where((s) => s.lang == 'fre').toList();
  final chosen = fr.isNotEmpty ? fr : e.senses.where((s) => s.lang == 'eng').toList();
  return DictEntry(
    kanji: e.kanji,
    kana: e.kana,
    common: e.common,
    lang: fr.isNotEmpty ? 'fr' : 'en',
    senses: [for (final s in chosen.take(maxSenses)) Sense(glosses: s.glosses, pos: s.pos, source: s.source)],
  );
}
