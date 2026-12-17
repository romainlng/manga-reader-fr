// Préparer l'image pour les modèles : recadrer, redimensionner, mettre en
// tenseur (tableau de nombres).
//
// Le recadrage et le redimensionnement passent par le moteur de dessin de
// Flutter (Skia/Impeller, en code natif) : beaucoup plus rapide que de
// parcourir 12 millions de pixels en Dart. Le reste (pixels -> tenseur) est
// en Dart pur, testé par test/image_prep_test.dart.

import 'dart:typed_data';
import 'dart:ui' as ui;

/// Décode la photo (rotation EXIF appliquée, comme à l'affichage).
Future<ui.Image> decodePhoto(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

/// Découpe [src] (en pixels) dans [image] et le redimensionne en [w] x [h].
/// Renvoie les pixels RGBA (4 octets par pixel, ligne par ligne).
Future<Uint8List> cropResize(ui.Image image, ui.Rect src, int w, int h) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  // FilterQuality.medium : moyenne des pixels lors d'une forte réduction
  // (sinon on saute des pixels et les traits fins disparaissent).
  canvas.drawImageRect(image, src, ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium);
  final small = await recorder.endRecording().toImage(w, h);
  final data = await small.toByteData(format: ui.ImageByteFormat.rawRgba);
  small.dispose();
  return data!.buffer.asUint8List();
}

/// RGBA -> tenseur [1, 3, h, w] (canaux séparés : tout le rouge, puis tout
/// le vert, puis tout le bleu), valeurs de 0 à 1.
Float32List rgbaToChw(Uint8List rgba, int w, int h, {bool gray = false}) {
  final n = w * h;
  final out = Float32List(3 * n);
  for (var i = 0; i < n; i++) {
    final r = rgba[4 * i], g = rgba[4 * i + 1], b = rgba[4 * i + 2];
    if (gray) {
      // Même formule que PIL (convert('L')) : l'œil voit mieux le vert.
      final l = (r * 299 + g * 587 + b * 114) / 1000 / 255;
      out[i] = l;
      out[n + i] = l;
      out[2 * n + i] = l;
    } else {
      out[i] = r / 255;
      out[n + i] = g / 255;
      out[2 * n + i] = b / 255;
    }
  }
  return out;
}

/// Cadre en fractions (0 à 1) -> cadre en pixels de l'image.
ui.Rect toPixels(ui.Rect fractions, ui.Image image) => ui.Rect.fromLTRB(
      fractions.left * image.width,
      fractions.top * image.height,
      fractions.right * image.width,
      fractions.bottom * image.height,
    );
