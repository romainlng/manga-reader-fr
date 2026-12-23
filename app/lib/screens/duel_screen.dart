// Le face-à-face entre kana qui se ressemblent (voir confusions.dart) : on les
// montre côte à côte avec ce qui les distingue, puis on les demande dans le
// désordre, en lecture et en écriture. Le calendrier FSRS n'y est pas touché.

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../confusions.dart';
import '../kana_data.dart';
import '../sounds.dart';
import '../storage.dart';
import '../strokes.dart';
import '../ui/cartoon.dart';
import '../ui/question_cards.dart';
import '../ui/stroke_art.dart';

/// Retient la réponse à une carte [asked] et, si la même confusion revient,
/// ouvre le face-à-face. [mixed] : le kana répondu à la place, s'il y en a un.
/// Rend null s'il n'y a rien à attendre.
Future<void>? noteAnswer(BuildContext context, Confusions confusions, Kana asked, {required bool right, Kana? mixed}) {
  var duel = false;
  if (mixed != null) {
    duel = confusions.mixedUp(asked.char, mixed.char);
    if (duel) confusions.shown(asked.char, mixed.char);
  } else if (right) {
    confusions.right(asked.char);
  }
  unawaited(saveConfusions(confusions));
  if (!duel) return null;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => DuelScreen(kana: [asked, mixed!], confusions: confusions, caught: true)),
  );
}

class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key, required this.kana, required this.confusions, this.caught = false, this.random});

  final List<Kana> kana; // deux ou trois
  final Confusions confusions;
  final bool caught; // proposé par l'appli, après une confusion
  final math.Random? random; // pour des tests reproductibles

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

enum _Step { compare, train, end }

class _DuelScreenState extends State<DuelScreen> {
  late final _duel = Duel(widget.kana, widget.random);
  _Step _step = _Step.compare;
  int _done = 0, _right = 0;
  bool _ok = false; // réponse à la carte affichée
  StrokeBook? _book; // null : en cours de lecture

  @override
  void initState() {
    super.initState();
    loadStrokes().then((b) {
      if (mounted) setState(() => _book = b);
    });
  }

  void _start() {
    sounds.play(Sfx.start);
    setState(() {
      _duel.next();
      _step = _Step.train;
    });
  }

  void _next(Kana? mixed) {
    final right = _ok && mixed == null;
    _duel.answered(right);
    setState(() {
      _done++;
      if (right) _right++;
      if (!_duel.next()) _step = _Step.end;
    });
    if (_step != _Step.end) return;
    if (_duel.won) {
      widget.confusions.settled([for (final k in widget.kana) k.char]);
      unawaited(saveConfusions(widget.confusions));
    }
    sounds.play(_duel.won ? Sfx.win : Sfx.flip);
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    if (_step == _Step.train) {
      return KanaQuestion(
        key: ValueKey(_done),
        kana: _duel.current,
        mode: _duel.writing ? CardMode.write : CardMode.read,
        book: book,
        series: (done: _done, left: null, score: _done == 0 ? 'Face-à-face' : '$_right / $_done'),
        onResult: (ok) => _ok = ok,
        onTypo: () => _ok = true,
        onNext: _next,
      );
    }
    final end = _step == _Step.end;
    return _Compare(
      kana: widget.kana,
      book: book,
      title: end
          ? (_duel.won ? 'Tu les distingues !' : 'Encore un peu flou')
          : 'Ne les confonds plus',
      text: end
          ? '$_right bonne${_right > 1 ? 's' : ''} réponse${_right > 1 ? 's' : ''} sur $_done.'
              '${_duel.won ? '' : ' Regarde encore ce qui change, et reviens-y demain.'}'
          : widget.caught
          ? 'Tu viens de prendre l’un pour l’autre, et ce n’est pas la première fois. Regarde ce qui change.'
          : 'Regarde ce qui change, puis retrouve-les dans le désordre.',
      actions: end
          ? [CartoonButton(label: 'Continuer', round: true, height: 52, onPressed: () => Navigator.pop(context))]
          : [
              CartoonButton(label: 'Plus tard', round: true, height: 52, color: null, onPressed: () => Navigator.pop(context)),
              CartoonButton(label: 'M’entraîner', round: true, height: 52, onPressed: _start),
            ],
    );
  }
}

/// Les kana côte à côte, chacun avec sa lecture et son détail.
class _Compare extends StatelessWidget {
  const _Compare({required this.kana, required this.book, required this.title, required this.text, required this.actions});

  final List<Kana> kana;
  final StrokeBook book;
  final String title, text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 12),
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 28, color: c.ink),
                        ),
                        const SizedBox(height: 10),
                        Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.35, color: c.mute)),
                        const SizedBox(height: 22),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (i, k) in kana.indexed) ...[
                                if (i > 0) const SizedBox(width: 10),
                                Expanded(child: _side(c, k, i)),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Row(
                  children: [
                    for (final (i, a) in actions.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: a),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _side(Cartoon c, Kana k, int seed) {
    final other = kana.firstWhere((o) => o != k);
    return CartoonBox(
      seed: seed,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          SizedBox(
            height: kana.length > 2 ? 84 : 118,
            child: ExcludeSemantics(
              child: FittedBox(
                child: SizedBox.square(dimension: 118, child: StrokeStamp(k.char, book: book)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: Pastel.yellow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Pastel.ink, width: 1.3),
            ),
            child: Text(
              k.romaji.first,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Pastel.ink),
            ),
          ),
          if (cueFor(k.char, other.char) case final cue?) ...[
            const SizedBox(height: 10),
            Text(
              cue,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: kana.length > 2 ? 14 : 15, height: 1.3, fontWeight: FontWeight.w600, color: c.ink),
            ),
          ],
        ],
      ),
    );
  }
}
