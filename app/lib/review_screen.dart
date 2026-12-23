// Révision des kana dus (les questions : ui/question_cards.dart).
//
// La première fois, on trace le kana en suivant le modèle, puis aussitôt de
// tête ; ensuite alternent la lecture et l'écriture de mémoire.

import 'package:material_ui/material_ui.dart';

import 'confusions.dart';
import 'deck.dart';
import 'kana_data.dart';
import 'schedule.dart';
import 'screens/duel_screen.dart';
import 'sounds.dart';
import 'storage.dart';
import 'strokes.dart';
import 'ui/cartoon.dart';
import 'ui/question_cards.dart';
import 'ui/review_card.dart';
import 'ui/stroke_art.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.deck, required this.confusions});

  final Deck deck;
  final Confusions confusions;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  /// Les kana qui restent à faire dans cette série. Le premier est affiché.
  List<Kana> _queue = [];
  int _done = 0;
  bool _ok = false; // réponse à la carte affichée
  StrokeBook? _book; // null : en cours de lecture

  /// Ce que demande la carte affichée. Fixé à son arrivée : une fois la
  /// réponse enregistrée, le nombre de révisions a déjà changé.
  CardMode _mode = CardMode.guided;

  DateTime _now() => DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _refill();
    loadStrokes().then((b) {
      if (mounted) setState(() => _book = b);
    });
  }

  /// Reprend les cartes dues si la file est vide, et choisit le mode de la
  /// première.
  void _refill() {
    if (_queue.isEmpty) _queue = widget.deck.series(_now());
    if (_queue.isNotEmpty) _mode = modeAfter(widget.deck.reviewsOf(_queue.first));
  }

  void _record(bool correct) {
    _ok = correct;
    widget.deck.review(_queue.first, correct, _now());
    saveDeck(widget.deck);
  }

  void _onTypo() {
    _ok = true;
    if (widget.deck.fixTypo(_now())) saveDeck(widget.deck);
  }

  Future<void> _next(Kana? mixed) async {
    if (noteAnswer(context, widget.confusions, _queue.first, right: _ok, mixed: mixed) case final duel?) {
      await duel;
      if (!mounted) return;
    }
    setState(() {
      _queue.removeAt(0);
      _done++;
      _refill();
    });
    if (_queue.isEmpty) sounds.play(Sfx.win); // série terminée
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (_queue.isEmpty) {
      return ReviewEnd(
        done: _done,
        note: comingBack(widget.deck.cards.values, _now()),
        label: 'Terminer',
        onPressed: () => Navigator.pop(context),
      );
    }
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    return KanaQuestion(
      key: ValueKey(_done),
      kana: _queue.first,
      mode: _mode,
      book: book,
      series: (done: _done, left: _queue.length, score: null),
      onResult: _record,
      onTypo: _onTypo,
      onNext: _next,
    );
  }
}
