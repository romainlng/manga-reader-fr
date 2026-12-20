// Petits dessins par défaut des couvertures (maquette v9) : un manga sans
// image reçoit un dessin selon son numéro (id % 5).
//
// Tout est dessiné en coordonnées relatives (0..1) sur la taille de la
// couverture, au trait d'encre, avec quelques aplats blancs.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cartoon.dart';

enum Doodle { blossom, lighthouse, moon, ramen, stars }

/// Le dessin d'un manga, stable d'une ouverture à l'autre.
Doodle doodleFor(int id) => Doodle.values[id.abs() % Doodle.values.length];

class CoverDoodlePainter extends CustomPainter {
  CoverDoodlePainter(this.doodle, {this.ink = Pastel.ink});

  final Doodle doodle;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Offset p(double x, double y) => Offset(x * w, y * h);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final white = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final s = math.min(w, h);

    void flower(Offset c, double r) {
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 - math.pi / 2;
        final pc = c + Offset(math.cos(a), math.sin(a)) * r;
        canvas.drawCircle(pc, r * 0.62, white);
        canvas.drawCircle(pc, r * 0.62, line);
      }
      canvas.drawCircle(c, r * 0.3, Paint()..color = Pastel.yellow);
      canvas.drawCircle(c, r * 0.3, line);
    }

    void star(Offset c, double r) {
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final a = i * math.pi / 5 - math.pi / 2;
        final rr = i.isEven ? r : r * 0.45;
        final pt = c + Offset(math.cos(a), math.sin(a)) * rr;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, white);
      canvas.drawPath(path, line);
    }

    switch (doodle) {
      case Doodle.blossom:
        // Une branche et trois fleurs de cerisier.
        final branch = Path()
          ..moveTo(0.05 * w, 0.92 * h)
          ..quadraticBezierTo(0.35 * w, 0.75 * h, 0.55 * w, 0.55 * h);
        canvas.drawPath(branch, line..strokeWidth = 2);
        line.strokeWidth = 1.5;
        flower(p(0.22, 0.78), s * 0.09);
        flower(p(0.48, 0.6), s * 0.08);
        flower(p(0.12, 0.55), s * 0.06);
      case Doodle.lighthouse:
        // Un phare sur des vagues.
        final tower = Path()
          ..moveTo(0.18 * w, 0.82 * h)
          ..lineTo(0.24 * w, 0.48 * h)
          ..lineTo(0.38 * w, 0.48 * h)
          ..lineTo(0.44 * w, 0.82 * h)
          ..close();
        canvas.drawPath(tower, white);
        canvas.drawPath(tower, line);
        canvas.drawLine(p(0.21, 0.66), p(0.41, 0.66), line);
        final lamp = Rect.fromLTRB(0.25 * w, 0.4 * h, 0.37 * w, 0.48 * h);
        canvas.drawRect(lamp, Paint()..color = Pastel.yellow);
        canvas.drawRect(lamp, line);
        for (final y in [0.86, 0.93]) {
          final wave = Path()..moveTo(0.04 * w, y * h);
          for (var x = 0.04; x < 0.9; x += 0.14) {
            wave.quadraticBezierTo(
              (x + 0.035) * w,
              (y - 0.03) * h,
              (x + 0.07) * w,
              y * h,
            );
            wave.quadraticBezierTo(
              (x + 0.105) * w,
              (y + 0.03) * h,
              (x + 0.14) * w,
              y * h,
            );
          }
          canvas.drawPath(wave, line);
        }
      case Doodle.moon:
        // Un croissant de lune et des étoiles.
        final c = p(0.3, 0.62);
        final r = s * 0.17;
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: r)),
          Path()..addOval(
            Rect.fromCircle(
              center: c + Offset(r * 0.55, -r * 0.3),
              radius: r * 0.9,
            ),
          ),
        );
        canvas.drawPath(moon, Paint()..color = Pastel.yellow);
        canvas.drawPath(moon, line);
        star(p(0.15, 0.32), s * 0.06);
        star(p(0.55, 0.84), s * 0.05);
        star(p(0.12, 0.88), s * 0.035);
      case Doodle.ramen:
        // Un bol de ramen fumant avec des baguettes.
        final bowl = Path()
          ..moveTo(0.08 * w, 0.68 * h)
          ..lineTo(0.6 * w, 0.68 * h)
          ..quadraticBezierTo(0.58 * w, 0.9 * h, 0.34 * w, 0.9 * h)
          ..quadraticBezierTo(0.1 * w, 0.9 * h, 0.08 * w, 0.68 * h)
          ..close();
        canvas.drawPath(bowl, white);
        canvas.drawPath(bowl, line);
        canvas.drawLine(p(0.3, 0.66), p(0.62, 0.42), line);
        canvas.drawLine(p(0.36, 0.67), p(0.66, 0.46), line);
        for (final x in [0.2, 0.32, 0.44]) {
          final steam = Path()
            ..moveTo(x * w, 0.62 * h)
            ..quadraticBezierTo((x - 0.04) * w, 0.56 * h, x * w, 0.5 * h)
            ..quadraticBezierTo((x + 0.04) * w, 0.45 * h, x * w, 0.4 * h);
          canvas.drawPath(steam, line);
        }
      case Doodle.stars:
        // Une épée et des étoiles.
        canvas.drawLine(p(0.12, 0.9), p(0.5, 0.48), line..strokeWidth = 2.2);
        line.strokeWidth = 1.5;
        canvas.drawLine(p(0.13, 0.74), p(0.29, 0.88), line);
        star(p(0.18, 0.4), s * 0.07);
        star(p(0.56, 0.78), s * 0.05);
    }
  }

  @override
  bool shouldRepaint(CoverDoodlePainter old) =>
      old.doodle != doodle || old.ink != ink;
}
