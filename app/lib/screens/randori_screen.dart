// L'écran du Randori (voir randori.dart) : des cartes au hasard, lecture ou
// écriture de mémoire, jusqu'à ce qu'on ferme. Rien n'est enregistré, sauf
// les kana confondus (voir confusions.dart).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../confusions.dart';
import '../kana_data.dart';
import '../randori.dart';
import '../sounds.dart';
import '../strokes.dart';
import '../ui/cartoon.dart';
import '../ui/question_cards.dart';
import '../ui/review_card.dart';
import '../ui/stroke_art.dart';
import 'duel_screen.dart';

/// Le bouton qui lance un Randori. Grisé tant qu'il n'y a rien à demander.
class RandoriButton extends StatelessWidget {
  const RandoriButton(this.drills, {super.key, this.confusions, this.label = 'Randori', this.color = Pastel.yellow});

  final List<Drill> drills;
  final Confusions? confusions; // pour des kana
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CartoonButton(
        label: label,
        icon: Icons.all_inclusive,
        color: color,
        onPressed: drills.isEmpty
            ? null
            : () {
                sounds.play(Sfx.start);
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RandoriScreen(drills: drills, confusions: confusions)));
              },
      ),
      const SizedBox(height: 6),
      Text(
        drills.isEmpty
            ? 'S’ouvre dès que tu as appris une première carte ici.'
            : 'Au hasard et sans fin sur ce que tu sais. Tes révisions ne bougent pas.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Cartoon.of(context).mute, fontSize: 13, height: 1.3, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class RandoriScreen extends StatefulWidget {
  const RandoriScreen({super.key, required this.drills, this.confusions, this.random});

  final List<Drill> drills;
  final Confusions? confusions;
  final math.Random? random; // pour des tests reproductibles

  @override
  State<RandoriScreen> createState() => _RandoriScreenState();
}

class _RandoriScreenState extends State<RandoriScreen> {
  late final math.Random _random = widget.random ?? math.Random();
  late final _randori = Randori(widget.drills, _random);
  late Drill _drill;
  late CardMode _mode;
  int _done = 0, _right = 0, _run = 0; // vues, justes, justes d'affilée
  bool _ok = false; // réponse à la carte affichée
  StrokeBook? _book; // null : en cours de lecture

  @override
  void initState() {
    super.initState();
    _draw();
    loadStrokes().then((b) {
      if (mounted) setState(() => _book = b);
    });
  }

  void _draw() {
    _drill = _randori.next();
    _mode = _random.nextBool() ? CardMode.read : CardMode.write;
  }

  Future<void> _nextKana(Kana asked, Kana? mixed) async {
    final confusions = widget.confusions;
    if (confusions != null) {
      if (noteAnswer(context, confusions, asked, right: _ok, mixed: mixed) case final duel?) {
        await duel;
        if (!mounted) return;
      }
    }
    _next();
  }

  void _next() => setState(() {
    _done++;
    if (_ok) {
      _right++;
      _run++;
    } else {
      _run = 0;
      _randori.missed();
    }
    _draw();
  });

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    final Series series = (
      done: _done,
      left: null,
      score: _done == 0 ? 'Randori' : '$_right / $_done${_run > 2 ? ' · $_run d’affilée' : ''}',
    );
    return switch (_drill) {
      KanaDrill(:final kana) => KanaQuestion(
        key: ValueKey(_done),
        kana: kana,
        mode: _mode,
        book: book,
        series: series,
        onResult: (ok) => _ok = ok,
        onTypo: () => _ok = true,
        onNext: (mixed) => _nextKana(kana, mixed),
      ),
      WordDrill(:final word, :final say, :final note) => WordQuestion(
        key: ValueKey(_done),
        word: word,
        mode: _mode,
        book: book,
        series: series,
        say: say,
        note: note,
        onAnswer: (ok) {
          _ok = ok;
          sounds.play(ok ? Sfx.good : Sfx.wrong);
          _next();
        },
      ),
    };
  }
}
