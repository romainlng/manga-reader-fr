// Recherche en faisceau (« beam search »), comme model.generate de
// transformers : la même boucle que beam_search dans
// server/mobile/reference.py (les tests vérifient les mêmes sorties).
//
// Au lieu de garder à chaque pas LE morceau le plus probable (« glouton »),
// on garde les K meilleures phrases en cours. Exemple avec K = 2 :
//   pas 1 : « お » (-0,1) et « あ » (-2,0)
//   pas 2 : « お前 » (-0,3), « お ま » (-1,9), « あの » (-2,2)… -> on garde les 2 premières
// Une phrase qui se termine (morceau de fin) rejoint les phrases finies, avec
// un score divisé par longueur ^ lengthPenalty (sinon les phrases courtes
// gagneraient toujours). La meilleure phrase finie est la réponse.

import 'dart:math' as math;

/// Réglages de recherche (champ « search » de ocr.json / mt.json, lus par
/// scripts/export_mobile.py dans la configuration du modèle).
class SearchSettings {
  const SearchSettings({
    this.numBeams = 1,
    this.noRepeatNgramSize = 0,
    this.lengthPenalty = 1.0,
    this.earlyStopping = false,
    this.maxLength,
    this.forcedEos = false,
  });

  factory SearchSettings.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const SearchSettings();
    return SearchSettings(
      numBeams: (j['num_beams'] as int?) ?? 1,
      noRepeatNgramSize: (j['no_repeat_ngram_size'] as int?) ?? 0,
      lengthPenalty: ((j['length_penalty'] as num?) ?? 1.0).toDouble(),
      earlyStopping: j['early_stopping'] == true,
      maxLength: j['max_length'] as int?,
      forcedEos: j['forced_eos'] == true,
    );
  }

  /// K : nombre de phrases gardées à chaque pas (1 = glouton).
  final int numBeams;

  /// Interdit de réécrire une suite de n morceaux déjà écrite (0 = pas de règle).
  final int noRepeatNgramSize;

  final double lengthPenalty;

  /// true : on s'arrête dès que K phrases sont finies.
  final bool earlyStopping;

  /// Longueur maximale, morceau de départ compris (null = taille de la mémoire).
  final int? maxLength;

  /// Marian : le dernier morceau permis est forcément la fin de texte.
  final bool forcedEos;
}

/// Résultat d'un pas de décodeur, pour chaque phrase en cours : ses meilleurs
/// morceaux suivants (log-probabilités et numéros, du meilleur au moins bon).
typedef StepResult = (List<List<double>> logp, List<List<int>> ids);

/// Un pas de décodeur : derniers morceaux des phrases, position, et pour
/// chacune la phrase du pas d'avant dont elle descend (pour la mémoire).
typedef DecoderStep = Future<StepResult> Function(List<int> tokens, int pos, List<int> beamIdx);

/// Morceaux interdits après [seq] par la règle « pas de répétition de n
/// morceaux » : ceux qui recréeraient une suite de n morceaux déjà écrite.
Set<int> bannedTokens(List<int> seq, int n) {
  if (n <= 0 || seq.length + 1 < n) return {};
  final prefix = seq.sublist(seq.length - n + 1);
  final banned = <int>{};
  for (var i = 0; i + n <= seq.length; i++) {
    var same = true;
    for (var j = 0; j < n - 1; j++) {
      if (seq[i + j] != prefix[j]) {
        same = false;
        break;
      }
    }
    if (same) banned.add(seq[i + n - 1]);
  }
  return banned;
}

class _Beam {
  _Beam(this.seq, this.score);
  final List<int> seq;
  final double score;
}

class _Cand {
  _Cand(this.score, this.beam, this.token);
  final double score;
  final int beam, token;
}

/// Lance la recherche et renvoie les morceaux écrits (sans départ ni fin).
/// [maxLen] : taille de la mémoire du décodeur (nombre de pas possibles).
Future<List<int>> beamSearch(DecoderStep run, int start, int eos, int maxLen, SearchSettings s) async {
  final k = math.max(1, s.numBeams);
  final limit = math.min(s.maxLength ?? maxLen + 1, maxLen + 1);
  var beams = [_Beam([start], 0)];
  var parents = [0];
  var finished = <_Beam>[]; // score déjà divisé par la pénalité de longueur
  for (var pos = 0; pos < maxLen; pos++) {
    final (logp, ids) = await run([for (final b in beams) b.seq.last], pos, parents);
    final newLen = beams.first.seq.length + 1;
    final cands = <_Cand>[];
    if (s.forcedEos && newLen >= limit) {
      for (final (b, beam) in beams.indexed) {
        cands.add(_Cand(beam.score, b, eos));
      }
    } else {
      for (final (b, beam) in beams.indexed) {
        final banned = bannedTokens(beam.seq, s.noRepeatNgramSize);
        for (var i = 0; i < ids[b].length; i++) {
          final v = logp[b][i];
          if (v == double.negativeInfinity || banned.contains(ids[b][i])) continue;
          cands.add(_Cand(beam.score + v, b, ids[b][i]));
        }
      }
    }
    // Tri stable, comme sorted() en Python : à égalité, l'ordre d'arrivée.
    _stableSortDesc(cands, (c) => c.score);
    final nextBeams = <_Beam>[];
    final nextParents = <int>[];
    for (var rank = 0; rank < cands.length && rank < 2 * k; rank++) {
      final c = cands[rank];
      final seq = [...beams[c.beam].seq, c.token];
      if (c.token == eos || newLen >= limit) {
        if (rank < k && !(s.earlyStopping && finished.length >= k)) {
          finished.add(_Beam(seq, c.score / math.pow(newLen - 1, s.lengthPenalty)));
        }
      } else if (nextBeams.length < k) {
        nextBeams.add(_Beam(seq, c.score));
        nextParents.add(c.beam);
      }
    }
    finished = _bestFirst(finished).take(k).toList();
    if (nextBeams.isEmpty) break;
    if (finished.length >= k) {
      final bestPossible = nextBeams.first.score / math.pow(newLen - 1, s.lengthPenalty);
      if (s.earlyStopping || bestPossible <= finished.last.score) break;
    }
    beams = nextBeams;
    parents = nextParents;
  }
  final best = finished.isNotEmpty ? finished.first.seq : beams.first.seq;
  return [for (final t in best.skip(1)) if (t != eos) t];
}

List<_Beam> _bestFirst(List<_Beam> list) {
  final out = [...list];
  _stableSortDesc(out, (b) => b.score);
  return out;
}

/// Tri par score décroissant, STABLE (List.sort de Dart ne l'est pas).
void _stableSortDesc<T>(List<T> list, double Function(T) key) {
  final indexed = [for (final (i, x) in list.indexed) (i, x)];
  indexed.sort((a, b) {
    final c = key(b.$2).compareTo(key(a.$2));
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  for (var i = 0; i < list.length; i++) {
    list[i] = indexed[i].$2;
  }
}
