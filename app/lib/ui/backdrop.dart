// Le fond de l'appli, au choix dans les Réglages : un motif discret et une
// couleur (du blanc au beige en clair, du noir au bleu nuit en sombre).

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

/// Les noms des valeurs sont enregistrés : ne pas les renommer.
enum Motif {
  plain('Uni'),
  dots('Points'),
  grid('Carreaux'),
  stars('Étoiles'),
  petals('Sakura'),
  waves('Vagues');

  const Motif(this.label);

  final String label;
}

enum LightShade {
  ivory('Ivoire', Color(0xFFFFFDF6)),
  white('Blanc', Color(0xFFFFFFFF)),
  linen('Lin', Color(0xFFF6F3EC)),
  cream('Crème', Color(0xFFFCF3DD)),
  sand('Sable', Color(0xFFF1E6D3));

  const LightShade(this.label, this.color);

  final String label;
  final Color color;
}

enum DarkShade {
  night('Nuit', Color(0xFF17161E)),
  black('Noir', Color(0xFF08080B)),
  ink('Encre', Color(0xFF10151F)),
  navy('Bleu nuit', Color(0xFF111C33)),
  slate('Ardoise', Color(0xFF1D2735));

  const DarkShade(this.label, this.color);

  final String label;
  final Color color;
}

/// Un grain très léger, puis le motif. Tout est semé avec une graine fixe : le
/// fond ne bouge pas d'un affichage à l'autre.
class BackdropPainter extends CustomPainter {
  const BackdropPainter(this.motif, {required this.grain, required this.ink, this.scale = 1});

  final Motif motif;
  final Color grain, ink;
  final double scale; // plus petit dans les vignettes des Réglages

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrain(canvas, size);
    if (motif == Motif.plain) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    _paintMotif(canvas, size / scale);
    canvas.restore();
  }

  void _paintGrain(Canvas canvas, Size size) {
    final r = math.Random(7);
    // Un point pour environ 90 px² : ~3 600 points sur un téléphone.
    final n = (size.width * size.height / 90).round();
    final points = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      points[2 * i] = r.nextDouble() * size.width;
      points[2 * i + 1] = r.nextDouble() * size.height;
    }
    canvas.drawRawPoints(
      PointMode.points,
      points,
      Paint()
        ..color = grain
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintMotif(Canvas canvas, Size size) {
    final fill = Paint()..color = ink;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Un seul tracé pour tout l'écran : dessiné d'un coup.
    final path = Path();
    switch (motif) {
      case Motif.plain:
        break;
      case Motif.dots:
        _scatter(size, 22, jitter: 0, (c, _) => path.addOval(Rect.fromCircle(center: c, radius: 1.7)));
        canvas.drawPath(path, fill);
      case Motif.grid:
        const step = 26.0;
        for (var x = step / 2; x < size.width; x += step) {
          path
            ..moveTo(x, 0)
            ..lineTo(x, size.height);
        }
        for (var y = step / 2; y < size.height; y += step) {
          path
            ..moveTo(0, y)
            ..lineTo(size.width, y);
        }
        canvas.drawPath(path, line..strokeWidth = 1);
      case Motif.stars:
        _scatter(size, 46, jitter: 7, (c, r) => _star(path, c, 4.5 + 2.5 * r.nextDouble(), r.nextDouble()));
        canvas.drawPath(path, line);
      case Motif.petals:
        _scatter(size, 50, jitter: 8, (c, r) => _flower(path, c, 5.5 + 2 * r.nextDouble(), r.nextDouble()));
        canvas.drawPath(path, line);
      case Motif.waves:
        _waves(canvas, size, line);
    }
  }

  /// Des places en quinconce, un peu décalées au hasard.
  static void _scatter(Size size, double step, void Function(Offset, math.Random) put, {required double jitter}) {
    final r = math.Random(11);
    var odd = false;
    for (var y = step / 2; y < size.height + step; y += step * 0.87) {
      for (var x = odd ? 0.0 : step / 2; x < size.width + step; x += step) {
        put(Offset(x + (r.nextDouble() - 0.5) * 2 * jitter, y + (r.nextDouble() - 0.5) * 2 * jitter), r);
      }
      odd = !odd;
    }
  }

  static void _star(Path path, Offset c, double radius, double turn) {
    final points = [
      for (var i = 0; i < 10; i++)
        c + Offset.fromDirection(i * math.pi / 5 + turn * 1.2, i.isEven ? radius : radius * 0.48),
    ];
    path.addPolygon(points, true);
  }

  /// Une fleur de cerisier : cinq pétales échancrés.
  static void _flower(Path path, Offset c, double radius, double turn) {
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 + turn * 1.2;
      Offset at(double angle, double r) => c + Offset.fromDirection(a + angle, r * radius);
      final left = at(-0.62, 0.8), right = at(0.62, 0.8), notch = at(0, 0.86);
      final tipL = at(-0.2, 1.12), tipR = at(0.2, 1.12), base = at(0, 0.16);
      path
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(left.dx, left.dy, tipL.dx, tipL.dy)
        ..lineTo(notch.dx, notch.dy)
        ..lineTo(tipR.dx, tipR.dy)
        ..quadraticBezierTo(right.dx, right.dy, base.dx, base.dy);
    }
  }

  /// Le motif japonais des vagues (青海波, seigaiha). Chaque rang ne montre que
  /// le haut de ses éventails : la suite serait cachée par le rang du dessous.
  static void _waves(Canvas canvas, Size size, Paint line) {
    const r = 24.0;
    final path = Path();
    var odd = false;
    for (var y = 0.0; y < size.height + r; y += r / 2) {
      for (var x = odd ? r : 0.0; x < size.width + r; x += 2 * r) {
        final center = Offset(x, y + r);
        for (final k in const [1.0, 0.66, 0.33]) {
          // L'arc est caché par ses deux voisins du dessous (centres décalés de
          // r et r/2) : on garde les points hors de leurs disques.
          _visibleArc(path, center, r * k, r);
        }
      }
      odd = !odd;
    }
    canvas.drawPath(path, line);
  }

  static void _visibleArc(Path path, Offset c, double radius, double r) {
    const n = 24;
    var drawing = false;
    for (var i = 0; i <= n; i++) {
      final p = c + Offset.fromDirection(math.pi + math.pi * i / n, radius);
      final hidden =
          (p - (c + Offset(-r, r / 2))).distance < r - 0.01 ||
          (p - (c + Offset(r, r / 2))).distance < r - 0.01 ||
          (p - (c + Offset(0, r))).distance < r - 0.01;
      if (hidden) {
        drawing = false;
      } else if (drawing) {
        path.lineTo(p.dx, p.dy);
      } else {
        path.moveTo(p.dx, p.dy);
        drawing = true;
      }
    }
  }

  @override
  bool shouldRepaint(BackdropPainter old) =>
      old.motif != motif || old.grain != grain || old.ink != ink || old.scale != scale;
}
