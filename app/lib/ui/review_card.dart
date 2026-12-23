// La carte de révision, au milieu de l'écran : son cadre entoure ce qu'on
// révise, les cartes suivantes dépassent derrière. Toujours le même ordre : la
// question en haut, le dessin au centre, la correction en bas.
//
// ReviewFrame dessine l'écran, WritingCard ajoute l'exercice d'écriture. Les
// questions sur un mot ou un kana (ui/question_cards.dart) s'en servent.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../confusions.dart';
import '../sounds.dart';
import '../strokes.dart';
import 'cartoon.dart';
import 'pressable.dart';
import 'stroke_art.dart';

/// Un bouton du bas de l'écran. [main] : le jaune, celui que l'appli conseille.
typedef CardAction = ({String label, VoidCallback onTap, bool main});

/// Où on en est : cartes déjà vues, cartes restantes (celle-ci comprise). Sans
/// fin (Randori), [left] est null et [score] remplace la barre d'avancée.
typedef Series = ({int done, int? left, String? score});

class ReviewFrame extends StatelessWidget {
  const ReviewFrame({
    super.key,
    required this.series,
    required this.tag,
    required this.color,
    required this.question,
    required this.drawing,
    required this.answer,
    required this.actions,
    this.onListen,
  });

  final Series series;
  final String tag;
  final Color color;
  final List<Widget> question, answer;
  final Widget drawing;
  final List<CardAction> actions;
  final VoidCallback? onListen; // null : pas de bouton (la réponse est cachée)

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final (:done, :left, :score) = series;
    final counter = TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c.ink);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    SquareIconButton(
                      icon: Icons.close,
                      tooltip: 'Arrêter',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 12),
                    if (left == null)
                      Expanded(child: Text(score ?? '', textAlign: TextAlign.end, style: counter))
                    else ...[
                      Expanded(child: CartoonProgress(value: done / (done + left), color: Pastel.pink)),
                      const SizedBox(width: 12),
                      Text('${done + 1}/${done + left}', style: counter),
                    ],
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360, maxHeight: 540),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (left == null || left > 2) const _Under(angle: -0.03, shift: Offset(-3, 7), seed: 2),
                          if (left == null || left > 1) const _Under(angle: 0.04, shift: Offset(4, 5), seed: 1),
                          _Dealt(id: done, child: _card(c)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (final (i, a) in actions.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: CartoonButton(
                          label: a.label,
                          round: true,
                          height: 52,
                          color: a.main ? Pastel.yellow : null,
                          onPressed: a.onTap,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(Cartoon c) => CartoonBox(
    seed: 3,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          SizedBox(
            height: 38,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Pastel.ink, width: 1.3),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Pastel.ink),
                      ),
                    ),
                  ),
                ),
                if (onListen != null)
                  SquareIconButton(
                    icon: Icons.volume_up_outlined,
                    tooltip: 'Écouter',
                    size: 38,
                    onPressed: onListen,
                  ),
              ],
            ),
          ),
          _texts(question, box.maxWidth, box.maxHeight * 0.26),
          const SizedBox(height: 10),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: drawing,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _texts(answer, box.maxWidth, box.maxHeight * 0.3),
        ],
      ),
    ),
  );

  /// Un bloc de texte centré, qui rapetisse s'il est trop haut (texte agrandi
  /// du téléphone, clavier ouvert) : le dessin garde toujours sa place.
  Widget _texts(List<Widget> children, double width, double maxHeight) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: width,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    ),
  );
}

/// Une carte suivante, qui dépasse derrière.
class _Under extends StatelessWidget {
  const _Under({required this.angle, required this.shift, required this.seed});

  final double angle;
  final Offset shift;
  final int seed;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: shift,
    child: Transform.rotate(
      angle: angle,
      child: CartoonBox(seed: seed, child: const SizedBox.expand()),
    ),
  );
}

/// La nouvelle carte se redresse, comme tirée du paquet.
class _Dealt extends StatelessWidget {
  const _Dealt({required this.id, required this.child});

  final int id; // change à chaque carte : relance l'animation
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(id),
    tween: Tween(begin: animate(context) ? 0 : 1, end: 1),
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
    builder: (_, v, child) => Transform.rotate(
      angle: 0.04 * (1 - v),
      child: Transform.scale(scale: 0.96 + 0.04 * v, child: child),
    ),
    child: child,
  );
}

/// Les textes de la carte.
class CardText extends StatelessWidget {
  const CardText(this.text, {super.key, this.size = 16, this.bold = false, this.mute = false, this.color, this.lines = 2});

  final String text;
  final double size;
  final bool bold, mute;
  final Color? color;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Text(
      text,
      textAlign: TextAlign.center,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        height: 1.25,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
        color: color ?? (mute ? c.mute : c.ink),
      ),
    );
  }
}

/// Vert et rouge des corrections, lisibles sur la carte claire ou sombre.
Color verdictColor(BuildContext context, bool good) => Theme.of(context).brightness == Brightness.dark
    ? (good ? const Color(0xFF8BE3B0) : const Color(0xFFFF9C9C))
    : (good ? Pastel.knownText : Pastel.newText);

class _Link extends StatelessWidget {
  const _Link(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    child: Text(label, style: const TextStyle(decoration: TextDecoration.underline)),
  );
}

/// Le dessin d'une carte dont la réponse est connue, et son lien « ordre des
/// traits ». À mettre dans l'état de l'écran : [order] et [replay] y vivent.
mixin StrokeOrder<T extends StatefulWidget> on State<T> {
  bool order = false;
  int replay = 0;

  void resetOrder() => order = false;

  Widget stamp(String word, StrokeBook book) => StrokeStamp(word, book: book, order: order, replay: replay);

  Widget orderLink() => _Link(
    order ? 'Rejouer le tracé' : 'Voir l’ordre des traits',
    () => setState(() {
      order = true;
      replay++;
    }),
  );
}

// ----------------------------------------------------------------- écriture

/// L'exercice d'écriture : on trace [chars] trait par trait, puis on dit si on
/// savait. La première fois ([guided]), on suit le modèle, puis on réécrit
/// aussitôt de tête. À recréer (nouvelle clé) pour chaque carte.
class WritingCard extends StatefulWidget {
  const WritingCard({
    super.key,
    required this.word,
    required this.chars,
    required this.book,
    required this.guided,
    required this.series,
    required this.tag,
    required this.color,
    required this.question,
    required this.answer,
    required this.onAnswer,
    this.onListen,
    this.onMixedUp,
  });

  final String word; // montré en entier à la fin
  final List<String> chars; // ceux à tracer (voir charsToWrite)
  final StrokeBook book;
  final bool guided; // première fois : le modèle, puis aussitôt de mémoire
  final Series series;
  final String tag;
  final Color color;
  final List<Widget> question, answer;
  final ValueChanged<bool> onAnswer;
  final VoidCallback? onListen;
  final ValueChanged<String>? onMixedUp; // un sosie écrit de tête à la place

  @override
  State<WritingCard> createState() => _WritingCardState();
}

class _WritingCardState extends State<WritingCard> with SingleTickerProviderStateMixin, StrokeOrder {
  late bool _guided = widget.guided;
  int _char = 0, _stroke = 0;
  int _mistakes = 0, _hints = 0;
  int _missed = 0; // essais ratés sur le trait en cours
  bool _hint = false, _finished = false, _gaveUp = false;
  StrokeVerdict? _last; // le dernier essai, s'il est raté
  String? _instead; // le sosie que ce dernier essai commençait à écrire
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));

  List<Stroke> get _strokes => widget.book.of(widget.chars[_char])!;

  /// Plus d'un trait sur trois repris ou soufflé : l'appli conseille « Oublié ».
  bool get _knew {
    final total = widget.chars.fold(0, (n, c) => n + widget.book.of(c)!.length);
    return !_gaveUp && (_mistakes + _hints) * 3 <= total;
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _onStroke(List<Pt> drawn) {
    final verdict = judgeStroke(drawn, _strokes, _stroke);
    final instead = writtenInstead(drawn, _strokes, _stroke, {
      for (final char in rivalsOf(widget.chars[_char])) char: ?widget.book.of(char),
    });
    _instead = instead;
    if (verdict != StrokeVerdict.good || instead != null) {
      if (instead != null && !_guided) widget.onMixedUp?.call(instead);
      setState(() {
        _mistakes++;
        _missed++;
        _last = instead == null ? verdict : StrokeVerdict.wrong;
        if (verdict == StrokeVerdict.reversed || _missed > 1) _hint = true;
      });
      sounds.play(Sfx.wrong);
      if (animate(context)) _shake.forward(from: 0);
      return;
    }
    setState(() {
      _missed = 0;
      _hint = false;
      _last = null;
      _stroke++;
      if (_stroke < _strokes.length) return;
      if (_char + 1 < widget.chars.length) {
        _char++;
        _stroke = 0;
      } else {
        _finished = true;
      }
    });
    sounds.play(!_finished ? Sfx.stroke : (widget.chars.any(isKanji) ? Sfx.kanji : Sfx.good));
  }

  /// Reprend au début. Les erreurs restent comptées, sauf en quittant le
  /// modèle, qui n'était qu'un entraînement.
  void _restart({bool guided = false}) => setState(() {
    if (_guided && !guided) _mistakes = _hints = 0;
    _guided = guided;
    _char = _stroke = _missed = 0;
    _hint = _finished = _gaveUp = false;
    _last = null;
    resetOrder();
  });

  @override
  Widget build(BuildContext context) {
    // Première rencontre, modèle déjà suivi : on réécrit de tête.
    final recall = widget.guided && !_guided;
    return ReviewFrame(
      series: widget.series,
      tag: recall ? 'À toi, de tête' : widget.tag,
      color: recall ? Pastel.pink : widget.color,
      onListen: _finished ? widget.onListen : null,
      question: [
        ...widget.question,
        if (!_finished && widget.word.runes.length > 1) ...[const SizedBox(height: 6), _slots()],
      ],
      drawing: _finished
          ? stamp(widget.word, widget.book)
          : AnimatedBuilder(
              animation: _shake,
              builder: (_, child) => Transform.translate(
                offset: Offset(7 * math.sin(_shake.value * 2 * math.pi), 0),
                child: child,
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: WritingPad(
                  strokes: _strokes,
                  done: _stroke,
                  model: _guided,
                  hint: _hint,
                  onStroke: _onStroke,
                ),
              ),
            ),
      answer: _finished ? [_result(), ...widget.answer, orderLink()] : _progress(),
      actions: _finished
          ? (_guided
                ? [
                    if (_gaveUp) (label: 'Suivant', onTap: () => widget.onAnswer(true), main: false),
                    (label: 'Maintenant, de tête', onTap: _restart, main: true),
                  ]
                : recall
                ? [
                    (label: 'Revoir le modèle', onTap: () => _restart(guided: true), main: !_knew),
                    (label: 'Suivant', onTap: () => widget.onAnswer(_knew), main: _knew),
                  ]
                : [
                    (label: 'Oublié', onTap: () => widget.onAnswer(false), main: !_knew),
                    (label: 'Je savais', onTap: () => widget.onAnswer(true), main: _knew),
                  ])
          : [
              (label: 'Recommencer', onTap: () => _restart(guided: _guided), main: false),
              if (!_guided)
                (
                  label: 'Indice',
                  onTap: () => setState(() {
                    if (!_hint) _hints++;
                    _hint = true;
                    _last = null;
                  }),
                  main: false,
                ),
            ],
    );
  }

  /// Le mot, avec une case par caractère à tracer.
  Widget _slots() {
    final c = Cartoon.of(context);
    var n = 0;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        for (final r in widget.word.runes)
          () {
            final char = String.fromCharCode(r);
            final slot = widget.chars.length > n && widget.chars[n] == char ? n++ : null;
            return Container(
              width: slot == null ? null : 32,
              height: 32,
              alignment: slot == null ? null : Alignment.center,
              decoration: slot == null
                  ? null
                  : BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: slot == _char ? guideColor(context) : c.mute.withValues(alpha: 0.5),
                        width: slot == _char ? 2 : 1.3,
                      ),
                    ),
              child: Text(
                slot != null && slot >= _char ? '' : char,
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontFamily: japaneseFont, fontSize: 22, height: 1.2, fontWeight: FontWeight.w700, color: c.ink),
              ),
            );
          }(),
      ],
    );
  }

  List<Widget> _progress() {
    final instead = _last == null ? null : _instead;
    final (String title, String help) = switch (_last) {
      _ when instead != null => ('Là, tu écris $instead', cueFor(widget.chars[_char], instead) ?? ''),
      StrokeVerdict.reversed => ('Bon trait, mais à l’envers', ''),
      StrokeVerdict.tooEarly => ('Ce trait vient plus tard', 'Un autre trait passe avant.'),
      StrokeVerdict.tooShort => ('Presque : plus long', 'Il dépasse le trait parallèle.'),
      StrokeVerdict.tooLong => ('Presque : plus court', 'Il ne dépasse pas le trait parallèle.'),
      StrokeVerdict.wrong => ('Pas tout à fait', 'Reprends ce trait.'),
      _ => ('Trait ${_stroke + 1} sur ${_strokes.length}', 'Trace-le de mémoire.'),
    };
    return [
      CardText(title, bold: true, color: _last == null ? null : verdictColor(context, false)),
      CardText(instead == null && (_guided || _hint) ? 'Pars du point rose et suis la flèche.' : help, size: 14, mute: true),
      _Link(
        _guided ? 'Passer le tracé' : 'Je ne sais plus',
        () => setState(() {
          _finished = _gaveUp = true;
        }),
      ),
    ];
  }

  Widget _result() {
    String count(int n, String one, String many) => n == 0 ? '' : '$n ${n > 1 ? many : one}';
    final details = [
      count(_mistakes, 'trait repris', 'traits repris'),
      count(_hints, 'indice', 'indices'),
    ].where((s) => s.isNotEmpty).join(', ');
    final (String text, bool good) = _gaveUp
        ? (_guided ? 'À retenir' : 'Voilà la réponse', _guided)
        : _guided
        ? ('Voilà, tu l’as tracé !', true)
        : details.isEmpty
        ? ('Tous les traits dans le bon sens', true)
        : (details, _knew);
    return CardText(text, bold: true, color: verdictColor(context, good));
  }
}

/// La fin d'une série.
class ReviewEnd extends StatelessWidget {
  const ReviewEnd({super.key, required this.done, required this.label, required this.onPressed, this.note});

  final int done;
  final String label;
  final VoidCallback onPressed;
  final String? note; // ce qui revient bientôt (voir comingBack)

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Text(
                    done == 0 ? 'Rien à réviser pour l’instant' : 'Tout est revu !',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 28, color: c.ink),
                  ),
                  if (done > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      '$done carte${done > 1 ? 's' : ''} dans cette série.${note == null ? '' : '\n$note'}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: c.mute),
                    ),
                  ],
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: CartoonButton(label: label, round: true, height: 52, onPressed: onPressed),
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
