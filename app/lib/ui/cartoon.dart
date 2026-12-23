// La direction artistique « v9 » : sobre, avec quelques touches dessinées.
//
// Le style tient en quatre règles (maquettes v9 du 20 déc.) :
//   1. des cadres à un seul trait fin, légèrement irrégulier, qui se referme
//      toujours (pas d'ombre, pas de hachures) ;
//   2. une typo claire avec du caractère : Bricolage Grotesque pour le
//      français, M PLUS Rounded 1c pour le japonais ;
//   3. la couleur seulement sur les petits éléments (couvertures, pastilles,
//      boutons, badges) ; les grandes cartes restent blanches ;
//   4. un fond papier uni.
// Ce qui se touche s'enfonce et se redessine sous le doigt (pressable.dart).
//
// Les noms des widgets (CartoonBox, CartoonButton…) sont gardés pour que les
// écrans n'aient presque rien à changer.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../sounds.dart';
import 'pressable.dart';
import 'tab_icons.dart';

/// Les couleurs pastel (identiques en clair et en sombre).
abstract final class Pastel {
  static const yellow = Color(0xFFFFE58F);
  static const pink = Color(0xFFFFB3CC);
  static const sky = Color(0xFFA8DDF5);
  static const mint = Color(0xFFA8E6C1);
  static const lavender = Color(0xFFD4C4FF);
  static const flame = Color(0xFFFFA27A);
  static const ink = Color(0xFF2A2A35);

  /// Fond de la fiche d'explication d'une bulle.
  static const panel = Color(0xFFDCEFFA);

  /// Couleur des petites mentions vives (« on reprend ! »).
  static const accentText = Color(0xFFC2185B);

  /// Couleurs des couvertures, choisies par Manga.colorIndex.
  static const covers = [sky, pink, mint, lavender, yellow];

  // Kanji déjà appris (vert) ou nouveaux (rouge) : couleurs plus franches,
  // pour rester lisibles ; un symbole (✓ ou +) double toujours la couleur.
  static const knownBg = Color(0xFFC9F7DD);
  static const knownLine = Color(0xFF0E8A4A);
  static const knownText = Color(0xFF0B5E33);
  static const newBg = Color(0xFFFFE0E0);
  static const newLine = Color(0xFFE5262A);
  static const newText = Color(0xFFB3121A);
}

/// Les couleurs qui changent entre le mode clair et le mode sombre.
class Cartoon extends ThemeExtension<Cartoon> {
  const Cartoon({
    required this.bg,
    required this.card,
    required this.soft,
    required this.ink,
    required this.mute,
    required this.line,
    required this.shadow,
    required this.dot,
    required this.button,
  });

  /// dot : couleur du grain du fond ; shadow n'est plus dessinée (gardée
  /// pour les écrans qui la lisent encore).
  /// button : fond des boutons ronds sans couleur (blanc ou gris).
  final Color bg, card, soft, ink, mute, line, shadow, dot, button;

  static const light = Cartoon(
    bg: Color(0xFFFFFDF6),
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFF1F0EC),
    ink: Color(0xFF2A2A35),
    mute: Color(0xFF55555F),
    line: Color(0xFF2A2A35),
    shadow: Color(0x00000000),
    dot: Color(0x122E3A59),
    button: Color(0xFFFFFFFF),
  );

  static const dark = Cartoon(
    bg: Color(0xFF17161E),
    card: Color(0xFF23212D),
    soft: Color(0xFF2E2B3B),
    ink: Color(0xFFF2F0F7),
    mute: Color(0xFFC3C0D0),
    line: Color(0xFFE6E3EF),
    shadow: Color(0x00000000),
    dot: Color(0x10FFFFFF),
    button: Color(0xFF45434F),
  );

  static Cartoon of(BuildContext context) =>
      Theme.of(context).extension<Cartoon>() ?? light;

  @override
  Cartoon copyWith() => this;

  @override
  Cartoon lerp(Cartoon? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Police du texte et des titres (Bricolage Grotesque), avec M PLUS Rounded 1c
/// en secours pour les kana et les kanji, absents de Bricolage.
const String bodyFont = 'Bricolage';
const String titleFont = 'Bricolage';
const String japaneseFont = 'Rounded';
const List<String> fontFallback = [japaneseFont];

/// Épaisseur des traits de tous les cadres.
const double lineWidth = 1.8;

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? Cartoon.dark : Cartoon.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Pastel.sky,
        brightness: brightness,
      ).copyWith(
        primary: c.ink,
        onPrimary: c.bg,
        surface: c.bg,
        onSurface: c.ink,
        onSurfaceVariant: c.mute,
        secondaryContainer: c.soft,
        onSecondaryContainer: c.ink,
      );
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: bodyFont,
    fontFamilyFallback: fontFallback,
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
    splashFactory: SoundSplash.factory,
  );
  const bold = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: fontFallback,
    fontWeight: FontWeight.w800,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: bold.copyWith(fontSize: 20, color: c.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: c.line, width: lineWidth),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.line, width: lineWidth),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        enableFeedback: false, // le clic vient de SoundSplash
        foregroundBuilder: pressScaleBuilder,
        backgroundColor: Pastel.yellow,
        foregroundColor: Pastel.ink,
        textStyle: bold,
        side: BorderSide(color: c.line, width: lineWidth),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.ink,
        textStyle: bold,
        enableFeedback: false,
        foregroundBuilder: pressScaleBuilder,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        enableFeedback: false,
        foregroundBuilder: pressScaleBuilder,
        foregroundColor: c.ink,
        textStyle: bold,
        side: BorderSide(color: c.line, width: lineWidth),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    // Boutons ronds de Flutter (retour, fermer, page suivante…) : même fond et
    // même trait que SquareIconButton.
    iconButtonTheme: IconButtonThemeData(
      style:
          IconButton.styleFrom(
            foregroundColor: c.ink,
            backgroundColor: c.button,
            disabledBackgroundColor: Colors.transparent,
            enableFeedback: false,
          ).copyWith(
            foregroundBuilder: pressScaleBuilder,
            side: WidgetStateProperty.resolveWith(
              (s) => BorderSide(
                color: s.contains(WidgetState.disabled)
                    ? c.mute.withValues(alpha: 0.35)
                    : c.line,
                width: 1.3,
              ),
            ),
          ),
    ),
    listTileTheme: const ListTileThemeData(enableFeedback: false),
    sliderTheme: SliderThemeData(
      activeTrackColor: Pastel.mint,
      inactiveTrackColor: c.soft,
      thumbColor: c.ink,
      overlayColor: Pastel.mint.withValues(alpha: 0.3),
      trackHeight: 8,
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Pastel.mint : c.card,
      ),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: WidgetStatePropertyAll(c.line),
      trackOutlineWidth: const WidgetStatePropertyAll(lineWidth),
    ),
  );
}

// ---------------------------------------------------------------------------
// Le trait « dessiné » : un hasard reproductible, pour que le même cadre ait
// toujours la même forme d'un affichage à l'autre.
// ---------------------------------------------------------------------------

/// Un cadre à peine irrégulier : coins légèrement décalés, côtés un peu
/// bombés, un seul trait fermé.
Path sketchRect(Size size, {int seed = 0, double wobble = 1.0}) {
  final r = math.Random(
    seed ^ (size.width.round() * 7919 + size.height.round() * 104729),
  );
  double j(double a) => (r.nextDouble() * 2 - 1) * a * wobble;
  const inset = 1.5;
  final w = size.width - inset, h = size.height - inset;
  final corners = [
    Offset(inset + j(1.6), inset + j(1.6)),
    Offset(w + j(1.6), inset + j(1.6)),
    Offset(w + j(1.6), h + j(1.6)),
    Offset(inset + j(1.6), h + j(1.6)),
  ];
  final path = Path()..moveTo(corners[0].dx, corners[0].dy);
  for (var i = 0; i < 4; i++) {
    final a = corners[i], b = corners[(i + 1) % 4];
    final len = (b - a).distance;
    final n = Offset(-(b.dy - a.dy), b.dx - a.dx) / (len == 0 ? 1 : len);
    final bow = j(math.min(len * 0.008 + 0.3, 1.6));
    final mid = (a + b) / 2 + n * bow;
    path.quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
  }
  return path..close();
}

/// Une ellipse à peine bosselée, fermée (onglet actif, boutons ronds, badges).
Path sketchEllipse(Rect rect, {int seed = 0, double wobble = 0.035}) {
  final r = math.Random(
    seed ^ (rect.width.round() * 31 + rect.height.round() * 17),
  );
  final ph = r.nextDouble() * 2 * math.pi;
  const n = 16;
  final pts = <Offset>[
    for (var i = 0; i < n; i++)
      () {
        final a = i * 2 * math.pi / n;
        final s =
            1 +
            wobble * math.sin(2 * a + ph) +
            wobble * 0.6 * math.sin(3 * a + ph * 1.7);
        return rect.center +
            Offset(
              rect.width / 2 * s * math.cos(a),
              rect.height / 2 * s * math.sin(a),
            );
      }(),
  ];
  return _smoothClosed(pts);
}

/// Courbe lisse fermée passant par tous les points (Catmull-Rom).
Path _smoothClosed(List<Offset> pts) {
  final path = Path()..moveTo(pts[0].dx, pts[0].dy);
  final n = pts.length;
  for (var i = 0; i < n; i++) {
    final p0 = pts[(i - 1 + n) % n],
        p1 = pts[i],
        p2 = pts[(i + 1) % n],
        p3 = pts[(i + 2) % n];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path..close();
}

/// Un contour de pilule dont l'épaisseur varie à peine sur la longueur
/// (la barre d'onglets).
Path sketchPill(Size size, {int seed = 0, double amp = 0.8}) {
  final r = math.Random(seed);
  final ph = r.nextDouble() * 2 * math.pi;
  final w = size.width, cy = size.height / 2, base = size.height - 4;
  double th(double x) => base + amp * math.sin(2 * math.pi * x / w * 1.15 + ph);
  final rl = th(0) / 2, rr = th(w) / 2;
  const n = 18;
  final pts = <Offset>[
    for (var i = 0; i <= n; i++)
      () {
        final x = rl + (w - rl - rr) * i / n;
        return Offset(x, cy - th(x) / 2);
      }(),
    for (var i = 1; i < 8; i++)
      () {
        final a = -math.pi / 2 + math.pi * i / 8;
        return Offset(w - rr + rr * math.cos(a), cy + rr * math.sin(a));
      }(),
    for (var i = 0; i <= n; i++)
      () {
        final x = w - rr - (w - rl - rr) * i / n;
        return Offset(x, cy + th(x) / 2);
      }(),
    for (var i = 1; i < 8; i++)
      () {
        final a = math.pi / 2 + math.pi * i / 8;
        return Offset(rl + rl * math.cos(a), cy + rl * math.sin(a));
      }(),
  ];
  return _smoothClosed(pts);
}

/// Un bouton arrondi à l'arrondi imparfait : deux demi-ronds un peu inégaux et
/// des bords qui ondulent à peine.
Path sketchCapsule(Size size, {int seed = 0}) {
  final r = math.Random(seed);
  final a = r.nextDouble() * 2 * math.pi, b = r.nextDouble() * 2 * math.pi;
  const inset = 2.5, n = 12;
  final w = size.width, h = size.height, cy = h / 2;
  final radius = math.min(w, h) / 2 - inset;
  final left = radius + inset, right = w - radius - inset;
  // Un point du contour, écarté vers l'extérieur ([out]) d'une petite ondulation.
  Offset point(Offset p, Offset out) {
    final t = math.atan2((p.dy - cy) / h, (p.dx - w / 2) / w);
    return p + out * (1.5 * math.sin(2 * t + a) + 0.9 * math.sin(3 * t + b));
  }

  Offset end(double x, double angle) {
    final out = Offset.fromDirection(angle);
    return point(Offset(x, cy) + out * radius, out);
  }

  return _smoothClosed([
    for (var i = 0; i < n; i++) point(Offset(left + (right - left) * i / n, inset), const Offset(0, -1)),
    for (var i = 0; i < n; i++) end(right, -math.pi / 2 + math.pi * i / n),
    for (var i = 0; i < n; i++) point(Offset(right - (right - left) * i / n, h - inset), const Offset(0, 1)),
    for (var i = 0; i < n; i++) end(left, math.pi / 2 + math.pi * i / n),
  ]);
}

enum SketchShape { rect, ellipse, pill, capsule }

/// Peint une forme dessinée : remplissage puis contour (plein ou pointillé).
class SketchPainter extends CustomPainter {
  SketchPainter({
    required this.line,
    this.fill,
    this.shape = SketchShape.rect,
    this.seed = 0,
    this.width = lineWidth,
    this.dashed = false,
  });

  final Color line;
  final Color? fill;
  final SketchShape shape;
  final int seed;
  final double width;
  final bool dashed;

  Path _path(Size size) => switch (shape) {
    SketchShape.rect => sketchRect(size, seed: seed),
    SketchShape.ellipse => sketchEllipse(
      (Offset.zero & size).deflate(width / 2 + 0.5),
      seed: seed,
    ),
    SketchShape.pill => sketchPill(size, seed: seed),
    SketchShape.capsule => sketchCapsule(size, seed: seed),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = _path(size);
    if (fill != null && fill!.a > 0) {
      canvas.drawPath(path, Paint()..color = fill!);
    }
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (!dashed) {
      canvas.drawPath(path, stroke);
      return;
    }
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 7, metric.length)),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SketchPainter old) =>
      old.line != line ||
      old.fill != fill ||
      old.shape != shape ||
      old.seed != seed ||
      old.dashed != dashed;
}

/// Fond « papier uni » (maquette v11, choix A du 20 déc) : la couleur du
/// thème et un grain très léger, des points d'un pixel semés au hasard.
/// Graine fixe : le grain ne bouge pas d'un affichage à l'autre.
/// (Le nom vient de l'ancien fond tramé.)
class Halftone extends StatelessWidget {
  const Halftone({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CustomPaint(
      // RepaintBoundary : le grain n'est redessiné que si la taille change.
      painter: _GrainPainter(c.dot),
      isComplex: true,
      child: RepaintBoundary(child: child),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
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
        ..color = color
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GrainPainter old) => old.color != color;
}

/// Une carte au trait dessiné. Blanche par défaut : la couleur est réservée
/// aux petits éléments.
class CartoonBox extends StatelessWidget {
  const CartoonBox({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.shadow = 0,
    this.dashed = false,
    this.onTap,
    this.onLongPress,
    this.seed = 0,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius; // gardé pour la zone de l'effet au toucher
  final double shadow; // ignoré depuis la v9 (plus d'ombre)
  final bool dashed; // contour pointillé = pas encore disponible
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    Widget box(int redraw, ValueChanged<bool>? onHighlight) => CustomPaint(
      painter: SketchPainter(
        line: dashed ? c.mute : c.line,
        fill: dashed ? null : (color ?? c.card),
        seed: seed + redraw,
        dashed: dashed,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          enableFeedback: false,
          onTap: onTap,
          onLongPress: onLongPress,
          onHighlightChanged: onHighlight,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return box(0, null);
    return Pressable(
      depth: 0.03,
      builder: (_, redraw, onHighlight) => box(redraw, onHighlight),
    );
  }
}

/// Le bouton d'action : jaune par défaut, au trait dessiné, sans ombre.
/// [round] : bouts arrondis (cartes de révision). [color] null : même fond que
/// les boutons ronds.
class CartoonButton extends StatelessWidget {
  const CartoonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = Pastel.yellow,
    this.icon,
    this.height = 50,
    this.round = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final IconData? icon;
  final double height;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final enabled = onPressed != null;
    final fg = !enabled ? c.mute : (color == null ? c.ink : Pastel.ink);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        builder: (context, redraw, onHighlight) => SizedBox(
          height: height,
          child: CustomPaint(
            painter: SketchPainter(
              line: c.line,
              fill: enabled ? (color ?? c.button) : c.soft,
              shape: round ? SketchShape.capsule : SketchShape.rect,
              seed: label.hashCode + redraw,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                onHighlightChanged: onHighlight,
                enableFeedback: false,
                borderRadius: BorderRadius.circular(round ? height / 2 : 4),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: fg, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: titleFont,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond à icône (le « + », la roue des réglages, le retour…). Fond
/// blanc en mode clair et gris en mode sombre, sauf si [color] est donnée.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    this.icon,
    this.drawing,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 46,
  });

  final IconData? icon;
  final Widget? drawing; // un dessin de l'appli, à la place de [icon]
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Pressable(
          depth: 0.12,
          builder: (context, redraw, onHighlight) => SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: SketchPainter(
                line: c.line,
                fill: color ?? c.button,
                shape: SketchShape.ellipse,
                seed: tooltip.hashCode + redraw,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  onHighlightChanged: onHighlight,
                  enableFeedback: false,
                  child: Center(child: drawing ?? Icon(icon, size: 22, color: color == null ? c.ink : Pastel.ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le titre d'un écran, centré, souligné d'un petit trait de la couleur de
/// l'onglet.
class StickerTitle extends StatelessWidget {
  const StickerTitle(this.text, {super.key, this.color = Pastel.yellow});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: titleFont,
            fontWeight: FontWeight.w800,
            fontSize: 24,
            color: c.ink,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 32,
          height: 5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ],
    );
  }
}

/// En-tête d'écran : boutons à gauche (leading), titre au centre, boutons à
/// droite (actions).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.color = Pastel.yellow,
    this.actions = const [],
    this.leading = const [],
  });

  final String title;
  final Color color;
  final List<Widget> actions;
  final List<Widget> leading;

  @override
  Widget build(BuildContext context) {
    Widget side(List<Widget> items, Alignment align) => Expanded(
      child: Align(
        alignment: align,
        // Écran étroit : les boutons rapetissent un peu au lieu de déborder.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, w) in items.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                w,
              ],
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      // Hauteur d'un bouton même sans bouton : les titres restent alignés
      // d'un onglet à l'autre.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(
          children: [
            side(leading, Alignment.centerLeft),
            // Le titre rapetisse s'il manque de place (texte agrandi du téléphone).
            // Expanded (et non Flexible) : les deux côtés gardent la même
            // largeur, donc le titre reste au centre de l'écran.
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: StickerTitle(title, color: color),
              ),
            ),
            side(actions, Alignment.centerRight),
          ],
        ),
      ),
    );
  }
}

/// Petit titre de section (« Ma collection », « Badges »…).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        // spaceBetween : le titre à gauche, la mention à droite ; les deux
        // peuvent rétrécir (Flexible) si le texte du téléphone est agrandi.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            flex: 3,
            child: Text(
              text,
              style: TextStyle(
                fontFamily: titleFont,
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: c.ink,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            Flexible(flex: 2, child: trailing!),
          ],
        ],
      ),
    );
  }
}

/// Petite mention vive (« on reprend ! »).
class InkTag extends StatelessWidget {
  const InkTag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Pastel.accentText,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

/// Barre de progression fine, au trait dessiné.
class CartoonProgress extends StatelessWidget {
  const CartoonProgress({
    super.key,
    required this.value,
    this.color = Pastel.yellow,
    this.height = 12,
  });

  final double value; // 0 à 1
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    // Toute la largeur disponible, même dans une colonne alignée à gauche.
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: SketchPainter(line: c.line, fill: c.card, width: 1.4),
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0.0, 1.0),
            child: ColoredBox(color: color),
          ),
        ),
      ),
    );
  }
}

/// La barre d'onglets : une pilule fine au trait continu, icônes seules.
/// L'onglet actif est entouré d'un rond de sa couleur.
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const items = [
    (TabIcon.library, 'Bibliothèque', Pastel.yellow, Sfx.tab1),
    (TabIcon.review, 'Révision', Pastel.pink, Sfx.tab2),
    (TabIcon.course, 'Cours', Pastel.mint, Sfx.tab3),
    (TabIcon.profile, 'Profil', Pastel.lavender, Sfx.tab4),
  ];

  /// Hauteur à laisser libre en bas des écrans pour ne pas passer sous la barre.
  static const double reservedHeight = 88;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 18),
      child: SizedBox(
        width: 280,
        height: 52,
        child: CustomPaint(
          painter: SketchPainter(
            line: c.line,
            fill: c.card,
            shape: SketchShape.pill,
            seed: 7,
            width: 1.4,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < items.length; i++)
                Semantics(
                  selected: i == index,
                  button: true,
                  label: items[i].$2,
                  excludeSemantics: true,
                  // Pas de libellé visible : un appui long affiche le nom de l'onglet.
                  child: Tooltip(
                    message: items[i].$2,
                    child: Pressable(
                      depth: 0.16,
                      builder: (context, redraw, onHighlight) => InkWell(
                        customBorder: const CircleBorder(),
                        enableFeedback: false,
                        onHighlightChanged: onHighlight,
                        onTap: () {
                          sounds.play(items[i].$4);
                          onTap(i);
                        },
                        child: SizedBox(
                          width: 52,
                          height: 48,
                          child: Center(
                            child: SizedBox(
                              width: 42,
                              height: 36,
                              child: CustomPaint(
                                painter: i == index
                                    ? SketchPainter(
                                        line: c.line,
                                        fill: items[i].$3,
                                        shape: SketchShape.ellipse,
                                        seed: i + redraw,
                                        width: 1.4,
                                      )
                                    : null,
                                child: Center(
                                  child: TabGlyph(
                                    items[i].$1,
                                    color: i == index ? Pastel.ink : c.mute,
                                    fill: i == index ? Colors.white : c.card,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un kanji coloré selon qu'il est déjà connu (vert, ✓) ou nouveau (rouge, +).
class KanjiChip extends StatelessWidget {
  const KanjiChip({
    super.key,
    required this.kanji,
    required this.known,
    this.onTap,
  });

  final String kanji;
  final bool known;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = known ? Pastel.knownBg : Pastel.newBg;
    final line = known ? Pastel.knownLine : Pastel.newLine;
    final text = known ? Pastel.knownText : Pastel.newText;
    return Semantics(
      button: onTap != null,
      label: '$kanji, ${known ? 'déjà appris' : 'nouveau'}',
      excludeSemantics: true,
      child: CustomPaint(
        painter: SketchPainter(line: line, fill: bg, seed: kanji.hashCode),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            enableFeedback: false,
            onTap: onTap,
            child: Container(
              // Taille minimale seulement : la case grandit avec le texte agrandi.
              constraints: const BoxConstraints(minWidth: 62, minHeight: 70),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    kanji,
                    style: TextStyle(
                      fontFamily: japaneseFont,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: text,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    known ? '✓ appris' : '+ nouveau',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Les étapes d'un cours déjà terminé : toucher en ouvre une. La toucher à
/// nouveau ne fait rien.
class StepPills extends StatelessWidget {
  const StepPills(this.labels, {super.key, required this.selected, required this.color, required this.onSelected});

  final List<String> labels;
  final int selected;
  final Color color;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
    child: Row(
      spacing: 8,
      children: [
        for (final (i, label) in labels.indexed)
          FilterPill(
            label: label,
            selected: i == selected,
            color: color,
            onTap: () {
              if (i != selected) onSelected(i);
            },
          ),
      ],
    ),
  );
}

/// Pastille de filtre (« Tous », « En cours »…) : nette, ou à l'arrondi
/// imparfait des boutons si [drawn].
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = Pastel.pink,
    this.drawn = false,
  });

  final String label;
  final bool selected, drawn;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final text = Text(
      label,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: selected ? Pastel.ink : (drawn ? c.ink : c.mute),
      ),
    );
    if (drawn) {
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Pressable(
          builder: (context, redraw, onHighlight) => CustomPaint(
            painter: SketchPainter(
              line: c.line,
              fill: selected ? color : c.button,
              shape: SketchShape.capsule,
              seed: label.hashCode + redraw,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const StadiumBorder(),
                enableFeedback: false,
                onTap: onTap,
                onHighlightChanged: onHighlight,
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11), child: text),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? color : c.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? c.line : c.mute.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          enableFeedback: false,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: text,
          ),
        ),
      ),
    );
  }
}
