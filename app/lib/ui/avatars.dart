// Les avatars du profil : des personnages originaux dans un style anime
// simple, peints par le code (aucune image, aucun personnage existant).
//
// Chaque personnage = les mêmes traits de visage + sa coiffure, sa tenue et
// un accessoire. Tout est dessiné dans une boîte de 100 x 100.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cartoon.dart';

/// Le nom de chaque valeur est enregistré dans les préférences : ne pas
/// renommer (en ajouter à la fin est sans danger).
enum Avatar {
  hana('Hana', Pastel.sky),
  riku('Riku', Pastel.mint),
  judoka('Judoka', Pastel.yellow),
  nekomimi('Neko', Pastel.lavender),
  megane('Megane', Pastel.pink),
  ninja('Ninja', Pastel.flame),
  rocker('Rocker', Pastel.sky),
  hime('Hime', Pastel.mint),
  kitsune('Kitsune', Pastel.pink),
  majo('Majo', Pastel.yellow),
  tsuin('Tsuin', Pastel.mint),
  mike('Mike', Pastel.sky);

  const Avatar(this.label, this.background);
  final String label;
  final Color background;

  static Avatar? byName(String name) => values.where((a) => a.name == name).firstOrNull;
}

/// Le rond du profil : l'avatar choisi, ou la première lettre du pseudo.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, required this.avatar, this.letter = '', this.size = 64, this.selected = false});

  final Avatar? avatar;
  final String letter;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c.line, width: selected ? 3.5 : 1.5),
      ),
      decoration: BoxDecoration(color: avatar?.background ?? Pastel.pink, shape: BoxShape.circle),
      child: avatar == null
          ? Text(
              letter,
              style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: size * 0.44, color: Pastel.ink),
            )
          : ClipOval(child: CustomPaint(size: Size.square(size), painter: AvatarPainter(avatar!))),
    );
  }
}

const _skin = Color(0xFFFFE3D0);
const _white = Color(0xFFFFFFFF);

class AvatarPainter extends CustomPainter {
  AvatarPainter(this.avatar);

  final Avatar avatar;

  late Canvas _c;
  final _line = Paint()
    ..color = Pastel.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.9
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // ---------------------------------------------------------------- outils

  void _shape(Path p, Color fill) {
    _c.drawPath(p, Paint()..color = fill);
    _c.drawPath(p, _line);
  }

  void _stroke(Path p, [double width = 1.9, Color color = Pastel.ink]) => _c.drawPath(
    p,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  void _dot(double x, double y, double rx, double ry, Color color) =>
      _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), Paint()..color = color);

  /// Dessine [draw], puis son reflet de l'autre côté du visage.
  void _both(void Function() draw) {
    draw();
    _c.save();
    _c.translate(100, 0);
    _c.scale(-1, 1);
    draw();
    _c.restore();
  }

  // ---------------------------------------------------------------- visage

  void _body(Color cloth) {
    _shape(
      Path()
        ..moveTo(12, 104)
        ..cubicTo(14, 90, 28, 86, 42, 84)
        ..lineTo(58, 84)
        ..cubicTo(72, 86, 86, 90, 88, 104)
        ..close(),
      cloth,
    );
    _shape(
      Path()
        ..moveTo(43, 72)
        ..lineTo(43, 85)
        ..quadraticBezierTo(50, 92, 57, 85)
        ..lineTo(57, 72)
        ..close(),
      _skin,
    );
  }

  void _head() {
    _both(() => _shape(Path()..addOval(const Rect.fromLTWH(22, 50, 9, 13)), _skin));
    _shape(
      Path()
        ..moveTo(26, 47)
        ..cubicTo(26, 66, 38, 78, 50, 80)
        ..cubicTo(62, 78, 74, 66, 74, 47)
        ..cubicTo(74, 30, 62, 24, 50, 24)
        ..cubicTo(38, 24, 26, 30, 26, 47)
        ..close(),
      _skin,
    );
  }

  /// Grands yeux brillants, joues roses et petite bouche.
  void _face(Color iris, {bool smile = true, bool wink = false, bool mouth = true, Color brow = Pastel.ink}) {
    void eye() {
      final shape = Path()..addOval(const Rect.fromLTWH(34.2, 49, 10.6, 15));
      _c.drawPath(shape, Paint()..color = _white);
      _c.save();
      _c.clipPath(shape);
      _dot(39.8, 57.5, 4.8, 7, iris);
      _dot(39.8, 55.8, 2.7, 4, Pastel.ink);
      _c.restore();
      _dot(41.6, 53.2, 1.9, 2.3, _white);
      _dot(38, 60.6, 1, 1.2, _white);
      // Paupière épaisse avec un petit cil vers l'extérieur.
      _stroke(
        Path()
          ..moveTo(32, 53.6)
          ..quadraticBezierTo(34, 48.4, 39.6, 48.2)
          ..quadraticBezierTo(43.6, 48.3, 45.4, 51.6),
        2.6,
      );
    }

    eye();
    if (wink) {
      _stroke(
        Path()
          ..moveTo(55, 57.5)
          ..quadraticBezierTo(60.5, 51.5, 67, 57),
        2.6,
      );
    } else {
      _c.save();
      _c.translate(100, 0);
      _c.scale(-1, 1);
      eye();
      _c.restore();
    }
    _both(
      () => _stroke(
        Path()
          ..moveTo(34, 43.5)
          ..quadraticBezierTo(38.5, 41, 43, 43),
        1.5,
        brow,
      ),
    );
    _both(() => _dot(33.5, 66, 3.8, 2.2, const Color(0x99FF9DB0)));
    if (!mouth) return;
    if (smile) {
      _shape(
        Path()
          ..moveTo(45.5, 68.5)
          ..quadraticBezierTo(50, 70, 54.5, 68.5)
          ..quadraticBezierTo(53.5, 74.5, 50, 74.5)
          ..quadraticBezierTo(46.5, 74.5, 45.5, 68.5)
          ..close(),
        const Color(0xFFF0788C),
      );
    } else {
      _stroke(
        Path()
          ..moveTo(46.5, 70.5)
          ..quadraticBezierTo(50, 73, 53.5, 70.5),
        1.8,
      );
    }
  }

  // -------------------------------------------------------------- coiffures

  /// Masse de cheveux derrière la tête, jusqu'à la hauteur [bottom].
  void _backHair(Color color, double bottom, {double width = 33}) => _shape(
    Path()
      ..moveTo(50 - width, bottom)
      ..cubicTo(50 - width - 4, 60, 50 - width - 2, 15, 50, 14)
      ..cubicTo(50 + width + 2, 15, 50 + width + 4, 60, 50 + width, bottom)
      ..quadraticBezierTo(50, bottom + 6, 50 - width, bottom)
      ..close(),
    color,
  );

  /// Calotte et frange : [points] donne le bas de la frange, de gauche à
  /// droite, en (creux, pointe, creux…).
  void _bangs(Color color, List<Offset> points) {
    final p = Path()
      ..moveTo(points.first.dx, points.first.dy)
      ..cubicTo(18, 14, 38, 11, 50, 11)
      ..cubicTo(62, 11, 82, 14, points.last.dx, points.last.dy);
    for (var i = points.length - 2; i >= 0; i--) {
      final a = points[i + 1], b = points[i];
      final mid = Offset((a.dx + b.dx) / 2, math.max(a.dy, b.dy) - 1);
      p.quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    }
    _shape(p..close(), color);
  }

  /// Reflet clair sur le dessus des cheveux.
  void _shine([Color color = const Color(0x88FFFFFF)]) => _stroke(
    Path()
      ..moveTo(34, 26)
      ..quadraticBezierTo(41, 20.5, 49, 20),
    3,
    color,
  );

  /// Cheveux en pics : [tips] = pointes, de gauche à droite.
  void _spikes(Color color, List<Offset> tips, List<Offset> fringe) {
    final p = Path()..moveTo(25, 52);
    for (var i = 0; i < tips.length; i++) {
      p.lineTo(tips[i].dx, tips[i].dy);
      if (i < tips.length - 1) {
        final mid = (tips[i] + tips[i + 1]) / 2;
        final inner = Offset.lerp(mid, const Offset(50, 42), 0.32)!;
        p.lineTo(inner.dx, inner.dy);
      }
    }
    p.lineTo(75, 52);
    for (final f in fringe.reversed) {
      p.lineTo(f.dx, f.dy);
    }
    _shape(p..close(), color);
  }

  void _triangleEar(Color outer, Color inner) => _both(() {
    _shape(
      Path()
        ..moveTo(21, 32)
        ..quadraticBezierTo(19, 12, 24, 4)
        ..quadraticBezierTo(35, 9, 42, 19)
        ..close(),
      outer,
    );
    _c.drawPath(
      Path()
        ..moveTo(25.5, 25)
        ..quadraticBezierTo(24.5, 15, 26.5, 10.5)
        ..quadraticBezierTo(32, 13.5, 36, 19)
        ..close(),
      Paint()..color = inner,
    );
  });

  /// Col croisé (judogi, kimono). Le pan gauche de la personne (à droite pour
  /// nous) passe toujours par-dessus : l'inverse est réservé aux défunts.
  void _crossCollar(Color band) {
    _c.save();
    _c.clipRect(const Rect.fromLTRB(0, 84.5, 100, 110)); // ne monte pas sur le cou
    for (final (from, to) in [(39.0, 63.0), (61.0, 37.0)]) {
      final p = Path()..moveTo(from, 80)..lineTo(to, 103);
      _stroke(p, 9);
      _stroke(p, 5.4, band);
    }
    _c.restore();
  }

  // ------------------------------------------------------------ personnages

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    canvas.save();
    canvas.scale(size.width / 100);
    switch (avatar) {
      case Avatar.hana:
        const hair = Color(0xFFFF9EBB);
        _backHair(hair, 92);
        _body(_white);
        // Col marin et foulard.
        _both(() => _shape(Path()..moveTo(41, 83)..lineTo(24, 88)..lineTo(30, 100)..lineTo(50, 99)..close(), const Color(0xFF5B7FBF)));
        _shape(Path()..moveTo(50, 96)..lineTo(42, 92)..lineTo(42, 101)..close(), const Color(0xFFFF6B7D));
        _shape(Path()..moveTo(50, 96)..lineTo(58, 92)..lineTo(58, 101)..close(), const Color(0xFFFF6B7D));
        _head();
        _face(const Color(0xFF6BA8E5), brow: const Color(0xFFC25F80));
        _bangs(hair, const [Offset(23, 58), Offset(31, 40), Offset(38, 46), Offset(44, 37), Offset(52, 46), Offset(58, 37), Offset(64, 46), Offset(69, 40), Offset(77, 58)]);
        _shine();
        _flower(73, 27, Pastel.yellow, const Color(0xFFFFFFFF));
      case Avatar.riku:
        const hair = Color(0xFFFF9A57);
        _body(const Color(0xFF5BB98B));
        _stroke(Path()..moveTo(38, 86)..quadraticBezierTo(50, 97, 62, 86), 3.4, _white);
        _head();
        _face(const Color(0xFF5AA469), brow: const Color(0xFFB65B1E));
        _spikes(hair, const [Offset(13, 44), Offset(12, 26), Offset(24, 13), Offset(40, 3), Offset(58, 2), Offset(74, 9), Offset(87, 23), Offset(88, 43)],
            const [Offset(31, 40), Offset(37, 48), Offset(43, 37), Offset(50, 47), Offset(56, 36), Offset(64, 46), Offset(69, 39)]);
        _shine();
      case Avatar.judoka:
        const hair = Color(0xFF4A4654);
        _body(_white);
        _crossCollar(_white);
        _head();
        _face(const Color(0xFF8A5A3C), smile: false);
        _spikes(hair, const [Offset(20, 40), Offset(20, 25), Offset(32, 13), Offset(47, 8), Offset(63, 10), Offset(77, 21), Offset(81, 38)],
            const [Offset(29, 40), Offset(36, 37), Offset(42, 42), Offset(50, 34), Offset(60, 41), Offset(70, 37)]);
        _shine(const Color(0x55FFFFFF));
        // Pansement sur la joue : un combat de plus.
        _c.save();
        _c.translate(66, 67);
        _c.rotate(-0.4);
        _shape(Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5.5, -2.4, 11, 4.8), const Radius.circular(2.2))), const Color(0xFFFFC98F));
        _c.restore();
      case Avatar.nekomimi:
        const hair = Color(0xFF9BD8C0);
        _backHair(hair, 76, width: 32);
        _body(const Color(0xFFFFD36B));
        _head();
        _face(const Color(0xFFE6A23C), wink: true, brow: const Color(0xFF4C8A74));
        _triangleEar(hair, const Color(0xFFFFC4D3));
        _bangs(hair, const [Offset(21, 66), Offset(30, 40), Offset(36, 47), Offset(42, 36), Offset(50, 47), Offset(58, 36), Offset(64, 47), Offset(70, 40), Offset(79, 66)]);
        _shine();
        // Clochette.
        _dot(50, 93, 5.4, 5.4, Pastel.ink);
        _dot(50, 93, 3.8, 3.8, const Color(0xFFFFF0B8));
        _stroke(Path()..moveTo(50, 93)..lineTo(50, 96.5), 1.4);
      case Avatar.megane:
        const hair = Color(0xFF8E7CC3);
        _backHair(hair, 80, width: 32);
        _body(const Color(0xFFFFF3D6));
        _shape(Path()..moveTo(50, 90)..lineTo(38, 84)..lineTo(36, 96)..close(), _white);
        _shape(Path()..moveTo(50, 90)..lineTo(62, 84)..lineTo(64, 96)..close(), _white);
        _head();
        _face(const Color(0xFF7A5CC0), smile: false, brow: const Color(0xFF55418C));
        _bangs(hair, const [Offset(21, 68), Offset(27, 44), Offset(40, 40), Offset(56, 30), Offset(66, 41), Offset(73, 45), Offset(79, 68)]);
        _shine();
        _both(() {
          _c.drawCircle(const Offset(39.6, 57), 10.2, Paint()..color = const Color(0x33FFFFFF));
          _stroke(Path()..addOval(Rect.fromCircle(center: const Offset(39.6, 57), radius: 10.2)), 2.2, const Color(0xFFD1495B));
        });
        _stroke(Path()..moveTo(49, 56)..quadraticBezierTo(50, 55, 51, 56), 2.2, const Color(0xFFD1495B));
      case Avatar.ninja:
        const cloth = Color(0xFF4B5A86);
        _body(cloth);
        _head();
        _face(const Color(0xFFD1495B), mouth: false);
        // Mèches, capuche, bandeau et masque.
        _bangs(const Color(0xFF3B3745), const [Offset(28, 46), Offset(34, 38), Offset(41, 47), Offset(47, 36), Offset(55, 47), Offset(62, 37), Offset(72, 46)]);
        _shape(
          Path()
            ..moveTo(24, 62)
            ..cubicTo(14, 22, 34, 8, 50, 8)
            ..cubicTo(66, 8, 86, 22, 76, 62)
            ..cubicTo(78, 42, 70, 31, 50, 31)
            ..cubicTo(30, 31, 22, 42, 24, 62)
            ..close(),
          cloth,
        );
        _shape(
          Path()
            ..moveTo(25, 60)
            ..quadraticBezierTo(50, 70, 75, 60)
            ..cubicTo(74, 74, 62, 84, 50, 85)
            ..cubicTo(38, 84, 26, 74, 25, 60)
            ..close(),
          cloth,
        );
        _shape(
          Path()
            ..moveTo(23, 33)
            ..quadraticBezierTo(50, 19, 77, 33)
            ..lineTo(77, 24)
            ..quadraticBezierTo(50, 10, 23, 24)
            ..close(),
          const Color(0xFFFF6B7D),
        );
        _shape(Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(41, 15.5, 18, 9.5), const Radius.circular(2.5))), const Color(0xFFE3E6EE));
      case Avatar.rocker:
        const hair = Color(0xFFFFE07A);
        _backHair(hair, 78, width: 31);
        _body(const Color(0xFF3F3D4D));
        _stroke(Path()..moveTo(30, 87)..lineTo(56, 103), 3.4, const Color(0xFFD1495B)); // sangle de guitare
        _head();
        _face(const Color(0xFF3FA7A3), wink: true, brow: const Color(0xFFB98A1D));
        _bangs(hair, const [Offset(21, 66), Offset(27, 47), Offset(34, 53), Offset(42, 45), Offset(56, 31), Offset(66, 40), Offset(73, 46), Offset(79, 64)]);
        _shine(const Color(0xBBFFFFFF));
        // Casque audio.
        _stroke(Path()..moveTo(20, 50)..cubicTo(16, 0, 84, 0, 80, 50), 6.2);
        _stroke(Path()..moveTo(20, 50)..cubicTo(16, 0, 84, 0, 80, 50), 3, const Color(0xFFFF6B7D));
        _both(() => _shape(Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 45, 11, 20), const Radius.circular(5))), const Color(0xFFFF6B7D)));
      case Avatar.hime:
        const hair = Color(0xFF3F3A4B);
        _backHair(hair, 104, width: 34);
        _body(const Color(0xFFFF8FA8));
        _crossCollar(_white);
        _head();
        _face(const Color(0xFFB0476B), smile: false);
        // Coupe « hime » : frange droite et mèches carrées aux joues.
        _shape(
          Path()
            ..moveTo(21, 72)
            ..cubicTo(16, 18, 36, 11, 50, 11)
            ..cubicTo(64, 11, 84, 18, 79, 72)
            ..lineTo(70, 72)
            ..quadraticBezierTo(72, 54, 69, 43)
            ..quadraticBezierTo(50, 46, 31, 43)
            ..quadraticBezierTo(28, 54, 30, 72)
            ..close(),
          hair,
        );
        _shine(const Color(0x55FFFFFF));
        _flower(27, 28, const Color(0xFFFF6B7D), Pastel.yellow);
      case Avatar.kitsune:
        const hair = Color(0xFFF4F0FA);
        _backHair(hair, 90, width: 32);
        _body(const Color(0xFFD1495B));
        _crossCollar(_white);
        _head();
        _face(const Color(0xFFE8883A), brow: const Color(0xFF9A93A8));
        _triangleEar(hair, const Color(0xFFFFB27A));
        _bangs(hair, const [Offset(21, 66), Offset(29, 42), Offset(36, 48), Offset(46, 34), Offset(50, 45), Offset(54, 34), Offset(64, 48), Offset(71, 42), Offset(79, 66)]);
        // Marques rouges de renard sur les joues.
        _both(() {
          _stroke(Path()..moveTo(27.5, 62.5)..lineTo(32.5, 63.5), 1.7, const Color(0xFFE5484D));
          _stroke(Path()..moveTo(28.8, 67)..lineTo(33.4, 67), 1.7, const Color(0xFFE5484D));
        });
      case Avatar.majo:
        const hair = Color(0xFF7FB2F0);
        const hat = Color(0xFF6C5BA8);
        _backHair(hair, 90, width: 33);
        _body(hat);
        _head();
        _face(const Color(0xFF8B5CC7), brow: const Color(0xFF3F6CA8));
        _bangs(hair, const [Offset(20, 68), Offset(29, 44), Offset(35, 49), Offset(43, 38), Offset(49, 48), Offset(57, 37), Offset(64, 48), Offset(71, 43), Offset(80, 68)]);
        // Chapeau pointu qui retombe.
        _shape(
          Path()
            ..moveTo(26, 30)
            ..quadraticBezierTo(36, 10, 50, 3)
            ..quadraticBezierTo(66, -3, 80, 9)
            ..quadraticBezierTo(68, 9, 67, 15)
            ..quadraticBezierTo(72, 22, 74, 30)
            ..close(),
          hat,
        );
        _shape(Path()..addOval(const Rect.fromLTWH(7, 25, 86, 13)), hat);
        _stroke(Path()..moveTo(29, 26)..quadraticBezierTo(50, 32, 71.5, 26), 4.4, Pastel.yellow);
      case Avatar.tsuin:
        const hair = Color(0xFFC3A6F2);
        // Deux couettes hautes, puis la calotte.
        _both(() {
          _shape(
            Path()
              ..moveTo(24, 24)
              ..cubicTo(6, 18, -2, 40, 6, 82)
              ..cubicTo(12, 74, 14, 78, 17, 84)
              ..cubicTo(22, 66, 25, 48, 28, 34)
              ..close(),
            hair,
          );
        });
        _body(const Color(0xFFFFB3CC));
        _shape(Path()..moveTo(50, 92)..lineTo(39, 86)..lineTo(39, 98)..close(), _white);
        _shape(Path()..moveTo(50, 92)..lineTo(61, 86)..lineTo(61, 98)..close(), _white);
        _head();
        _face(const Color(0xFFE05C8A), brow: const Color(0xFF7D5DB8));
        _bangs(hair, const [Offset(23, 56), Offset(31, 41), Offset(38, 47), Offset(45, 36), Offset(50, 46), Offset(55, 36), Offset(62, 47), Offset(69, 41), Offset(77, 56)]);
        _shine();
        _both(() {
          _shape(Path()..moveTo(25, 26)..lineTo(13, 18)..lineTo(15, 31)..close(), const Color(0xFFFF6B7D));
          _shape(Path()..moveTo(25, 26)..lineTo(33, 14)..lineTo(36, 25)..close(), const Color(0xFFFF6B7D));
          _shape(Path()..addOval(Rect.fromCircle(center: const Offset(25, 25), radius: 3.4)), const Color(0xFFFF6B7D));
        });
      case Avatar.mike:
        _mikeCat();
    }
    canvas.restore();
  }

  void _flower(double x, double y, Color petals, Color heart) {
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      _shape(Path()..addOval(Rect.fromCircle(center: Offset(x + 5 * math.cos(a), y + 5 * math.sin(a)), radius: 4.1)), petals);
    }
    _shape(Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: 3)), heart);
  }

  /// Mike, le chat tricolore (三毛猫) des histoires de Yonde.
  void _mikeCat() {
    const orange = Color(0xFFFFB066), black = Color(0xFF55505E);
    _shape(Path()..moveTo(22, 104)..cubicTo(22, 84, 36, 78, 50, 78)..cubicTo(64, 78, 78, 84, 78, 104)..close(), _white);
    void ear(Color color) {
      _shape(Path()..moveTo(17, 46)..quadraticBezierTo(14, 22, 20, 12)..quadraticBezierTo(33, 16, 43, 29)..close(), color);
      _c.drawPath(Path()..moveTo(22, 34)..quadraticBezierTo(21, 24, 23.5, 19)..quadraticBezierTo(30, 21.5, 35, 28)..close(), Paint()..color = const Color(0xFFFFC4D3));
    }

    ear(orange);
    _c.save();
    _c.translate(100, 0);
    _c.scale(-1, 1);
    ear(black);
    _c.restore();
    final head = Path()
      ..moveTo(12, 56)
      ..cubicTo(12, 34, 30, 25, 50, 25)
      ..cubicTo(70, 25, 88, 34, 88, 56)
      ..cubicTo(88, 74, 70, 84, 50, 84)
      ..cubicTo(30, 84, 12, 74, 12, 56)
      ..close();
    _c.drawPath(head, Paint()..color = _white);
    _c.save();
    _c.clipPath(head);
    _dot(25, 33, 19, 16, orange);
    _dot(77, 33, 19, 17, black);
    _c.restore();
    _c.drawPath(head, _line);
    _both(() {
      _dot(35, 57, 5.6, 7, Pastel.ink);
      _dot(37, 54, 2, 2.4, _white);
      _dot(33.4, 60, 1, 1.2, _white);
      _dot(24, 67, 4.4, 2.6, const Color(0x99FF9DB0));
      _stroke(Path()..moveTo(17, 62)..lineTo(6, 60), 1.5);
      _stroke(Path()..moveTo(17, 68)..lineTo(7, 70), 1.5);
      _stroke(Path()..moveTo(50, 67.5)..quadraticBezierTo(49, 72.5, 43.5, 71.5), 1.9);
    });
    _shape(Path()..moveTo(47, 63.5)..lineTo(53, 63.5)..lineTo(50, 67)..close(), const Color(0xFFFF9DB0));
    // Collier et clochette.
    _stroke(Path()..moveTo(31, 85)..quadraticBezierTo(50, 93, 69, 85), 5.6);
    _stroke(Path()..moveTo(31, 85)..quadraticBezierTo(50, 93, 69, 85), 2.8, const Color(0xFFFF6B7D));
    _shape(Path()..addOval(Rect.fromCircle(center: const Offset(50, 92.5), radius: 4.2)), Pastel.yellow);
  }

  @override
  bool shouldRepaint(AvatarPainter old) => old.avatar != avatar;
}
