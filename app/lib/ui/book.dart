// Un manga en volume, dessiné au trait et sans ombre : le livre est tourné de
// trois quarts et montre sa tranche numérotée. Un dossier de plusieurs tomes
// montre plusieurs tranches côte à côte (effet choisi par Romain le 23 déc).
//
// Un manga japonais se lit de droite à gauche : sa tranche est à droite quand
// on regarde la couverture, et les pages s'ouvrent à gauche.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cartoon.dart';
import 'pressable.dart';

/// Un livre (ou une série) qui remplit la place donnée.
class Book extends StatelessWidget {
  const Book({
    super.key,
    required this.face,
    required this.seed,
    this.volumes = const [],
    this.series = false,
    this.onTap,
    this.onLongPress,
  });

  final Widget face; // la couverture
  final int seed; // couleur de la tranche
  final List<int> volumes; // numéros écrits sur les tranches
  final bool series; // dossier : plusieurs livres
  final VoidCallback? onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    Widget book(ValueChanged<bool>? onHighlight) => LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final shape = _BookShape.of(size, seed: seed, volumes: volumes, series: series);
        final faceSize = shape.faceSize;
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _SpinesPainter(shape)),
            Positioned(
              left: 0,
              top: 0,
              width: faceSize.width,
              height: faceSize.height,
              child: Transform(
                transform: quadTransform(faceSize, shape.face),
                child: ClipRRect(borderRadius: BorderRadius.circular(3), child: face),
              ),
            ),
            CustomPaint(painter: _OutlinePainter(shape.face)),
            if (onTap != null || onLongPress != null)
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(4),
                  enableFeedback: false,
                  onTap: onTap,
                  onLongPress: onLongPress,
                  onHighlightChanged: onHighlight,
                ),
              ),
          ],
        );
      },
    );
    if (onTap == null && onLongPress == null) return book(null);
    return Pressable(depth: 0.03, builder: (_, _, onHighlight) => book(onHighlight));
  }
}

/// Un quadrilatère : haut gauche, haut droit, bas droit, bas gauche.
typedef Quad = (Offset, Offset, Offset, Offset);

/// La transformation qui amène le rectangle [size] sur le quadrilatère [q],
/// perspective comprise (homographie du carré unité, formule de Heckbert).
Matrix4 quadTransform(Size size, Quad q) {
  final (p0, p1, p2, p3) = q;
  final s = p0 - p1 + p2 - p3;
  final d1 = p1 - p2, d2 = p3 - p2;
  final det = d1.dx * d2.dy - d2.dx * d1.dy;
  final g = (s.dx * d2.dy - d2.dx * s.dy) / det;
  final h = (d1.dx * s.dy - s.dx * d1.dy) / det;
  final w = size.width, k = size.height;
  // Colonnes de la matrice 4x4 ; z reste inchangé.
  return Matrix4(
    (p1.dx - p0.dx + g * p1.dx) / w, (p1.dy - p0.dy + g * p1.dy) / w, 0, g / w, //
    (p3.dx - p0.dx + h * p3.dx) / k, (p3.dy - p0.dy + h * p3.dy) / k, 0, h / k,
    0, 0, 1, 0,
    p0.dx, p0.dy, 0, 1,
  );
}

/// Une tranche : sa forme, sa couleur et son numéro de tome.
typedef _Spine = ({Quad quad, Color color, int? volume});

class _BookShape {
  _BookShape(this.face, this.spines);

  final Quad face;
  final List<_Spine> spines; // de gauche à droite

  Size get faceSize => Size(face.$2.dx - face.$1.dx, math.max(face.$4.dy - face.$1.dy, face.$3.dy - face.$2.dy));

  static const _edge = 1.5; // laisse la place du trait

  static _BookShape of(Size size, {required int seed, required List<int> volumes, required bool series}) {
    final w = size.width - _edge, h = size.height - _edge;
    // Trois tranches au plus : au-delà, la couverture deviendrait trop petite.
    final count = series ? volumes.length.clamp(2, 3) : 1;
    final spine = w * (series ? 0.115 : 0.13);
    // L'arête la plus proche sépare la couverture de la première tranche ;
    // de part et d'autre, les hauteurs diminuent vers le fond.
    final x = w - spine * count;
    double inset(double t) => _edge + h * 0.045 * t;
    final far = inset(1.1);
    return _BookShape(
      (Offset(_edge, far), Offset(x, _edge), Offset(x, h - _edge), Offset(_edge, h - far)),
      [
        for (var i = 0; i < count; i++)
          (
            quad: (
              Offset(x + spine * i, inset(i / 3)),
              Offset(x + spine * (i + 1), inset((i + 1) / 3)),
              Offset(x + spine * (i + 1), h - inset((i + 1) / 3)),
              Offset(x + spine * i, h - inset(i / 3)),
            ),
            color: Pastel.covers[(seed + i) % Pastel.covers.length],
            volume: i < volumes.length ? volumes[i] : null,
          ),
      ],
    );
  }
}

Path _quadPath(Quad q) => Path()..addPolygon([q.$1, q.$2, q.$3, q.$4], true);

Paint _stroke(double width) => Paint()
  ..color = Pastel.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// Les tranches, à droite de la couverture.
class _SpinesPainter extends CustomPainter {
  _SpinesPainter(this.shape);

  final _BookShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    for (final spine in shape.spines) {
      final (a, b, c, d) = spine.quad;
      final path = _quadPath(spine.quad);
      canvas.drawPath(path, Paint()..color = spine.color);
      canvas.drawPath(path, _stroke(1.5));
      // Deux filets, comme sur la tranche d'un vrai tome.
      for (final t in const [0.2, 0.9]) {
        canvas.drawLine(Offset.lerp(a, d, t)!, Offset.lerp(b, c, t)!, _stroke(1.1));
      }
      if (spine.volume != null) _number(canvas, spine.quad, spine.volume!);
    }
  }

  /// Le numéro du tome, en haut de sa tranche.
  void _number(Canvas canvas, Quad quad, int volume) {
    final (a, b, _, d) = quad;
    final text = TextPainter(
      text: TextSpan(
        text: '$volume',
        style: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800, fontSize: 11, color: Pastel.ink),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..save()
      ..translate((a.dx + b.dx) / 2, a.dy + (d.dy - a.dy) * 0.12)
      ..scale(math.min(1.0, (b.dx - a.dx - 3) / text.width)); // « 104 » doit tenir
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
    text.dispose();
  }

  @override
  bool shouldRepaint(_SpinesPainter old) => true; // la forme dépend de tout
}

/// Le contour de la couverture, par-dessus l'image.
class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.quad);

  final Quad quad;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(_quadPath(quad), _stroke(lineWidth));

  @override
  bool shouldRepaint(_OutlinePainter old) => old.quad != quad;
}
