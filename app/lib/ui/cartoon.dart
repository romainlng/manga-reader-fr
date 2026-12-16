// La direction artistique « cartoon pastel » : couleurs, thème clair/sombre et
// petits widgets réutilisés par tous les écrans.
//
// Le style tient en trois règles :
//   1. des contours foncés épais (2,5 px) ;
//   2. une ombre décalée sans flou (comme un autocollant posé sur la page) ;
//   3. un fond tramé de petits points, comme les trames d'impression des mangas.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Les couleurs pastel (identiques en clair et en sombre).
abstract final class Pastel {
  static const yellow = Color(0xFFFFE58F);
  static const pink = Color(0xFFFFB3CC);
  static const sky = Color(0xFFA8DDF5);
  static const mint = Color(0xFFA8E6C1);
  static const lavender = Color(0xFFD4C4FF);
  static const flame = Color(0xFFFFA27A);
  static const ink = Color(0xFF111111);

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
  });

  final Color bg, card, soft, ink, mute, line, shadow, dot;

  static const light = Cartoon(
    bg: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFFFF1BF),
    ink: Color(0xFF111111),
    mute: Color(0xFF45454F),
    line: Color(0xFF111111),
    shadow: Color(0xFF111111),
    dot: Color(0x1A111111),
  );

  static const dark = Cartoon(
    bg: Color(0xFF16141F),
    card: Color(0xFF262236),
    soft: Color(0xFF322C47),
    ink: Color(0xFFFFFFFF),
    mute: Color(0xFFC9C3DD),
    line: Color(0xFF0A0910),
    shadow: Color(0xFFB9A6FF),
    dot: Color(0x14FFFFFF),
  );

  static Cartoon of(BuildContext context) => Theme.of(context).extension<Cartoon>() ?? light;

  @override
  Cartoon copyWith() => this;

  @override
  Cartoon lerp(Cartoon? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Police du texte (arrondie, avec kana et kanji) et police des titres.
const String bodyFont = 'Rounded';
const String titleFont = 'Dela';

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? Cartoon.dark : Cartoon.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: Pastel.sky,
    brightness: brightness,
  ).copyWith(
    primary: Pastel.ink,
    onPrimary: Colors.white,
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
    scaffoldBackgroundColor: c.bg,
    extensions: [c],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontFamily: titleFont, fontSize: 20, color: c.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: c.line, width: 2.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.line, width: 2.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Pastel.yellow,
        foregroundColor: Pastel.ink,
        textStyle: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800),
        side: BorderSide(color: c.line, width: 2.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.ink,
        textStyle: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        textStyle: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800),
        side: BorderSide(color: c.line, width: 2.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Pastel.mint : c.soft),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: WidgetStatePropertyAll(c.line),
      trackOutlineWidth: const WidgetStatePropertyAll(2.5),
    ),
  );
}

/// Fond tramé : une grille de petits points, comme une trame de manga.
class Halftone extends StatelessWidget {
  const Halftone({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CustomPaint(painter: _DotsPainter(c.dot), child: child);
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 14.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}

/// Une boîte « autocollant » : contour épais et ombre décalée.
class CartoonBox extends StatelessWidget {
  const CartoonBox({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.shadow = 4,
    this.dashed = false,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadow; // décalage de l'ombre, 0 = pas d'ombre
  final bool dashed; // contour pointillé = pas encore disponible
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final shape = BorderRadius.circular(radius);
    Widget box = Container(
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: shape,
        border: dashed ? null : Border.all(color: c.line, width: 2.5),
        boxShadow: shadow > 0 && !dashed
            ? [BoxShadow(color: c.shadow, offset: Offset(shadow, shadow))]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (dashed) {
      box = CustomPaint(
        foregroundPainter: _DashedBorderPainter(c.mute, radius),
        child: box,
      );
    }
    return box;
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1.25), Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 7, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}

/// Le gros bouton d'action : jaune par défaut, qui s'enfonce quand on appuie.
class CartoonButton extends StatefulWidget {
  const CartoonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = Pastel.yellow,
    this.icon,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;
  final double height;

  @override
  State<CartoonButton> createState() => _CartoonButtonState();
}

class _CartoonButtonState extends State<CartoonButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final enabled = widget.onPressed != null;
    final offset = !enabled || _down ? 0.0 : 3.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: widget.height,
          transform: Matrix4.translationValues(3 - offset, 3 - offset, 0),
          decoration: BoxDecoration(
            color: enabled ? widget.color : c.soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line, width: 2.5),
            boxShadow: offset > 0 ? [BoxShadow(color: c.shadow, offset: Offset(offset, offset))] : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: enabled ? Pastel.ink : c.mute, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: titleFont,
                    fontSize: 16,
                    color: enabled ? Pastel.ink : c.mute,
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

/// Bouton carré à icône (le « + », la roue des réglages, le retour…).
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SizedBox(
          width: 46,
          height: 46,
          child: CartoonBox(
            color: color,
            radius: 14,
            shadow: 3,
            padding: EdgeInsets.zero,
            onTap: onPressed,
            child: Center(
              child: Icon(icon, size: 24, color: color == null ? c.ink : Pastel.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le titre d'un écran, posé de travers comme un autocollant.
class StickerTitle extends StatelessWidget {
  const StickerTitle(this.text, {super.key, this.color = Pastel.yellow});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Transform.rotate(
      angle: -2 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.line, width: 2.5),
          boxShadow: [BoxShadow(color: c.shadow, offset: const Offset(3, 3))],
        ),
        child: Text(
          text,
          style: const TextStyle(fontFamily: titleFont, fontSize: 28, color: Pastel.ink, height: 1.2),
        ),
      ),
    );
  }
}

/// En-tête d'écran : titre autocollant à gauche, boutons à droite.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.color = Pastel.yellow, this.actions = const []});

  final String title;
  final Color color;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Row(
        children: [
          // Expanded (et pas Flexible + Spacer, qui partagent la place en deux) :
          // le titre prend toute la largeur libre et ne rapetisse que s'il le faut.
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(fit: BoxFit.scaleDown, child: StickerTitle(title, color: color)),
            ),
          ),
          for (final a in actions) ...[const SizedBox(width: 10), a],
        ],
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
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(text, style: TextStyle(fontFamily: titleFont, fontSize: 19, color: c.ink))),
          ?trailing,
        ],
      ),
    );
  }
}

/// Étiquette noire en capitales (« ON REPREND ! »).
class InkTag extends StatelessWidget {
  const InkTag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: Pastel.ink, borderRadius: BorderRadius.circular(8)),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5),
      ),
    );
  }
}

/// Barre de progression épaisse avec contour.
class CartoonProgress extends StatelessWidget {
  const CartoonProgress({super.key, required this.value, this.color = Pastel.pink, this.height = 12});

  final double value; // 0 à 1
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: Pastel.ink, width: 2),
      ),
      padding: const EdgeInsets.all(1.5),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height / 2)),
        ),
      ),
    );
  }
}

/// La barre d'onglets qui flotte au-dessus du contenu (comme sur Instagram).
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const items = [
    (Icons.auto_stories_outlined, 'Bibliothèque'),
    (Icons.style_outlined, 'Révision'),
    (Icons.edit_outlined, 'Cours'),
    (Icons.person_outline, 'Profil'),
  ];

  /// Hauteur à laisser libre en bas des écrans pour ne pas passer sous la barre.
  static const double reservedHeight = 104;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.line, width: 2.5),
          boxShadow: [BoxShadow(color: c.shadow, offset: const Offset(4, 4))],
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
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onTap(i),
                  child: Container(
                    width: 82,
                    height: 56,
                    decoration: BoxDecoration(
                      color: i == index ? Pastel.yellow : null,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: i == index ? Pastel.ink : Colors.transparent, width: 2.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(items[i].$1, size: 24, color: i == index ? Pastel.ink : c.mute),
                        Text(
                          items[i].$2,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: i == index ? Pastel.ink : c.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Un kanji coloré selon qu'il est déjà connu (vert, ✓) ou nouveau (rouge, +).
class KanjiChip extends StatelessWidget {
  const KanjiChip({super.key, required this.kanji, required this.known, this.onTap});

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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          // Taille minimale seulement : la case grandit avec le texte agrandi.
          constraints: const BoxConstraints(minWidth: 62, minHeight: 70),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: line, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(kanji, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: text, height: 1.1)),
              Text(known ? '✓ appris' : '+ nouveau',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: text)),
            ],
          ),
        ),
      ),
    );
  }
}
