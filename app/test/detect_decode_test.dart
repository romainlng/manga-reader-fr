import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/detect_decode.dart';

const labels = ['bubble', 'text_bubble', 'text_free'];

void main() {
  test('seuil et passage en pixels (comme decode_detections en Python)', () {
    final logit = math.log(0.9 / 0.1); // sigmoïde = 0,9
    final out = decodeDetections(
      [-9, logit, -9, -9, -9, -9],
      [0.5, 0.5, 0.2, 0.4, 0.1, 0.1, 0.1, 0.1],
      1000, 2000, labels,
    );
    expect(out, hasLength(1));
    expect(out.single.rect, const Rect.fromLTRB(400, 600, 600, 1400));
    expect(out.single.kind, 'text_bubble');
    expect(out.single.score, closeTo(0.9, 1e-9));
  });

  test('postprocess : garde le texte, retire doublons, ordre droite -> gauche', () {
    final raw = [
      const RawBox(Rect.fromLTRB(0, 0, 100, 100), 0.9, 'text_bubble'), // à gauche
      const RawBox(Rect.fromLTRB(500, 10, 600, 110), 0.8, 'text_free'), // à droite
      const RawBox(Rect.fromLTRB(502, 12, 598, 108), 0.5, 'text_bubble'), // doublon
      const RawBox(Rect.fromLTRB(200, 0, 300, 100), 0.95, 'bubble'), // contour : ignoré
      const RawBox(Rect.fromLTRB(300, 500, 400, 600), 0.3, 'text_bubble'), // trop peu sûr
    ];
    final out = postprocess(raw, 1000, 1000);
    expect(out.map((b) => b.kind), ['text_free', 'text_bubble']);
    // Marge de 10 % du petit côté (100 px -> 10 px), bornée à l'image.
    expect(out.last.rect, const Rect.fromLTRB(0, 0, 110, 110));
  });

  test('cadres d\'une page recadrée -> fractions de la photo', () {
    final b = toBubbles(
      [const RawBox(Rect.fromLTRB(0, 0, 50, 100), 0.9, 'text_bubble')],
      const Rect.fromLTRB(100, 0, 600, 1000), 1000, 1000,
    );
    expect(b.single.box, const Rect.fromLTRB(0.1, 0, 0.15, 0.1));
  });
}
