// Un manga en volume, dessiné au trait et sans ombre.
//
// Trois façons de donner du relief ([BookStyle]) ; un dossier de plusieurs
// tomes montre plusieurs livres, un tome seul n'en montre qu'un :
//   - stack : vu de face et légèrement d'en haut, tomes empilés ;
//   - shelf : tourné de trois quarts, tranches côte à côte ;
//   - box   : tomes rangés dans un coffret, qui dépassent en haut.
//
// Un manga japonais se lit de droite à gauche : sa tranche est à droite quand
// on regarde la couverture, et les pages s'ouvrent à gauche.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cartoon.dart';
import 'pressable.dart';

enum BookStyle { stack, shelf, box }

/// L'effet utilisé dans l'appli.
BookStyle bookStyle = BookStyle.shelf;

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
        final shape = _BookShape.of(bookStyle, size, seed: seed, volumes: volumes, series: series);
        final faceSize = shape.faceSize;
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _BookPainter(shape)),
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

/// Un morceau du livre autour de la couverture : sa forme, sa couleur, et un
/// numéro de tome si c'est une tranche.
typedef _Part = ({Quad quad, Color color, int? volume, bool pages});

class _BookShape {
  _BookShape(this.face, this.parts);

  final Quad face;
  final List<_Part> parts; // du fond vers l'avant

  Size get faceSize => Size(face.$2.dx - face.$1.dx, math.max(face.$4.dy - face.$1.dy, face.$3.dy - face.$2.dy));

  static const _edge = 1.5; // laisse la place du trait

  static _BookShape of(
    BookStyle style,
    Size size, {
    required int seed,
    required List<int> volumes,
    required bool series,
  }) {
    final w = size.width - _edge, h = size.height - _edge;
    Color color(int i) => Pastel.covers[(seed + i) % Pastel.covers.length];
    int? volume(int i) => i < volumes.length ? volumes[i] : null;
    // Trois livres au plus : au-delà, la couverture deviendrait trop petite.
    final count = series ? volumes.length.clamp(2, 3) : 1;
    final parts = <_Part>[];
    void add(Quad quad, Color color, {int? volume, bool pages = false}) =>
        parts.add((quad: quad, color: color, volume: volume, pages: pages));

    switch (style) {
      case BookStyle.stack:
        // Chaque livre du dessous dépasse vers la gauche et vers le bas.
        final d = w * 0.055; // épaisseur d'un livre
        final fw = w - _edge - d * count, fh = h - _edge - d * count;
        for (var i = count - 1; i >= 0; i--) {
          final a = Offset(_edge + d * (count - i), _edge + d * i); // coin avant
          final b = a + Offset(-d, d); // coin arrière
          add((a, b, b + Offset(0, fh), a + Offset(0, fh)), Colors.white, pages: true);
          add(
            (a + Offset(0, fh), a + Offset(fw, fh), b + Offset(fw, fh), b + Offset(0, fh)),
            Colors.white,
            pages: true,
          );
          // Le plat arrière, en couleur : une bande au fond des pages.
          final e = b + Offset(d * 0.28, -d * 0.28);
          add((e, b, b + Offset(0, fh), e + Offset(0, fh)), color(i));
          add((e + Offset(0, fh), e + Offset(fw, fh), b + Offset(fw, fh), b + Offset(0, fh)), color(i));
        }
        final o = Offset(_edge + d * count, _edge);
        return _BookShape((o, o + Offset(fw, 0), o + Offset(fw, fh), o + Offset(0, fh)), parts);

      case BookStyle.shelf:
        // L'arête la plus proche sépare la couverture de la première tranche.
        final spine = w * (series ? 0.115 : 0.13);
        final x = w - spine * count;
        double inset(double t) => _edge + h * 0.045 * t; // fuite vers le fond
        for (var i = 0; i < count; i++) {
          final x0 = x + spine * i, x1 = x0 + spine;
          final t0 = i / 3, t1 = (i + 1) / 3;
          add(
            (Offset(x0, inset(t0)), Offset(x1, inset(t1)), Offset(x1, h - inset(t1)), Offset(x0, h - inset(t0))),
            color(i),
            volume: volume(i),
          );
        }
        final far = inset(1.1);
        return _BookShape((Offset(_edge, far), Offset(x, _edge), Offset(x, h - _edge), Offset(_edge, h - far)), parts);

      case BookStyle.box:
        final side = w * 0.07; // flanc droit du coffret (ou tranche du livre)
        final top = series ? h * 0.13 : h * 0.035;
        final fw = w - side;
        if (series) {
          // Les hauts de tomes, inégaux, dépassent du coffret.
          final n = volumes.length.clamp(2, 5);
          final bw = (fw - 10) / n;
          for (var i = 0; i < n; i++) {
            final y = _edge + h * const [0.025, 0.0, 0.04, 0.012, 0.03][i];
            // Le tome 1 est à droite, sens de lecture japonais.
            final left = 6 + bw * (n - 1 - i);
            add(
              (Offset(left, y), Offset(left + bw, y), Offset(left + bw, top + 6), Offset(left, top + 6)),
              color(i + 1),
              volume: volume(i),
            );
          }
        } else {
          // Le dessus des pages.
          add(
            (Offset(side + 2, _edge), Offset(w, _edge), Offset(fw, top), Offset(_edge, top)),
            Colors.white,
            pages: true,
          );
        }
        final lift = series ? h * 0.03 : top - _edge;
        add((Offset(fw, top), Offset(w, top - lift), Offset(w, h - lift), Offset(fw, h - _edge)), color(0));
        return _BookShape((Offset(_edge, top), Offset(fw, top), Offset(fw, h - _edge), Offset(_edge, h - _edge)), parts);
    }
  }
}

Path _quadPath(Quad q) => Path()..addPolygon([q.$1, q.$2, q.$3, q.$4], true);

Paint _stroke(double width) => Paint()
  ..color = Pastel.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// Tout ce qui entoure la couverture : tranches, pages, coffret.
class _BookPainter extends CustomPainter {
  _BookPainter(this.shape);

  final _BookShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    for (final part in shape.parts) {
      final (a, b, c, d) = part.quad;
      final path = _quadPath(part.quad);
      canvas.drawPath(path, Paint()..color = part.color);
      if (part.pages) {
        // Deux traits fins dans la longueur : l'épaisseur du papier.
        final thin = _stroke(0.7)..color = Pastel.ink.withValues(alpha: 0.35);
        final long = (b - a).distance > (d - a).distance;
        for (final t in const [0.3, 0.55]) {
          long
              ? canvas.drawLine(Offset.lerp(a, d, t)!, Offset.lerp(b, c, t)!, thin)
              : canvas.drawLine(Offset.lerp(a, b, t)!, Offset.lerp(d, c, t)!, thin);
        }
      }
      canvas.drawPath(path, _stroke(1.5));
      if (part.volume != null) _number(canvas, part);
    }
  }

  /// Le numéro du tome sur sa tranche, dans une étiquette blanche.
  void _number(Canvas canvas, _Part part) {
    final (a, b, c, d) = part.quad;
    final width = b.dx - a.dx, height = d.dy - a.dy;
    final center = height > width * 3
        ? Offset((a.dx + b.dx) / 2, a.dy + height * 0.12) // tranche entière
        : Offset((a.dx + b.dx) / 2, math.max(a.dy, b.dy) + 9); // haut de tome
    final text = TextPainter(
      text: TextSpan(
        text: '${part.volume}',
        style: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800, fontSize: 11, color: Pastel.ink),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = math.min(1.0, (width - 3) / text.width);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
    text.dispose();
    if (height > width * 3) {
      // Deux filets, comme sur la tranche d'un vrai tome.
      for (final t in const [0.2, 0.9]) {
        canvas.drawLine(Offset.lerp(a, d, t)!, Offset.lerp(b, c, t)!, _stroke(1.1));
      }
    }
  }

  @override
  bool shouldRepaint(_BookPainter old) => true; // la forme dépend de tout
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
