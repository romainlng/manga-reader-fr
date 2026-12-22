// Les petits dessins de l'appli, peints à la main (CustomPainter) dans le
// style v9 : un trait d'encre fin, des aplats pastel.
//   - FlameIcon : la flamme de la série de jours (remplace l'emoji 🔥) ;
//   - ShelfIcon : l'étagère du bouton Catalogue ;
//   - BadgeMedal : un badge en forme de médaille (rosette, hexagone,
//     écusson, étoile, rond), avec deux rubans et un signe au centre.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../badges.dart' show BadgeDef;
import 'cartoon.dart';

/// Orange de la flamme (plus franc que Pastel.flame, qui reste pour les fonds).
const flameOrange = Color(0xFFFF8A5B);

// ------------------------------------------------------------------ flamme

/// La flamme de la série, dessinée. [lit] = false : grise (série à zéro).
class FlameIcon extends StatelessWidget {
  const FlameIcon({super.key, this.size = 40, this.lit = true});

  final double size;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return SizedBox(
      // La flamme est un peu plus haute que large (100 x 120).
      width: size * 100 / 120,
      height: size,
      child: CustomPaint(
        painter: FlamePainter(
          line: lit ? Pastel.ink : c.mute,
          outer: lit ? flameOrange : c.soft,
          inner: lit ? Pastel.yellow : c.card,
        ),
      ),
    );
  }
}

class FlamePainter extends CustomPainter {
  FlamePainter({required this.line, required this.outer, required this.inner});

  final Color line, outer, inner;

  /// Le grand contour, dans une boîte de 100 x 120 : une langue de feu
  /// penchée à droite, avec une petite flammèche à gauche.
  static Path outerPath() => Path()
    ..moveTo(50, 117)
    ..cubicTo(24, 117, 8, 99, 10, 77)
    ..cubicTo(11, 61, 21, 50, 27, 36)
    ..cubicTo(31, 45, 35, 51, 42, 54)
    ..cubicTo(39, 35, 45, 16, 61, 3)
    ..cubicTo(62, 21, 75, 32, 84, 48)
    ..cubicTo(92, 63, 94, 76, 90, 89)
    ..cubicTo(85, 106, 71, 117, 50, 117)
    ..close();

  /// Le cœur de la flamme, plus clair.
  static Path innerPath() => Path()
    ..moveTo(50, 110)
    ..cubicTo(36, 110, 29, 100, 31, 89)
    ..cubicTo(33, 79, 43, 73, 49, 59)
    ..cubicTo(56, 71, 70, 80, 69, 93)
    ..cubicTo(68, 104, 60, 110, 50, 110)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 120);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..color = line;
    final outerP = outerPath(), innerP = innerPath();
    canvas.drawPath(outerP, Paint()..color = outer);
    canvas.drawPath(innerP, Paint()..color = inner);
    canvas.drawPath(innerP, stroke..strokeWidth = 3.5);
    canvas.drawPath(outerP, stroke..strokeWidth = 5);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlamePainter old) => old.line != line || old.outer != outer || old.inner != inner;
}

// ---------------------------------------------------------------- étagère

/// Le bouton du catalogue : trois livres debout, dont un penché, sur une
/// planche. Bien différent du livre ouvert de l'onglet Bibliothèque.
class ShelfIcon extends StatelessWidget {
  const ShelfIcon({super.key, this.size = 27});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _ShelfPainter());
}

class _ShelfPainter extends CustomPainter {
  const _ShelfPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = Pastel.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void book(double x, double top, double width, Color color) {
      final r = RRect.fromLTRBR(x, top, x + width, 19.4, const Radius.circular(0.9));
      canvas.drawRRect(r, Paint()..color = color);
      canvas.drawRRect(r, line);
      canvas.drawLine(Offset(x, top + 3.4), Offset(x + width, top + 3.4), line);
    }

    book(3.2, 5, 4.4, Colors.white);
    book(7.6, 7.4, 4.2, Pastel.yellow);
    canvas.save();
    canvas.translate(16.4, 19.4);
    canvas.rotate(-0.26); // penché sur ses voisins
    canvas.translate(-2, -19.9);
    book(0, 6, 4.2, Pastel.pink);
    canvas.restore();
    canvas.drawLine(const Offset(1.8, 20.2), const Offset(22.2, 20.2), line..strokeWidth = 1.8);
  }

  @override
  bool shouldRepaint(_ShelfPainter old) => false;
}

// ------------------------------------------------------------------ badges

enum MedalShape { rosette, hexagon, shield, star, circle }

/// Un badge-médaille. Au centre : [glyph] (un kana, un kanji ou un nombre),
/// ou la flamme si [flame] ; [caption] = petit nombre sous le signe.
/// [earned] = false : la médaille est grise et pâle.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({
    super.key,
    required this.shape,
    required this.color,
    this.ribbon = Pastel.pink,
    this.glyph,
    this.caption,
    this.flame = false,
    this.earned = true,
    this.size = 72,
  });

  /// La médaille d'un badge du Profil.
  BadgeMedal.of(BadgeDef badge, {super.key, this.earned = true, this.size = 72})
    : shape = badge.shape,
      color = badge.color,
      ribbon = badge.ribbon,
      glyph = badge.glyph,
      caption = badge.caption,
      flame = badge.flame;

  final MedalShape shape;
  final Color color, ribbon;
  final String? glyph, caption;
  final bool flame, earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final ink = earned ? Pastel.ink : c.mute;
    final inner = size * 0.4; // côté du carré qui reçoit le signe
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: MedalPainter(
                shape: shape,
                fill: earned ? color : c.soft,
                ribbon: earned ? ribbon : c.soft,
                line: ink,
                face: earned ? Colors.white : c.card,
                dashed: !earned,
              ),
            ),
          ),
          // Le centre de la médaille est un peu au-dessus du milieu (les
          // rubans dépassent en bas).
          Positioned(
            top: size * 0.42 - inner / 2,
            width: inner,
            height: inner,
            child: Opacity(
              opacity: earned ? 1 : 0.45,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 5,
                    child: FittedBox(
                      child: flame
                          ? FlameIcon(size: inner * 0.7, lit: earned)
                          : Text(
                              glyph ?? '',
                              style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 40, color: ink, height: 1.05),
                            ),
                    ),
                  ),
                  if (caption != null)
                    Expanded(
                      flex: 2,
                      child: FittedBox(
                        child: Text(
                          caption!,
                          style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 20, color: ink, height: 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MedalPainter extends CustomPainter {
  MedalPainter({
    required this.shape,
    required this.fill,
    required this.ribbon,
    required this.line,
    required this.face,
    this.dashed = false,
  });

  final MedalShape shape;
  final Color fill, ribbon, line, face;
  final bool dashed;

  /// Contour de la médaille, centré en [c], de rayon [r].
  static Path outline(MedalShape shape, Offset c, double r) {
    switch (shape) {
      case MedalShape.rosette:
        // Cercle à 12 festons.
        return _polar(c, (a) => r * (0.93 + 0.07 * math.cos(12 * a)), 96);
      case MedalShape.star:
        // Sceau à 10 pointes douces.
        return _polar(c, (a) => r * (0.86 + 0.14 * math.pow(math.cos(5 * a).abs(), 3)), 120, phase: -math.pi / 2);
      case MedalShape.circle:
        return Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.95));
      case MedalShape.hexagon:
        return _roundedPolygon([
          for (var i = 0; i < 6; i++)
            c + Offset(math.cos(math.pi / 6 + i * math.pi / 3), math.sin(math.pi / 6 + i * math.pi / 3)) * r,
        ], r * 0.16);
      case MedalShape.shield:
        final w = r * 0.92;
        return Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + w * 0.55, c.dy - r * 0.78, c.dx + w, c.dy - r * 0.8)
          ..cubicTo(c.dx + w * 1.02, c.dy + r * 0.1, c.dx + w * 0.7, c.dy + r * 0.7, c.dx, c.dy + r)
          ..cubicTo(c.dx - w * 0.7, c.dy + r * 0.7, c.dx - w * 1.02, c.dy + r * 0.1, c.dx - w, c.dy - r * 0.8)
          ..quadraticBezierTo(c.dx - w * 0.55, c.dy - r * 0.78, c.dx, c.dy - r)
          ..close();
    }
  }

  static Path _polar(Offset c, double Function(double) radius, int n, {double phase = 0}) {
    final path = Path();
    for (var i = 0; i <= n; i++) {
      final a = phase + i * 2 * math.pi / n;
      final p = c + Offset(math.cos(a), math.sin(a)) * radius(a - phase);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static Path _roundedPolygon(List<Offset> pts, double round) {
    final path = Path();
    final n = pts.length;
    for (var i = 0; i < n; i++) {
      final prev = pts[(i - 1 + n) % n], p = pts[i], next = pts[(i + 1) % n];
      final a = p + (prev - p) / (prev - p).distance * round;
      final b = p + (next - p) / (next - p).distance * round;
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
    }
    return path..close();
  }

  /// Un ruban qui pend sous la médaille, coupé en V au bout.
  static Path ribbonPath(Offset top, double angle, double width, double length) {
    final dir = Offset(math.sin(angle), math.cos(angle));
    final side = Offset(dir.dy, -dir.dx) * (width / 2);
    final end = top + dir * length;
    return Path()
      ..moveTo((top - side).dx, (top - side).dy)
      ..lineTo((top + side).dx, (top + side).dy)
      ..lineTo((end + side).dx, (end + side).dy)
      ..lineTo((end - dir * (width * 0.45)).dx, (end - dir * (width * 0.45)).dy)
      ..lineTo((end - side).dx, (end - side).dy)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(size.width / 2, s * 0.42);
    final r = s * 0.36;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.4, s * 0.025)
      ..color = line;

    // 1. Les deux rubans, derrière.
    for (final angle in [0.38, -0.38]) {
      final p = ribbonPath(center + Offset(0, r * 0.45), angle, s * 0.2, s * 0.4);
      canvas.drawPath(p, Paint()..color = ribbon);
      canvas.drawPath(p, stroke);
    }
    // 2. La médaille.
    final body = outline(shape, center, r);
    canvas.drawPath(body, Paint()..color = fill);
    if (dashed) {
      _dashed(canvas, body, stroke);
    } else {
      canvas.drawPath(body, stroke);
    }
    // 3. La face blanche au centre, qui reçoit le signe.
    final faceRect = Rect.fromCircle(center: center, radius: r * 0.66);
    canvas.drawOval(faceRect, Paint()..color = face);
    canvas.drawOval(faceRect, stroke..strokeWidth = stroke.strokeWidth * 0.75);
  }

  static void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 4, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(MedalPainter old) =>
      old.shape != shape || old.fill != fill || old.ribbon != ribbon || old.line != line || old.face != face || old.dashed != dashed;
}
