// La v2 : tout le calcul sur le téléphone, sans le serveur du PC.
//
// Même contrat que ApiClient (ReadingEngine) : l'écran de lecture ne voit
// pas la différence. Chaque modèle est chargé au premier usage puis gardé
// en mémoire tant que l'appli est ouverte.

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Rect;

import '../api_client.dart' show ApiException;
import '../bubbles.dart';
import '../engine.dart';
import '../reading.dart';
import 'detect_decode.dart';
import 'image_prep.dart';
import 'model_files.dart';
import 'onnx_models.dart';
import 'segmenter.dart';
import 'sqlite_dict.dart';

class LocalEngine implements ReadingEngine {
  LocalEngine._();

  static final LocalEngine instance = LocalEngine._();

  late final _detector = _Lazy(() => _load('détecteur de bulles',
      (d) => Detector.load(d.file('detector.onnx'), d.file('detector.json'))));
  late final _ocr = _Lazy(() => _load('OCR',
      (d) => OcrModel.load(d.file('ocr_encoder.onnx'), d.file('ocr_decoder.onnx'), d.file('ocr.json'))));
  late final _translator = _Lazy(() => _load('traduction',
      (d) => Translator.load(d.file('mt_encoder.onnx'), d.file('mt_decoder.onnx'), d.file('mt.json'))));
  late final _segmenter = _Lazy(() => _load('dictionnaire',
      (d) async => Segmenter(await SqliteDict.open(d.file('dict.sqlite')))));

  // La dernière photo décodée : lire 10 bulles de la même page ne la
  // décode qu'une fois (une photo de 12 Mpx décodée pèse ~50 Mo).
  Uint8List? _photoBytes;
  ui.Image? _photo;

  // Un calcul sur la photo à la fois : tourner la page pendant une détection
  // libérerait sinon l'image que celle-ci est en train de lire.
  Future<void> _last = Future.value();

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<T> _load<T>(String part, Future<T> Function(ModelDir dir) load) async {
    final dir = await ModelDir.find();
    if (dir.missing().contains(part)) {
      throw ApiException('Il manque des fichiers de lecture ($part). '
          'Télécharge-les dans Profil > Réglages > Fichiers de lecture.');
    }
    try {
      return await load(dir);
    } catch (e) {
      throw ApiException('Impossible de charger le modèle « $part » : $e');
    }
  }

  Future<ui.Image> _decoded(Uint8List bytes) async {
    if (!identical(bytes, _photoBytes) || _photo == null) {
      _photo?.dispose();
      _photo = await decodePhoto(bytes);
      _photoBytes = bytes;
    }
    return _photo!;
  }

  @override
  Future<Detection> detect(Uint8List photo, {Rect? page}) => _inTurn(() => _detect(photo, page));

  Future<Detection> _detect(Uint8List photo, Rect? page) async {
    final t0 = DateTime.now();
    final det = await _detector.get();
    final image = await _decoded(photo);
    final pageRect = toPixels(page ?? const Rect.fromLTRB(0, 0, 1, 1), image);
    final rgba = await cropResize(image, pageRect, det.size, det.size);
    final t1 = DateTime.now();
    final (logits, boxes) = await det.run(rgbaToChw(rgba, det.size, det.size));
    final t2 = DateTime.now();
    final raw = decodeDetections(logits, boxes, pageRect.width, pageRect.height, det.labels,
        threshold: det.threshold);
    final bubbles = toBubbles(postprocess(raw, pageRect.width, pageRect.height), pageRect,
        image.width.toDouble(), image.height.toDouble());
    return Detection(bubbles: bubbles, timingsMs: {
      'prepare': _ms(t0, t1),
      'detect': _ms(t1, t2),
      'total': _ms(t0, DateTime.now()),
    });
  }

  @override
  Future<Reading> read(Uint8List photo, Rect box) => _inTurn(() => _read(photo, box));

  Future<Reading> _read(Uint8List photo, Rect box) async {
    final t0 = DateTime.now();
    final model = await _ocr.get();
    final image = await _decoded(photo);
    final s = model.imageSize;
    final rgba = await cropResize(image, toPixels(box, image), s, s);
    final text = await model.read(rgbaToChw(rgba, s, s, gray: true));
    final t1 = DateTime.now();
    final reading = await analyze(text);
    return Reading(text: reading.text, words: reading.words, timingsMs: {
      ...reading.timingsMs,
      'ocr': _ms(t0, t1),
      'total': _ms(t0, DateTime.now()),
    });
  }

  @override
  Future<Reading> analyze(String text) async => (await _segmenter.get()).analyze(text);

  @override
  Future<String> translate(String text) async => (await _translator.get()).translate(text);

  static double _ms(DateTime a, DateTime b) => b.difference(a).inMicroseconds / 1000;
}

/// Charge une seule fois ; après un échec (fichier absent…), on réessaiera.
class _Lazy<T> {
  _Lazy(this._make);

  final Future<T> Function() _make;
  Future<T>? _future;

  Future<T> get() => _future ??= _make().catchError((Object e, StackTrace s) {
        _future = null;
        return Future<T>.error(e, s);
      });
}
