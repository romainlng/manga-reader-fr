// Révision des mots : ceux ajoutés depuis les bulles, ou ceux des cours.
//
// Une carte à la fois (ui/question_cards.dart). La première fois, on trace le
// mot en suivant le modèle, puis aussitôt de tête ; ensuite la lecture (dessin
// → lecture et sens) et l'écriture de mémoire alternent (voir modeAfter).
// « Oublié » ou « Je savais » planifie la suite (FSRS). La liste des mots est dans
// screens/collection_screen.dart.

import 'package:material_ui/material_ui.dart';

import 'schedule.dart';
import 'sounds.dart';
import 'storage.dart';
import 'strokes.dart';
import 'ui/cartoon.dart';
import 'ui/question_cards.dart';
import 'ui/review_card.dart';
import 'ui/stroke_art.dart';
import 'vocab_deck.dart';

class VocabScreen extends StatefulWidget {
  const VocabScreen({super.key, required this.vocab, this.fromCourse, this.nextLabel, this.next});

  final VocabDeck vocab;

  /// Seulement les mots des cours (true), ou ceux de tes lectures (false).
  final bool? fromCourse;

  /// Bouton de fin, si une autre série suit (« Continuer avec les kana »).
  final String? nextLabel;

  /// La série suivante. Elle remplace cet écran, sans repasser par l'accueil :
  /// la fête (série de jours, badge) attend la vraie fin de la révision.
  final WidgetBuilder? next;

  @override
  State<VocabScreen> createState() => _VocabScreenState();
}

class _VocabScreenState extends State<VocabScreen> {
  List<VocabWord> _queue = [];
  int _done = 0;
  StrokeBook? _book; // null : en cours de lecture

  DateTime _now() => DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _queue = _due();
    loadStrokes().then((b) {
      if (mounted) setState(() => _book = b);
    });
  }

  List<VocabWord> _due() => widget.vocab.series(_now(), fromCourse: widget.fromCourse);

  void _answer(bool remembered) {
    final isNew = widget.vocab.reviewsOf(_queue.first) == 0;
    widget.vocab.review(_queue.first, remembered, _now());
    saveVocab(widget.vocab);
    setState(() {
      _queue.removeAt(0);
      _done++;
      if (_queue.isEmpty) _queue = _due();
    });
    sounds.play(
      _queue.isEmpty
          ? Sfx.win
          : !remembered
          ? Sfx.wrong
          : isNew
          ? Sfx.learned
          : Sfx.good,
    );
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    final vocab = widget.vocab;
    if (_queue.isEmpty) {
      return ReviewEnd(
        done: _done,
        note: comingBack([
          for (final c in vocab.cards.values)
            if (widget.fromCourse == null || vocab.words[c.cardId]!.fromCourse == widget.fromCourse) c,
        ], _now()),
        label: widget.nextLabel ?? 'Terminer',
        onPressed: () {
          final next = widget.next;
          if (next == null) return Navigator.pop(context);
          Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: next));
        },
      );
    }
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    return WordQuestion(
      key: ValueKey(_done),
      word: _queue.first,
      mode: modeAfter(vocab.reviewsOf(_queue.first)),
      book: book,
      series: (done: _done, left: _queue.length, score: null),
      onAnswer: _answer,
    );
  }
}
