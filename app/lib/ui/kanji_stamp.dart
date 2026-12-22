// Un kanji de ta collection, imprimé comme un tampon : une tache de couleur
// pastel, le kanji en couleur un peu décalé, puis le même à l'encre par-dessus
// (le défaut de calage des vieux magazines de manga).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'blob_ring.dart' show blobPath;
import 'cartoon.dart';
import 'pressable.dart';

class KanjiStamp extends StatelessWidget {
  const KanjiStamp(this.kanji, {super.key, this.onTap, this.delay, this.caption});

  final String kanji;
  final VoidCallback? onTap;

  /// Rang d'apparition : les tampons se posent l'un après l'autre. null : le
  /// tampon est déjà là.
  final int? delay;

  /// Petit texte sous le tampon (le sens).
  final String? caption;

  static const _colors = [
    (Pastel.yellow, Color(0xFFFF8A5B)),
    (Pastel.pink, Color(0xFFE8588A)),
    (Pastel.sky, Color(0xFF3D9BD1)),
    (Pastel.mint, Color(0xFF2FA86B)),
    (Pastel.lavender, Color(0xFF8A68E0)),
  ];

  /// (tache, décalage) de ce caractère : toujours les mêmes d'un écran à l'autre.
  static (Color, Color) colorsOf(String char) => _colors[char.runes.first % _colors.length];

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    // En sombre : tache adoucie et encre blanche, pour lire ce qui dépasse.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final code = kanji.runes.first; // couleur et angle stables pour un kanji
    final (paper, print) = colorsOf(kanji);
    Widget glyph(Color color) => Text(
      kanji,
      textScaler: TextScaler.noScaling,
      style: TextStyle(fontFamily: japaneseFont, fontSize: 44, fontWeight: FontWeight.w800, height: 1, color: color),
    );
    Widget stamp = AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _StainPainter(dark ? paper.withValues(alpha: 0.28) : paper, angle: code * 0.7),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: FittedBox(
            child: Transform.rotate(
              angle: ((code % 7) - 3) * 0.025,
              child: Stack(
                children: [
                  Transform.translate(offset: const Offset(2.6, 2.2), child: glyph(print)),
                  glyph(dark ? Colors.white : Pastel.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final rank = delay;
    if (rank != null && animate(context)) {
      final start = 0.08 * math.min(rank, 7);
      stamp = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 750),
        curve: Interval(start, start + 0.44, curve: Curves.easeOutBack),
        builder: (_, v, child) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          // De haut en bas : le tampon s'approche de la feuille.
          child: Transform.scale(scale: 1.5 - 0.5 * v, child: child),
        ),
        child: stamp,
      );
    }
    return Semantics(
      button: onTap != null,
      label: caption == null ? kanji : '$kanji, $caption',
      excludeSemantics: true,
      child: Pressable(
        depth: 0.1,
        builder: (_, _, onHighlight) => InkWell(
          customBorder: const CircleBorder(),
          enableFeedback: false,
          onTap: onTap,
          onHighlightChanged: onHighlight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: stamp),
              if (caption != null)
                Text(
                  caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.mute),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StainPainter extends CustomPainter {
  _StainPainter(this.color, {required this.angle});

  final Color color;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(angle);
    final r = size.shortestSide / 2 - 5;
    canvas.drawPath(blobPath(Offset.zero, r), Paint()..color = color);
    // Une éclaboussure, toujours près du bord.
    canvas.drawCircle(Offset(r * 0.95, r * 0.42), r * 0.09, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StainPainter old) => old.color != color || old.angle != angle;
}
