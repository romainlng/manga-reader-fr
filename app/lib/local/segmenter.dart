// Découpage d'une phrase en mots + recherche dans le dictionnaire, sur le
// téléphone (remplace Sudachi et server/pipeline.py).
//
// Méthode « le mot le plus long du dictionnaire » :
//   1. à la position i, on essaie le morceau le plus long possible
//      (jusqu'à 12 caractères), puis de plus en plus court ;
//   2. chaque morceau est déconjugué (deinflect.dart) : 食べられなかった
//      propose 食べる, 食べられる… ;
//   3. le premier morceau qui existe dans le dictionnaire, avec le bon type
//      (un verbe v1 pour une règle de verbe v1), devient un mot ; on avance
//      de sa longueur.
// C'est ce que font les extensions de lecture (Yomitan, 10ten). Moins fin
// que Sudachi (pas de modèle statistique) : un mot composé rare du
// dictionnaire peut « avaler » une particule. La correction du texte à la
// main reste possible dans l'appli.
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
  'は', 'が', 'を', 'に', 'で', 'と', 'も', 'の', 'へ', 'や', 'か', 'よ', 'ね', 'な',
  'わ', 'ぞ', 'ぜ', 'さ', 'から', 'まで', 'より', 'けど', 'って', 'しか', 'だけ', 'ばかり',
  'など', 'こそ', 'でも', 'ので', 'のに', 'じゃ', 'ってば', 'かな', 'かしら', 'よね',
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
    final words = <Word>[];
    var i = 0;
    while (i < text.length) {
      if (isPunctuation(text[i])) {
        i++;
        continue;
      }
      final match = await _longestMatch(text, i);
      if (match == null) {
        // Inconnu du dictionnaire : un caractère seul (ou une suite de
        // katakana, souvent un mot étranger ou une onomatopée).
        var j = i + 1;
        if (isKatakana(text[i])) {
          while (j < text.length && isKatakana(text[j])) {
            j++;
          }
        }
        final s = text.substring(i, j);
        words.add(Word(surface: s, reading: toHiragana(s), base: s, pos: '', aux: const [], entries: const []));
        i = j;
      } else {
        words.add(match.$1);
        i += match.$2;
      }
    }
    final ms = DateTime.now().difference(t0).inMicroseconds / 1000;
    return Reading(text: text, words: words, timingsMs: {'segment': ms});
  }

  /// Le plus long mot du dictionnaire qui commence en [start], et sa longueur.
  Future<(Word, int)?> _longestMatch(String text, int start) async {
    final maxLen = (text.length - start).clamp(0, _maxWordLength);
    // Tous les candidats de toutes les longueurs, en UNE requête.
    final byLength = <int, List<Candidate>>{};
    final forms = <String>{};
    for (var len = maxLen; len >= 1; len--) {
      final piece = text.substring(start, start + len);
      if (isPunctuation(piece[piece.length - 1])) continue;
      final cands = deinflect(piece);
      byLength[len] = cands;
      forms.addAll(cands.map((c) => c.term));
    }
    final found = await store.lookupForms(forms);
    for (var len = maxLen; len >= 1; len--) {
      final cands = byLength[len];
      if (cands == null) continue;
      final surface = text.substring(start, start + len);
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
      return (_word(surface, cand, entries), len);
    }
    return null;
  }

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
      aux: [for (final s in cand.steps) AuxPart(surface: s.form, base: s.form, meaning: s.meaning)],
      entries: [for (final e in ranked.take(3)) toDictEntry(e)],
    );
  }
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
    senses: [
      for (final s in chosen.take(maxSenses)) Sense(glosses: s.glosses, pos: s.pos, source: s.source),
    ],
  );
}
