// L'avancée du jour (cartes faites / cartes du jour), dans une forme libre au
// lieu d'un cercle : une boucle aux bords ondulés, comme un galet ou une goutte
// d'encre, bordée du même trait que le reste de l'appli.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cartoon.dart';
import 'pressable.dart' show animate;

class BlobRing extends StatelessWidget {
  const BlobRing({super.key, required this.done, required this.total, this.size = 92, this.color = Pastel.mint});

  final int done, total;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final value = total == 0 ? 1.0 : done / total;
    return Semantics(
      label: total == 0 ? 'Tout est fait' : '$done cartes faites sur $total',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: animate(context) ? const Duration(milliseconds: 700) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, v, child) => CustomPaint(
            painter: _BlobPainter(value: v, line: c.line, empty: c.soft, fill: color),
            child: child,
          ),
          child: Center(
            child: SizedBox(
              width: size * 0.44,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  total == 0 ? '✓' : '$done/$total',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: c.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La forme : un cercle dont le rayon ondule. Trois vagues de longueurs
/// différentes évitent toute symétrie. Part du haut, dans le sens des aiguilles.
Path blobPath(Offset center, double radius) {
  const n = 120;
  final path = Path();
  for (var i = 0; i <= n; i++) {
    final a = -math.pi / 2 + 2 * math.pi * i / n;
    final r = radius * (0.9 + 0.09 * math.sin(2 * a + 0.6) + 0.07 * math.sin(3 * a + 2.1) + 0.03 * math.sin(5 * a));
    final p = center + Offset(math.cos(a), math.sin(a)) * r;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

class _BlobPainter extends CustomPainter {
  _BlobPainter({required this.value, required this.line, required this.empty, required this.fill});

  final double value; // 0 à 1
  final Color line, empty, fill;

  static const _band = 11.0, _ink = 1.6;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(size.center(Offset.zero), size.shortestSide / 2 - _band / 2 - 1);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    // Une bande d'encre, puis la même un peu moins large : il reste un trait
    // de chaque côté.
    canvas.drawPath(path, stroke(line, _band));
    canvas.drawPath(path, stroke(empty, _band - 2 * _ink));
    if (value <= 0) return;
    if (value >= 1) {
      canvas.drawPath(path, stroke(fill, _band - 2 * _ink));
      return;
    }
    final metric = path.computeMetrics().first;
    final end = metric.length * value;
    canvas.drawPath(metric.extractPath(0, end), stroke(fill, _band - 2 * _ink));
    // Un trait d'encre ferme la partie remplie à chaque bout.
    for (final d in [0.0, end]) {
      final t = metric.getTangentForOffset(d)!;
      final n = Offset(-t.vector.dy, t.vector.dx) * (_band / 2 - _ink / 2);
      canvas.drawLine(t.position - n, t.position + n, stroke(line, _ink));
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.value != value || old.line != line || old.empty != empty || old.fill != fill;
}
