// Les icônes des 4 onglets, dessinées pour Yonde (d'après le croquis de Romain
// du 22 déc) : livre ouvert, cartes de révision, crayon, personnage. Même
// trait d'encre arrondi que le reste de l'appli.

import 'package:material_ui/material_ui.dart';

enum TabIcon { library, review, course, profile }

class TabGlyph extends StatelessWidget {
  const TabGlyph(this.icon, {super.key, required this.color, required this.fill, this.size = 25});

  final TabIcon icon;
  final Color color; // le trait
  final Color fill; // l'intérieur du dessin
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _TabGlyphPainter(icon, color, fill));
}

class _TabGlyphPainter extends CustomPainter {
  _TabGlyphPainter(this.icon, this.color, this.fill);

  final TabIcon icon;
  final Color color, fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24); // tous les dessins tiennent dans 24 x 24
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final paper = Paint()..color = fill;
    void shape(Path p) {
      canvas.drawPath(p, paper);
      canvas.drawPath(p, line);
    }

    switch (icon) {
      case TabIcon.library:
        shape(
          Path()
            ..moveTo(12, 6.6)
            ..cubicTo(9.6, 4.7, 6, 4.2, 2.4, 4.9)
            ..lineTo(2.4, 17.7)
            ..cubicTo(6, 17, 9.6, 17.5, 12, 19.6)
            ..cubicTo(14.4, 17.5, 18, 17, 21.6, 17.7)
            ..lineTo(21.6, 4.9)
            ..cubicTo(18, 4.2, 14.4, 4.7, 12, 6.6)
            ..close(),
        );
        canvas.drawLine(const Offset(12, 6.6), const Offset(12, 19.6), line);
        line.strokeWidth = 1.2;
        for (final y in [8.6, 11.8]) {
          canvas.drawPath(
            Path()
              ..moveTo(5.2, y)
              ..quadraticBezierTo(7.4, y, 9.2, y + 0.9),
            line,
          );
          canvas.drawPath(
            Path()
              ..moveTo(18.8, y)
              ..quadraticBezierTo(16.6, y, 14.8, y + 0.9),
            line,
          );
        }
      case TabIcon.review:
        void card(double x, double y, double angle) {
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(angle);
          shape(
            Path()..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: 10.4, height: 14.4),
                const Radius.circular(1.9),
              ),
            ),
          );
          canvas.restore();
        }

        card(8.2, 11.6, -0.26);
        card(14.8, 12.4, 0.2);
        // Une petite étoile sur la carte du dessus.
        final star = Path();
        const c = Offset(14.8, 12.4);
        for (var i = 0; i < 4; i++) {
          final tip = c + Offset.fromDirection(0.2 + i * 1.5708, 3.1);
          if (i == 0) star.moveTo(tip.dx, tip.dy);
          final next = c + Offset.fromDirection(0.2 + (i + 1) * 1.5708, 3.1);
          star.quadraticBezierTo(c.dx, c.dy, next.dx, next.dy);
        }
        canvas.drawPath(star, Paint()..color = color);
      case TabIcon.course:
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(0.7854); // crayon vertical, pointe en bas, tourné de 45°
        shape(
          Path()
            ..moveTo(-3, -9.6)
            ..quadraticBezierTo(-3, -11.4, -1.4, -11.4)
            ..lineTo(1.4, -11.4)
            ..quadraticBezierTo(3, -11.4, 3, -9.6)
            ..lineTo(3, 5.6)
            ..lineTo(0, 11.2)
            ..lineTo(-3, 5.6)
            ..close(),
        );
        canvas.drawLine(const Offset(-3, -7.4), const Offset(3, -7.4), line);
        canvas.drawLine(const Offset(-3, 5.6), const Offset(3, 5.6), line);
        canvas.drawPath(
          Path()
            ..moveTo(-1.2, 9)
            ..lineTo(1.2, 9)
            ..lineTo(0, 11.2)
            ..close(),
          Paint()..color = color,
        );
        canvas.restore();
      case TabIcon.profile:
        shape(
          Path()
            ..moveTo(3.8, 20.8)
            ..cubicTo(3.8, 15.6, 7.4, 13.2, 12, 13.2)
            ..cubicTo(16.6, 13.2, 20.2, 15.6, 20.2, 20.8)
            ..close(),
        );
        shape(Path()..addOval(Rect.fromCircle(center: const Offset(12, 7.4), radius: 4.9)));
    }
  }

  @override
  bool shouldRepaint(_TabGlyphPainter old) => old.icon != icon || old.color != color || old.fill != fill;
}
