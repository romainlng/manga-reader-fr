// Le logo de Yonde : un seul trait, la boucle et la barre de よ fondues dans la
// forme de l'anneau de révision. Même tracé que icon/make_icon.py.

import 'package:material_ui/material_ui.dart';

class YondeLogo extends StatelessWidget {
  const YondeLogo({super.key, required this.size});

  final double size; // largeur

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * 0.86), painter: const _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _width = 14.4;
  static const _pinks = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFC2D6), Color(0xFFFF7AA8)],
  );

  static final _path = Path()
    ..moveTo(27, 60)
    ..cubicTo(27, 46, 20, 34, 22, 18)
    ..cubicTo(24, 2, 41, -2, 47, 14)
    ..cubicTo(51, 26, 48, 38, 62, 41)
    ..cubicTo(73, 43, 84, 41, 93, 51)
    ..cubicTo(105, 65, 94, 84, 72, 86)
    ..cubicTo(50, 88, 42, 72, 30, 62)
    ..cubicTo(20, 54, -5, 50, -5, 69)
    ..cubicTo(-5, 80, 4, 86, 12, 84)
    ..cubicTo(23, 81, 27, 72, 27, 60)
    ..moveTo(48, 18)
    ..cubicTo(59, 21, 70, 16, 80, 3);

  @override
  void paint(Canvas canvas, Size size) {
    final box = _path.getBounds().inflate(_width / 2);
    canvas.scale(size.width / box.width);
    canvas.translate(-box.left, -box.top);
    canvas.drawPath(
      _path,
      Paint()
        ..shader = _pinks.createShader(box)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
