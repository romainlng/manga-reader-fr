// Sorties brutes du détecteur RT-DETR -> bulles propres, dans l'ordre de
// lecture. Traduction en Dart de server/bubbles.py (postprocess) et de
// server/mobile/reference.py (decode_detections).
//
// Dart pur : testé par test/detect_decode_test.dart.

import 'dart:math' as math;
import 'dart:ui' show Rect;

import '../bubbles.dart';

const textKinds = {'text_bubble', 'text_free'};
const minScore = 0.4; // comme MIN_SCORE côté serveur

/// Un cadre en pixels de la page.
class RawBox {
  const RawBox(this.rect, this.score, this.kind);
  final Rect rect;
  final double score;
  final String kind;
}

double _sigmoid(double x) => 1 / (1 + math.exp(-x));

/// [logits] : 300 requêtes x classes (à plat) ; [boxes] : 300 x 4 (à plat),
/// en (centre x, centre y, largeur, hauteur), fractions de l'image.
List<RawBox> decodeDetections(List<double> logits, List<double> boxes, double width, double height,
    List<String> labels, {double threshold = 0.25}) {
  final k = labels.length;
  final out = <RawBox>[];
  for (var q = 0; q * k < logits.length; q++) {
    final cx = boxes[4 * q], cy = boxes[4 * q + 1], w = boxes[4 * q + 2], h = boxes[4 * q + 3];
    for (var c = 0; c < k; c++) {
      final score = _sigmoid(logits[q * k + c]);
      if (score < threshold) continue;
      out.add(RawBox(
        Rect.fromLTRB((cx - w / 2) * width, (cy - h / 2) * height, (cx + w / 2) * width, (cy + h / 2) * height),
        score,
        labels[c],
      ));
    }
  }
  return out;
}

double _area(Rect r) => math.max(0, r.width) * math.max(0, r.height);

double iou(Rect a, Rect b) {
  final i = a.intersect(b);
  if (i.width <= 0 || i.height <= 0) return 0;
  final inter = i.width * i.height;
  return inter / (_area(a) + _area(b) - inter);
}

double _insideRatio(Rect small, Rect big) {
  final i = small.intersect(big);
  if (i.width <= 0 || i.height <= 0 || _area(small) == 0) return 0;
  return i.width * i.height / _area(small);
}

/// Un seul cadre par texte : on garde le plus sûr (voir remove_duplicates).
List<RawBox> removeDuplicates(List<RawBox> boxes, {double overlap = 0.6}) {
  final kept = <RawBox>[];
  for (final b in [...boxes]..sort((a, b) => b.score.compareTo(a.score))) {
    if (kept.every((k) => iou(b.rect, k.rect) < overlap && _insideRatio(b.rect, k.rect) < 0.8)) {
      kept.add(b);
    }
  }
  return kept;
}

/// Ordre de lecture japonais : rangées de haut en bas, de droite à gauche
/// dans chaque rangée (voir reading_order côté serveur).
List<RawBox> readingOrder(List<RawBox> boxes) {
  var rest = [...boxes]..sort((a, b) => a.rect.top.compareTo(b.rect.top));
  final ordered = <RawBox>[];
  while (rest.isNotEmpty) {
    final top = rest.first.rect;
    final limit = top.top + top.height / 2;
    final row = rest.where((b) => b.rect.top < limit).toList()
      ..sort((a, b) => b.rect.center.dx.compareTo(a.rect.center.dx));
    ordered.addAll(row);
    rest = rest.where((b) => b.rect.top >= limit).toList();
  }
  return ordered;
}

/// Petite marge autour du texte : manga-ocr lit mieux ainsi.
RawBox pad(RawBox b, double width, double height, {double ratio = 0.1}) {
  final m = ratio * math.min(b.rect.width, b.rect.height);
  return RawBox(
    Rect.fromLTRB(math.max(0, b.rect.left - m), math.max(0, b.rect.top - m),
        math.min(width, b.rect.right + m), math.min(height, b.rect.bottom + m)),
    b.score,
    b.kind,
  );
}

/// Cadres bruts -> zones de texte propres, avec marge, dans l'ordre de lecture.
List<RawBox> postprocess(List<RawBox> raw, double width, double height) {
  final text = [
    for (final b in raw)
      if (textKinds.contains(b.kind) && b.score >= minScore && _area(b.rect) > 0) b,
  ];
  return readingOrder([for (final b in removeDuplicates(text)) pad(b, width, height)]);
}

/// Cadres trouvés dans la page [page] (pixels de la page) -> bulles en
/// fractions de la photo entière ([photoW] x [photoH] pixels).
List<Bubble> toBubbles(List<RawBox> boxes, Rect page, double photoW, double photoH) => [
      for (final b in boxes)
        Bubble(
          box: Rect.fromLTRB(
            ((b.rect.left + page.left) / photoW).clamp(0.0, 1.0),
            ((b.rect.top + page.top) / photoH).clamp(0.0, 1.0),
            ((b.rect.right + page.left) / photoW).clamp(0.0, 1.0),
            ((b.rect.bottom + page.top) / photoH).clamp(0.0, 1.0),
          ),
          score: b.score,
          kind: b.kind,
        ),
    ];
