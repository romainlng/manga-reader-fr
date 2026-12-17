// Les trois modèles ONNX qui tournent sur le téléphone (ONNX Runtime, via
// le paquet flutter_onnxruntime, licence MIT).
//
// - Detector  : RT-DETR-v2, page -> cadres de texte ;
// - OcrModel  : manga-ocr, image d'une bulle -> texte japonais ;
// - Translator: opus-mt-ja-fr, japonais -> français.
//
// L'OCR et la traduction sont des encodeurs-décodeurs : la boucle
// « un morceau à la fois » (decode, avec la recherche en faisceau de
// beam_search.dart) est ici, en Dart. Le pourquoi du découpage en deux
// graphes et de la mémoire K/V est expliqué dans server/mobile/decoders.py.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'beam_search.dart';
import 'text_tools.dart';

final _ort = OnnxRuntime();

Future<OrtSession> _open(String path) => _ort.createSession(
      path,
      // 4 fils de calcul : les 4 grands cœurs du processeur du téléphone.
      options: OrtSessionOptions(intraOpNumThreads: 4),
    );

/// Ouvre un pas de décodeur et vérifie qu'il vient du bon export (entrée
/// beam_idx, ajoutée avec la recherche en faisceau).
Future<OrtSession> _openDecoder(String path) async {
  final session = await _open(path);
  if (!session.inputNames.contains('beam_idx')) {
    await session.close();
    throw StateError('Modèles d\'une ancienne version : sur le PC, git pull, '
        'python scripts/export_mobile.py ocr mt, puis .\\scripts\\push_models.ps1');
  }
  return session;
}

/// Lit un gros JSON (vocabulaire) hors du fil de l'interface.
Future<Map<String, dynamic>> _readJson(String path) =>
    Isolate.run(() => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>);

Future<List<double>> _floats(OrtValue v) async =>
    [for (final x in await v.asFlattenedList()) (x as num).toDouble()];

Future<void> _disposeAll(Iterable<OrtValue?> values) async {
  for (final v in values) {
    await v?.dispose();
  }
}

// ---------------------------------------------------------------- détecteur

class Detector {
  Detector._(this._session, this.size, this.labels, this.threshold);

  final OrtSession _session;
  final int size; // 640 : la page est redimensionnée en size x size
  final List<String> labels; // bubble, text_bubble, text_free
  final double threshold;

  static Future<Detector> load(String onnx, String json) async {
    final info = await _readJson(json);
    return Detector._(
      await _open(onnx),
      info['size'] as int,
      List<String>.from(info['labels'] as List),
      (info['threshold'] as num).toDouble(),
    );
  }

  /// [pixels] : tenseur [1, 3, size, size] de 0 à 1. Renvoie (logits, boxes) à plat.
  Future<(List<double>, List<double>)> run(Float32List pixels) async {
    final input = await OrtValue.fromList(pixels, [1, 3, size, size]);
    final out = await _session.run({'pixels': input});
    try {
      return (await _floats(out['logits']!), await _floats(out['boxes']!));
    } finally {
      await _disposeAll([input, ...out.values]);
    }
  }
}

// ---------------------------------------------------------------- encodeur-décodeur

/// Dimensions de la mémoire du décodeur (lues dans ocr.json / mt.json).
class DecoderInfo {
  DecoderInfo(Map<String, dynamic> j)
      : layers = j['layers'] as int,
        heads = j['heads'] as int,
        headDim = j['head_dim'] as int,
        maxLen = j['max_len'] as int,
        start = j['start'] as int,
        eos = j['eos'] as int,
        special = {for (final i in j['special'] as List) i as int},
        search = SearchSettings.fromJson(j['search'] as Map<String, dynamic>?);

  final int layers, heads, headDim, maxLen, start, eos;
  final Set<int> special;
  final SearchSettings search; // absent (ancien export) : glouton

  List<int> get memoryShape => [layers, 1, heads, maxLen, headDim];
}

/// La boucle de génération : à chaque pas, le décodeur ONNX reçoit le
/// dernier morceau de chaque phrase en cours et renvoie leurs meilleurs
/// morceaux suivants ; beamSearch choisit les phrases à garder. Même boucle
/// que ort_generate dans server/mobile/export.py.
Future<List<int>> decode(OrtSession decoder, OrtValue crossK, OrtValue crossV, DecoderInfo info) async {
  // Mémoire vide pour UNE phrase : le premier pas n'en a qu'une ; ensuite
  // le décodeur la recopie pour chaque phrase gardée (entrée beam_idx).
  final zeros = Float32List(info.memoryShape.reduce((a, b) => a * b));
  var selfK = await OrtValue.fromList(zeros, info.memoryShape);
  var selfV = await OrtValue.fromList(zeros, info.memoryShape);

  Future<StepResult> step(List<int> tokens, int pos, List<int> beamIdx) async {
    final n = tokens.length;
    final tok = await OrtValue.fromList(Int64List.fromList(tokens), [n, 1]);
    final p = await OrtValue.fromList(Int64List.fromList([pos]), [1]);
    final idx = await OrtValue.fromList(Int64List.fromList(beamIdx), [n]);
    final res = await decoder.run({
      'token': tok,
      'pos': p,
      'beam_idx': idx,
      'self_k': selfK,
      'self_v': selfV,
      'cross_k': crossK,
      'cross_v': crossV,
    });
    // L'ancienne mémoire est remplacée par la nouvelle (restée côté natif :
    // on ne la recopie pas en Dart, seuls les meilleurs morceaux reviennent).
    await _disposeAll([tok, p, idx, selfK, selfV]);
    selfK = res['new_self_k']!;
    selfV = res['new_self_v']!;
    final logp = await _floats(res['top_logp']!);
    final ids = [for (final x in await res['top_ids']!.asFlattenedList()) (x as num).toInt()];
    await _disposeAll([res['top_logp'], res['top_ids']]);
    final top = logp.length ~/ n;
    return (
      [for (var b = 0; b < n; b++) logp.sublist(b * top, (b + 1) * top)],
      [for (var b = 0; b < n; b++) ids.sublist(b * top, (b + 1) * top)],
    );
  }

  try {
    return await beamSearch(step, info.start, info.eos, info.maxLen, info.search);
  } finally {
    await _disposeAll([selfK, selfV]);
  }
}

// ---------------------------------------------------------------- OCR

class OcrModel {
  OcrModel._(this._encoder, this._decoder, this.info, this.vocab, this.imageSize);

  final OrtSession _encoder, _decoder;
  final DecoderInfo info;
  final List<String> vocab;
  final int imageSize; // 224

  static Future<OcrModel> load(String encoder, String decoder, String json) async {
    final j = await _readJson(json);
    return OcrModel._(await _open(encoder), await _openDecoder(decoder), DecoderInfo(j),
        List<String>.from(j['vocab'] as List), j['image_size'] as int);
  }

  /// [pixels] : bulle en niveaux de gris, tenseur [1, 3, 224, 224] de 0 à 1.
  Future<String> read(Float32List pixels) async {
    final input = await OrtValue.fromList(pixels, [1, 3, imageSize, imageSize]);
    final enc = await _encoder.run({'pixels': input});
    try {
      final ids = await decode(_decoder, enc['cross_k']!, enc['cross_v']!, info);
      return ocrPostprocess(ocrDecode(ids, vocab, info.special));
    } finally {
      await _disposeAll([input, ...enc.values]);
    }
  }
}

// ---------------------------------------------------------------- traduction

class Translator {
  Translator._(this._encoder, this._decoder, this.info, this.scores, this.vocab, this.tokens, this.unk,
      this.maxPiece);

  final OrtSession _encoder, _decoder;
  final DecoderInfo info;
  final Map<String, double> scores; // morceaux japonais SentencePiece -> score
  final Map<String, int> vocab; // morceau -> numéro
  final List<String> tokens; // numéro -> morceau
  final int unk, maxPiece;

  static Future<Translator> load(String encoder, String decoder, String json) async {
    final j = await _readJson(json);
    final scores = {
      for (final e in (j['pieces'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble(),
    };
    final tokens = List<String>.from(j['tokens'] as List);
    return Translator._(
      await _open(encoder),
      await _openDecoder(decoder),
      DecoderInfo(j),
      scores,
      {for (final (i, t) in tokens.indexed) if (t.isNotEmpty) t: i},
      tokens,
      j['unk'] as int,
      scores.keys.fold<int>(1, (m, p) => p.runes.length > m ? p.runes.length : m),
    );
  }

  Future<String> translate(String text) async {
    final ids = marianEncode(cleanForTranslation(text), scores, vocab,
        unkId: unk, eosId: info.eos, maxPieceLength: maxPiece);
    final input = await OrtValue.fromList(Int64List.fromList(ids), [1, ids.length]);
    final enc = await _encoder.run({'input_ids': input});
    try {
      final out = await decode(_decoder, enc['cross_k']!, enc['cross_v']!, info);
      return marianDecode(out, tokens, info.special);
    } finally {
      await _disposeAll([input, ...enc.values]);
    }
  }
}
