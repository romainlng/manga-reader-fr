// Le logo de Yonde : un seul trait, la boucle et la barre de よ fondues dans la
// forme de l'anneau de révision. Même tracé que icon/make_icon.py.
//
// Il peut se dessiner tout seul (croquis de Romain) : un point, à gauche de la
// boucle, pousse par ses deux bouts ; ils se croisent, ferment la grande forme,
// puis la petite barre part vers la droite.

import 'package:material_ui/material_ui.dart';

class YondeLogo extends StatelessWidget {
  const YondeLogo({super.key, required this.size, this.progress = 1});

  final double size; // largeur
  final double progress; // 0 : rien, 1 : logo entier

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * 0.86), painter: _LogoPainter(progress));
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.progress);

  final double progress;

  static const _width = 14.4;
  static const _pinks = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFC2D6), Color(0xFFFF7AA8)],
  );

  /// Fermé, et commencé à gauche de la boucle : le point de départ du dessin.
  static final _body = Path()
    ..moveTo(-5, 69)
    ..cubicTo(-5, 80, 4, 86, 12, 84)
    ..cubicTo(23, 81, 27, 72, 27, 60)
    ..cubicTo(27, 46, 20, 34, 22, 18)
    ..cubicTo(24, 2, 41, -2, 47, 14)
    ..cubicTo(51, 26, 48, 38, 62, 41)
    ..cubicTo(73, 43, 84, 41, 93, 51)
    ..cubicTo(105, 65, 94, 84, 72, 86)
    ..cubicTo(50, 88, 42, 72, 30, 62)
    ..cubicTo(20, 54, -5, 50, -5, 69);

  static final _bar = Path()
    ..moveTo(48, 18)
    ..cubicTo(59, 21, 70, 16, 80, 3);

  /// Part du trait dessinée par le bout qui monte ; l'autre passe par le bas.
  static const _up = 0.52;

  static double _step(double t, double from, double to, Curve curve) => Interval(from, to, curve: curve).transform(t);

  @override
  void paint(Canvas canvas, Size size) {
    final box = _body.getBounds().expandToInclude(_bar.getBounds()).inflate(_width / 2);
    canvas.scale(size.width / box.width);
    canvas.translate(-box.left, -box.top);
    final pen = Paint()
      ..shader = _pinks.createShader(box)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (progress >= 1) {
      canvas.drawPath(_body, pen);
      canvas.drawPath(_bar, pen);
      return;
    }
    final dot = _step(progress, 0, 0.12, Curves.easeOutBack);
    if (dot <= 0) return;
    final body = _body.computeMetrics().single, bar = _bar.computeMetrics().single;
    final grow = _step(progress, 0.12, 0.78, Curves.easeInOutCubic);
    final tip = _step(progress, 0.78, 1, Curves.easeOutCubic);
    if (grow <= 0) {
      final start = body.getTangentForOffset(0)!.position;
      canvas.drawCircle(start, _width / 2 * dot, Paint()..shader = pen.shader);
      return;
    }
    if (grow >= 1) {
      canvas.drawPath(_body, pen);
    } else {
      final up = body.length * _up * grow, down = body.length * (1 - _up) * grow;
      canvas.drawPath(body.extractPath(0, up), pen);
      canvas.drawPath(body.extractPath(body.length - down, body.length), pen);
    }
    if (tip > 0) canvas.drawPath(bar.extractPath(0, bar.length * tip), pen);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.progress != progress;
}
