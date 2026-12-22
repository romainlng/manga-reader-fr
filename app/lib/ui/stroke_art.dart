// Le dessin des caractères, trait par trait : le tampon coloré (carte réussie,
// carte de lecture) et le carré où l'on écrit.

import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../strokes.dart';
import 'blob_ring.dart' show blobPath;
import 'cartoon.dart';
import 'kanji_stamp.dart';
import 'pressable.dart';

StrokeBook? _book;

/// Les traits de KanjiVG, lus une seule fois.
Future<StrokeBook> loadStrokes() async {
  if (_book != null) return _book!;
  try {
    return _book = StrokeBook(await rootBundle.load('assets/strokes/kanjivg.bin'));
  } catch (e) {
    debugPrint('Tracés indisponibles, cartes en texte : $e');
    return StrokeBook.empty();
  }
}

/// Couleur du trait à suivre.
Color guideColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFF8DB4) : const Color(0xFFE8588A);

const double _brush = 7; // épaisseur du pinceau, sur 109

Path _path(Stroke s) {
  final d = s.data;
  final path = Path()..moveTo(d[0], d[1]);
  for (var i = 2; i + 5 < d.length; i += 6) {
    path.cubicTo(d[i], d[i + 1], d[i + 2], d[i + 3], d[i + 4], d[i + 5]);
  }
  return path;
}

Paint _pen(Color color, [double width = _brush]) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

// ------------------------------------------------------------------ tampon

/// Un mot dessiné en tampons colorés, comme dans « Ma collection ». Avec
/// [order], les traits se redessinent un à un, numérotés.
class StrokeStamp extends StatefulWidget {
  const StrokeStamp(this.word, {super.key, required this.book, this.order = false, this.replay = 0});

  final String word;
  final StrokeBook book;
  final bool order;

  /// À changer pour rejouer le tracé.
  final int replay;

  @override
  State<StrokeStamp> createState() => _StrokeStampState();
}

class _StrokeStampState extends State<StrokeStamp> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this);
  bool _started = false;

  List<String> get _chars => [for (final r in widget.word.runes) String.fromCharCode(r)];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _start();
    _started = true;
  }

  @override
  void didUpdateWidget(StrokeStamp old) {
    super.didUpdateWidget(old);
    if (old.word != widget.word || old.order != widget.order || old.replay != widget.replay) _start();
  }

  void _start() {
    final strokes = _chars.fold(0, (n, c) => n + (widget.book.of(c)?.length ?? 0));
    _anim.duration = Duration(milliseconds: widget.order ? 480 * strokes : 420);
    animate(context) ? _anim.forward(from: 0) : _anim.value = 1;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.word,
    child: CustomPaint(
      size: Size.infinite,
      painter: _StampPainter(
        chars: _chars,
        book: widget.book,
        order: widget.order,
        time: _anim,
        ink: Cartoon.of(context).ink,
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
    ),
  );
}

class _StampPainter extends CustomPainter {
  _StampPainter({
    required this.chars,
    required this.book,
    required this.order,
    required this.time,
    required this.ink,
    required this.dark,
  }) : super(repaint: time);

  final List<String> chars;
  final StrokeBook book;
  final bool order, dark;
  final Animation<double> time;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Le nombre de colonnes qui donne les plus grands caractères.
    var cols = 1, side = 0.0;
    for (var n = 1; n <= chars.length; n++) {
      final s = math.min(size.width / n, size.height / (chars.length / n).ceil());
      if (s > side) (cols, side) = (n, s);
    }
    final rows = (chars.length / cols).ceil();
    final total = chars.fold(0, (n, c) => n + (book.of(c)?.length ?? 0));
    var before = 0; // traits des caractères précédents
    for (final (i, char) in chars.indexed) {
      final row = i ~/ cols;
      final inRow = row == rows - 1 ? chars.length - row * cols : cols;
      canvas.save();
      canvas.translate(
        (size.width - inRow * side) / 2 + (i % cols) * side,
        (size.height - rows * side) / 2 + row * side,
      );
      canvas.scale(side / strokeBox);
      final strokes = book.of(char);
      _char(canvas, char, strokes, time.value * total - before);
      before += strokes?.length ?? 0;
      canvas.restore();
    }
  }

  /// [drawn] : combien de traits sont déjà écrits (avec [order] seulement).
  void _char(Canvas canvas, String char, List<Stroke>? strokes, double drawn) {
    final (paper, print) = KanjiStamp.colorsOf(char);
    const middle = Offset(strokeBox / 2, strokeBox / 2);
    // Le tampon se pose : la tache grandit, puis la couleur se décale.
    final pop = order ? 1.0 : 0.4 + 0.6 * Curves.easeOutBack.transform(time.value);
    canvas.drawPath(blobPath(middle, 50 * pop), Paint()..color = dark ? paper.withValues(alpha: 0.3) : paper);
    if (strokes == null) {
      final text = TextPainter(
        text: TextSpan(
          text: char,
          style: TextStyle(fontFamily: japaneseFont, fontSize: 84, fontWeight: FontWeight.w800, height: 1, color: ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, middle - Offset(text.width / 2, text.height / 2));
      text.dispose();
      return;
    }
    final paths = strokes.map(_path).toList();
    if (!order) {
      canvas.save();
      canvas.translate(2.6 * time.value, 2.2 * time.value);
      for (final p in paths) {
        canvas.drawPath(p, _pen(print));
      }
      canvas.restore();
    }
    for (final (i, p) in paths.indexed) {
      final part = order ? (drawn - i).clamp(0.0, 1.0) : 1.0;
      if (part == 1) {
        canvas.drawPath(p, _pen(ink));
      } else if (part > 0) {
        final metric = p.computeMetrics().first;
        canvas.drawPath(metric.extractPath(0, metric.length * part), _pen(ink));
      }
    }
    if (!order) return;
    for (final (i, s) in strokes.indexed) {
      if (drawn <= i) break;
      final at = Offset(s.start.$1, s.start.$2);
      canvas.drawCircle(at, 4.6, Paint()..color = Pastel.yellow);
      canvas.drawCircle(at, 4.6, _pen(Pastel.ink, 0.7));
      final number = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(fontFamily: titleFont, fontSize: 6.4, fontWeight: FontWeight.w800, height: 1, color: Pastel.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(canvas, at - Offset(number.width / 2, number.height / 2));
      number.dispose();
    }
  }

  @override
  bool shouldRepaint(_StampPainter old) =>
      old.order != order || old.ink != ink || old.dark != dark || old.chars.join() != chars.join() || old.book != book;
}

// ---------------------------------------------------------- carré d'écriture

/// Le carré où l'on trace. Les traits réussis restent, au propre ; [onStroke]
/// reçoit chaque nouveau tracé, dans les coordonnées de KanjiVG.
class WritingPad extends StatefulWidget {
  const WritingPad({
    super.key,
    required this.strokes,
    required this.done,
    required this.model,
    required this.hint,
    required this.onStroke,
  });

  final List<Stroke> strokes;
  final int done; // traits déjà réussis
  final bool model; // tout le caractère en gris, à suivre
  final bool hint; // montrer le trait attendu, son départ et son sens
  final ValueChanged<List<Pt>> onStroke;

  @override
  State<WritingPad> createState() => _WritingPadState();
}

class _WritingPadState extends State<WritingPad> {
  final _line = ValueNotifier<List<Offset>>(const []);
  int? _finger; // un seul doigt à la fois

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        Offset at(PointerEvent e) => e.localPosition * (strokeBox / side);
        return Semantics(
          label: 'Carré d’écriture, trait ${math.min(widget.done + 1, widget.strokes.length)} sur ${widget.strokes.length}',
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              if (_finger != null) return;
              _finger = e.pointer;
              _line.value = [at(e)];
            },
            onPointerMove: (e) {
              if (e.pointer == _finger) _line.value = [..._line.value, at(e)];
            },
            onPointerCancel: (e) {
              if (e.pointer != _finger) return;
              _finger = null;
              _line.value = const [];
            },
            onPointerUp: (e) {
              if (e.pointer != _finger) return;
              _finger = null;
              final drawn = [for (final p in _line.value) (p.dx, p.dy)];
              _line.value = const [];
              widget.onStroke(drawn);
            },
            child: CustomPaint(
              size: Size.square(side),
              painter: SketchPainter(line: c.line, fill: c.card, width: 1.4, seed: 5),
              foregroundPainter: _PadPainter(
                strokes: widget.strokes,
                done: widget.done,
                model: widget.model,
                hint: widget.hint,
                line: _line,
                ink: c.ink,
                faint: Color.lerp(c.card, c.mute, 0.25)!,
                guide: guideColor(context),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter({
    required this.strokes,
    required this.done,
    required this.model,
    required this.hint,
    required this.line,
    required this.ink,
    required this.faint,
    required this.guide,
  }) : super(repaint: line);

  final List<Stroke> strokes;
  final int done;
  final bool model, hint;
  final ValueNotifier<List<Offset>> line;
  final Color ink, faint, guide;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / strokeBox);
    // La croix des cahiers d'écriture japonais, en pointillés.
    final dash = _pen(faint, 0.8);
    for (var d = 4.0; d < 104; d += 4.8) {
      canvas.drawLine(Offset(strokeBox / 2, d), Offset(strokeBox / 2, d + 2.4), dash);
      canvas.drawLine(Offset(d, strokeBox / 2), Offset(d + 2.4, strokeBox / 2), dash);
    }
    if (model) {
      for (final s in strokes.skip(done)) {
        canvas.drawPath(_path(s), _pen(faint));
      }
    }
    for (final s in strokes.take(done)) {
      canvas.drawPath(_path(s), _pen(ink));
    }
    if ((model || hint) && done < strokes.length) _pointer(canvas, strokes[done]);
    final drawn = line.value;
    if (drawn.length > 1) {
      canvas.drawPath(Path()..addPolygon(drawn, false), _pen(ink.withValues(alpha: 0.75), 6));
    }
  }

  /// Le trait attendu : en couleur, avec un point au départ et une flèche.
  void _pointer(Canvas canvas, Stroke s) {
    canvas.drawPath(_path(s), _pen(guide.withValues(alpha: 0.3)));
    canvas.drawCircle(Offset(s.start.$1, s.start.$2), 4.6, Paint()..color = guide);
    final a = Offset(s.points[11].$1, s.points[11].$2), b = Offset(s.points[12].$1, s.points[12].$2);
    final angle = (b - a).direction;
    canvas.drawPath(
      Path()..addPolygon([
        b - Offset.fromDirection(angle + 0.6, 6),
        b,
        b - Offset.fromDirection(angle - 0.6, 6),
      ], false),
      _pen(guide, 2.2),
    );
  }

  @override
  bool shouldRepaint(_PadPainter old) =>
      old.strokes != strokes ||
      old.done != done ||
      old.model != model ||
      old.hint != hint ||
      old.ink != ink ||
      old.guide != guide;
}
