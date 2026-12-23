// Petits dessins par défaut des couvertures : un manga sans image reçoit un
// dessin selon son numéro (id % 5).
//
// Le fond reste blanc, la couleur est sur le dessin (choix du 23 déc). Tout
// est en coordonnées relatives (0..1) sur la taille de la couverture, au trait
// d'encre ; le coin en haut à droite reste libre pour le titre.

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
    final s = math.min(w, h);

    /// Remplit puis entoure une forme.
    void shape(Path path, Color color) {
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, line);
    }

    void disc(Offset c, double r, Color color) => shape(Path()..addOval(Rect.fromCircle(center: c, radius: r)), color);

    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);

    void flower(Offset c, double r, Color color) {
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 - math.pi / 2;
        disc(c + Offset(math.cos(a), math.sin(a)) * r, r * 0.62, color);
      }
      disc(c, r * 0.36, Pastel.yellow);
    }

    void leaf(Offset from, Offset to) {
      final side = Offset(-(to - from).dy, (to - from).dx) * 0.35;
      final mid = Offset.lerp(from, to, 0.5)!;
      final a = mid + side, b = mid - side;
      shape(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(a.dx, a.dy, to.dx, to.dy)
          ..quadraticBezierTo(b.dx, b.dy, from.dx, from.dy),
        Pastel.mint,
      );
    }

    void star(Offset c, double r, Color color) => shape(
      polygon([
        for (var i = 0; i < 10; i++)
          c + Offset.fromDirection(i * math.pi / 5 - math.pi / 2, i.isEven ? r : r * 0.45),
      ]),
      color,
    );

    /// Une vague d'un bord à l'autre, remplie jusqu'en bas.
    void wave(double y, double shift, Color color) {
      final path = Path()..moveTo(-0.3 * w + shift * w, y * h);
      for (var i = 0; i < 7; i++) {
        path.relativeQuadraticBezierTo(0.06 * w, -0.045 * h, 0.12 * w, 0);
        path.relativeQuadraticBezierTo(0.06 * w, 0.03 * h, 0.12 * w, 0);
      }
      path
        ..lineTo(1.6 * w, 1.1 * h)
        ..lineTo(-0.4 * w, 1.1 * h)
        ..close();
      shape(path, color);
    }

    switch (doodle) {
      case Doodle.blossom:
        // Une branche, trois fleurs de cerisier et des pétales qui tombent.
        final branch = Path()
          ..moveTo(-0.02 * w, 0.97 * h)
          ..quadraticBezierTo(0.42 * w, 0.9 * h, 0.68 * w, 0.74 * h);
        canvas.drawPath(branch, line..strokeWidth = 2.4);
        line.strokeWidth = 1.5;
        leaf(p(0.44, 0.88), p(0.63, 0.92));
        leaf(p(0.2, 0.91), p(0.14, 0.8));
        flower(p(0.3, 0.76), s * 0.13, Pastel.pink);
        flower(p(0.68, 0.745), s * 0.1, Pastel.pink);
        flower(p(0.2, 0.5), s * 0.08, Pastel.lavender);
        leaf(p(0.78, 0.9), p(0.88, 0.94));
        disc(p(0.44, 0.44), s * 0.022, Pastel.pink);
        disc(p(0.88, 0.85), s * 0.022, Pastel.pink);
      case Doodle.lighthouse:
        // Un phare rayé, son faisceau et la mer.
        shape(polygon([p(0.31, 0.4), p(-0.1, 0.32), p(-0.1, 0.46)]), Pastel.yellow);
        Offset left(double t) => p(0.24 - 0.09 * t, 0.45 + 0.42 * t);
        Offset right(double t) => p(0.44 + 0.09 * t, 0.45 + 0.42 * t);
        for (var i = 0; i < 4; i++) {
          final t = i / 4, u = (i + 1) / 4;
          shape(polygon([left(t), right(t), right(u), left(u)]), i.isEven ? Pastel.pink : Colors.white);
        }
        shape(Path()..addRect(Rect.fromLTRB(0.27 * w, 0.37 * h, 0.41 * w, 0.45 * h)), Pastel.yellow);
        shape(polygon([p(0.24, 0.37), p(0.34, 0.31), p(0.44, 0.37)]), Pastel.flame);
        wave(0.83, 0, Pastel.sky);
        wave(0.91, 0.1, Pastel.lavender);
      case Doodle.moon:
        // Un croissant de lune, des étoiles et des nuages.
        final c = p(0.34, 0.6);
        final r = s * 0.25;
        shape(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: c, radius: r)),
            Path()..addOval(Rect.fromCircle(center: c + Offset(r * 0.55, -r * 0.3), radius: r * 0.85)),
          ),
          Pastel.yellow,
        );
        star(p(0.2, 0.34), s * 0.08, Pastel.pink);
        star(p(0.48, 0.55), s * 0.055, Pastel.sky);
        star(p(0.78, 0.8), s * 0.06, Pastel.mint);
        var clouds = Path();
        for (final (x, y, rr) in const [(0.02, 0.98, 0.16), (0.24, 0.96, 0.17), (0.48, 1.0, 0.15), (0.72, 0.99, 0.13), (0.96, 1.0, 0.15)]) {
          clouds = Path.combine(
            PathOperation.union,
            clouds,
            Path()..addOval(Rect.fromCircle(center: p(x, y), radius: s * rr)),
          );
        }
        shape(clouds, Pastel.lavender);
      case Doodle.ramen:
        // Un bol de ramen fumant avec des baguettes.
        for (final x in const [0.22, 0.38, 0.54]) {
          final steam = Path()
            ..moveTo(x * w, 0.58 * h)
            ..relativeQuadraticBezierTo(-0.06 * w, -0.05 * h, 0, -0.1 * h)
            ..relativeQuadraticBezierTo(0.06 * w, -0.05 * h, 0, -0.1 * h);
          canvas.drawPath(steam, line);
        }
        shape(Path()..addOval(Rect.fromLTRB(0.08 * w, 0.62 * h, 0.8 * w, 0.76 * h)), Pastel.yellow);
        disc(p(0.32, 0.665), s * 0.07, Colors.white); // l'œuf
        disc(p(0.32, 0.665), s * 0.032, Pastel.flame);
        leaf(p(0.44, 0.7), p(0.58, 0.66));
        shape(polygon([p(0.5, 0.69), p(0.93, 0.6), p(0.94, 0.62), p(0.52, 0.71)]), Pastel.flame);
        shape(polygon([p(0.56, 0.715), p(0.96, 0.655), p(0.97, 0.675), p(0.58, 0.735)]), Pastel.flame);
        shape(
          Path()
            ..moveTo(0.08 * w, 0.69 * h)
            ..quadraticBezierTo(0.44 * w, 0.82 * h, 0.8 * w, 0.69 * h)
            ..quadraticBezierTo(0.78 * w, 0.88 * h, 0.6 * w, 0.93 * h)
            ..lineTo(0.28 * w, 0.93 * h)
            ..quadraticBezierTo(0.1 * w, 0.88 * h, 0.08 * w, 0.69 * h)
            ..close(),
          Pastel.pink,
        );
      case Doodle.stars:
        // Une épée et des étoiles.
        canvas
          ..save()
          ..translate(0.4 * w, 0.68 * h)
          ..rotate(0.62);
        Offset q(double x, double y) => Offset(x * s, y * s);
        shape(polygon([q(-0.055, 0.2), q(-0.055, -0.4), q(0, -0.52), q(0.055, -0.4), q(0.055, 0.2)]), Pastel.sky);
        canvas.drawLine(q(0, 0.18), q(0, -0.38), line);
        shape(polygon([q(-0.035, 0.24), q(0.035, 0.24), q(0.035, 0.42), q(-0.035, 0.42)]), Pastel.flame);
        shape(
          Path()..addRRect(RRect.fromRectAndRadius(Rect.fromPoints(q(-0.16, 0.18), q(0.16, 0.25)), const Radius.circular(3))),
          Pastel.yellow,
        );
        disc(q(0, 0.45), s * 0.045, Pastel.pink);
        canvas.restore();
        star(p(0.2, 0.42), s * 0.1, Pastel.yellow);
        star(p(0.78, 0.86), s * 0.09, Pastel.lavender);
        star(p(0.14, 0.62), s * 0.05, Pastel.mint);
    }
  }

  @override
  bool shouldRepaint(CoverDoodlePainter old) =>
      old.doodle != doodle || old.ink != ink;
}
