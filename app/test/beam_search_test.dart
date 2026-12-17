import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/beam_search.dart';

// Petit « modèle » déterministe : les scores dépendent de toute la phrase
// déjà écrite, qu'il garde comme une mémoire (réordonnée par beamIdx, comme
// la mémoire K/V). Le même existe en Python (tests/test_mobile_reference.py) :
// les sorties attendues viennent de reference.beam_search.
const vocabSize = 7, eos = 0, start = 6;

DecoderStep toyModel(int seed) {
  var state = [
    [start],
  ];
  return (tokens, pos, beamIdx) async {
    final prev = [for (final i in beamIdx) state[i]];
    final seqs = [
      for (final (i, t) in tokens.indexed) pos > 0 ? [...prev[i], t] : [t],
    ];
    state = seqs;
    final logps = <List<double>>[], ids = <List<int>>[];
    for (final s in seqs) {
      var h = seed;
      for (final x in s) {
        h = (h * 31 + x + 1) % 1000003;
      }
      final logits = [
        for (var t = 0; t < vocabSize; t++) ((h * (t + 7)) % 97) / 10 + (t == eos ? 1.5 : 0),
      ];
      final m = logits.reduce(math.max);
      final z = m + math.log(logits.map((l) => math.exp(l - m)).reduce((a, b) => a + b));
      final pairs = [for (var t = 0; t < vocabSize; t++) (logits[t] - z, t)]
        ..sort((a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2.compareTo(b.$2));
      logps.add([for (final p in pairs) p.$1]);
      ids.add([for (final p in pairs) p.$2]);
    }
    return (logps, ids);
  };
}

Future<List<List<int>>> runAll(SearchSettings s) async =>
    [for (var seed = 0; seed < 6; seed++) await beamSearch(toyModel(seed), start, eos, 16, s)];

void main() {
  test('bannedTokens : pas de répétition de 3 morceaux', () {
    // « 1 2 3 … 1 2 » : écrire 3 recréerait « 1 2 3 ».
    expect(bannedTokens([1, 2, 3, 4, 1, 2], 3), {3});
    expect(bannedTokens([1, 2], 3), isEmpty);
    expect(bannedTokens([5, 5, 5], 0), isEmpty);
  });

  test('glouton : mêmes sorties que Python', () async {
    expect(await runAll(const SearchSettings(numBeams: 1, maxLength: 12)), [
      [6, 2, 1, 3], [3, 3, 3, 4, 4, 6, 3], <int>[], [6, 6, 6], [4, 6], <int>[], //
    ]);
  });

  test('faisceau façon manga-ocr : mêmes sorties que Python', () async {
    const s = SearchSettings(
        numBeams: 4, noRepeatNgramSize: 3, lengthPenalty: 2.0, earlyStopping: true, maxLength: 12);
    expect(await runAll(s), [
      [6, 2, 1, 3], [3, 3, 3, 1, 2], <int>[], [5], [4, 6], [6, 6], //
    ]);
  });

  test('faisceau façon opus-mt (fin forcée) : mêmes sorties que Python', () async {
    const s = SearchSettings(numBeams: 4, maxLength: 12, forcedEos: true);
    expect(await runAll(s), [
      [6, 2, 1, 3], [3, 3, 3, 4, 4, 6, 3, 6, 3, 2], <int>[], [6, 6, 6, 5], [4, 6], <int>[], //
    ]);
  });

  test('SearchSettings.fromJson', () {
    final s = SearchSettings.fromJson({
      'num_beams': 4, 'no_repeat_ngram_size': 3, 'length_penalty': 2, //
      'early_stopping': true, 'max_length': 300, 'forced_eos': false,
    });
    expect((s.numBeams, s.noRepeatNgramSize, s.lengthPenalty, s.earlyStopping, s.maxLength),
        (4, 3, 2.0, true, 300));
    expect(SearchSettings.fromJson(null).numBeams, 1);
  });
}
