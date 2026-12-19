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

/// Catégorie française du mot, d'après le 1er sens JMdict.
String posFrench(StoredEntry e, String surface) {
  if (particles.contains(surface) && e.allPos.contains('particle')) return 'particule';
  final pos = e.senses.isEmpty ? const <String>[] : e.senses.first.pos;
  bool has(String prefix) => pos.any((p) => p.startsWith(prefix));
  if (has('copula') || has('auxiliary')) return 'auxiliaire';
  if (has('particle')) return 'particule';
  if (has('Ichidan') || has('Godan') || has('suru verb') || has('Kuru')) return 'verbe';
  if (has('adjective (keiyoushi)')) return 'adjectif en -i';
  if (has('adjectival nouns')) return 'adjectif en -na';
  if (has('pronoun')) return 'pronom';
  if (has('adverb')) return 'adverbe';
  if (has('conjunction')) return 'conjonction';
  if (has('interjection')) return 'interjection';
  if (has('pre-noun')) return 'déterminant';
  if (has('prefix')) return 'préfixe';
  if (has('suffix') || has('counter')) return 'suffixe';
  if (has('expressions')) return 'expression';
  return 'nom';
}

class Segmenter {
  Segmenter(this.store);

  final DictStore store;

  /// Découpe [text] et cherche chaque mot : même résultat que POST /analyze.
  Future<Reading> analyze(String text) async {
    final t0 = DateTime.now();
    final edges = await _edges(text);
    final words = <Word>[];
    for (final e in _bestPath(text, edges)) {
      words.add(e.word ?? _unknown(e.surface));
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
            if (c.isRaw || typesFromPos(e.allPos).intersection(c.types).isNotEmpty) e,
        ];
        if (entries.isNotEmpty) options.add((c, entries));
      }
      if (options.isEmpty) continue;
      // Préférer : un mot courant, puis le moins de règles appliquées.
      options.sort((a, b) {
        final ca = a.$2.any((e) => e.common) ? 0 : 1;
        final cb = b.$2.any((e) => e.common) ? 0 : 1;
        if (ca != cb) return ca - cb;
        return a.$1.steps.length - b.$1.steps.length;
      });
      final (cand, entries) = options.first;
      edges
          .putIfAbsent(i, () => [])
          .add(_Edge(i, len, surface, _word(surface, cand, entries), 0, entries: entries));
    }
    // Coûts, une fois toutes les arêtes connues (certaines règles regardent
    // les mots plus courts qui commencent au même endroit).
    for (final list in edges.values) {
      final lengths = {for (final e in list) e.len};
      for (final e in list) {
        e.cost = wordCost(e.surface, e.word!, e.entries, shorterWordExists: lengths.contains(e.len - 1));
      }
    }
    return edges;
  }

  /// Le découpage le moins « cher » (programmation dynamique, comme le
  /// treillis de Sudachi ou MeCab, avec des coûts écrits à la main).
  List<_Edge> _bestPath(String text, Map<int, List<_Edge>> edges) {
    final n = text.length;
    final best = List<double>.filled(n + 1, double.infinity);
    final back = List<_Edge?>.filled(n + 1, null);
    best[0] = 0;
    for (var i = 0; i < n; i++) {
      if (best[i] == double.infinity) continue;
      if (isPunctuation(text[i])) {
        if (best[i] < best[i + 1]) {
          best[i + 1] = best[i];
          back[i + 1] = _Edge(i, 1, text[i], null, 0, skip: true);
        }
        continue;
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
      final all = [...?edges[i], _Edge(i, j - i, text.substring(i, j), null, unknownCost)];
      for (final e in all) {
        final c = best[i] + e.cost;
        final end = i + e.len;
        // À coût égal, le mot le plus long gagne (comme avant).
        if (c < best[end] || (c == best[end] && back[end] != null && e.start < back[end]!.start)) {
          best[end] = c;
          back[end] = e;
        }
      }
    }
    final path = <_Edge>[];
    for (var k = n; k > 0;) {
      final e = back[k]!;
      if (!e.skip) path.add(e);
      k = e.start;
    }
    return path.reversed.toList();
  }

  Word _unknown(String s) =>
      Word(surface: s, reading: toHiragana(s), base: s, pos: '', aux: const [], entries: const []);

  Word _word(String surface, Candidate cand, List<StoredEntry> entries) {
    final ranked = rankEntries(entries, surface);
    final best = ranked.first;
    final base = cand.term;
    final pos = posFrench(best, surface);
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
    this.entries = const [],
    this.skip = false,
  });
  final int start, len;
  final String surface;
  final Word? word; // null = inconnu du dictionnaire
  double cost;
  final List<StoredEntry> entries;
  final bool skip; // ponctuation sautée
}

// Noms « grammaticaux » (形式名詞), presque toujours écrits en kana.
const _formalNouns = {'こと', 'もの', 'ところ', 'とこ', 'ため', 'よう', 'はず', 'わけ', 'つもり', 'まま', 'ほう', 'うち', 'とき'};
const _numberUnits = {'十', '百', '千', '万', '億'};
const _endParticles = {'は', 'が', 'を', 'に', 'で', 'も', 'と', 'の', 'へ', 'か'};
const _toolPos = ['particle', 'pre-noun', 'adverb', 'conjunction', 'auxiliary', 'copula'];
const _grammarPos = ['particle', 'conjunction', 'auxiliary', 'copula', 'pronoun', 'adverb', 'interjection'];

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
  final grammar = pos.any((p) => _grammarPos.any(p.startsWith));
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
    cost += word.base == surface ? 3 : 11;
  }
  final onlyExpression = entries.every(
    (e) => e.senses.every((s) => s.pos.every((p) => p.startsWith('expressions'))),
  );
  if (onlyExpression && word.aux.isEmpty) cost += 5.0 * (surface.length - 1);
  // Sauf mots courants écrits en kana : mots-outils (この, しか, まで,
  // ちょっと), mots sans kanji, noms « grammaticaux » (こと, もの). Un mot
  // en kana d'habitude écrit en kanji reste suspect (いか = 烏賊 dans はいいか).
  final kanaForKanji = entries.every((e) => e.kanji.isNotEmpty);
  final tool = pos.any((p) => _toolPos.any(p.startsWith));
  final exempt = _formalNouns.contains(surface) || (kana && common && (tool || !kanaForKanji));
  if (surface.length > 1 &&
      _endParticles.contains(surface[surface.length - 1]) &&
      shorterWordExists &&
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
