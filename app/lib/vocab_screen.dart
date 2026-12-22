// Révision des mots : ceux ajoutés depuis les bulles, ou ceux des cours.
//
// Une carte à la fois (ui/review_card.dart). La première fois, on trace le mot
// en suivant le modèle ; ensuite la lecture (dessin → lecture et sens) et
// l'écriture de mémoire alternent (voir modeAfter). « Oublié » ou « Je savais »
// planifie la suite (FSRS). La liste des mots est dans
// screens/collection_screen.dart.

import 'package:material_ui/material_ui.dart';

import 'course/kanji_lessons.dart';
import 'sounds.dart';
import 'speech.dart';
import 'storage.dart';
import 'strokes.dart';
import 'ui/cartoon.dart';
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

class _VocabScreenState extends State<VocabScreen> with StrokeOrder {
  List<VocabWord> _queue = [];
  bool _revealed = false; // carte de lecture : réponse montrée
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

  List<VocabWord> _due() => widget.vocab.dueNow(_now(), fromCourse: widget.fromCourse);

  void _answer(bool remembered) {
    widget.vocab.review(_queue.first, remembered, _now());
    saveVocab(widget.vocab);
    setState(() {
      _queue.removeAt(0);
      _done++;
      if (_queue.isEmpty) _queue = _due();
      _revealed = false;
      resetOrder();
    });
    sounds.play(_queue.isEmpty ? Sfx.win : (remembered ? Sfx.good : Sfx.wrong));
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (_queue.isEmpty) {
      return ReviewEnd(
        done: _done,
        label: widget.nextLabel ?? 'Terminer',
        onPressed: () {
          final next = widget.next;
          if (next == null) return Navigator.pop(context);
          Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: next));
        },
      );
    }
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    final w = _queue.first;
    final mode = modeAfter(widget.vocab.reviewsOf(w));
    final chars = charsToWrite(w.word, book);
    if (mode == CardMode.read || chars.isEmpty) return _buildReading(w, book);
    return WritingCard(
      key: ValueKey(_done),
      word: w.word,
      chars: chars,
      book: book,
      guided: mode == CardMode.guided,
      done: _done,
      left: _queue.length,
      tag: mode == CardMode.guided ? 'Écriture · nouveau' : 'Écriture',
      color: mode == CardMode.guided ? Pastel.mint : Pastel.pink,
      question: [
        CardText(_meaning(w), size: 25, bold: true),
        if (w.reading != w.word) CardText(w.reading, mute: true),
      ],
      answer: _details(w),
      onListen: () => speech.say(w.reading),
      onAnswer: _answer,
    );
  }

  Widget _buildReading(VocabWord w, StrokeBook book) => ReviewFrame(
    done: _done,
    left: _queue.length,
    tag: 'Lecture',
    color: Pastel.sky,
    onListen: _revealed ? () => speech.say(w.reading) : null,
    question: _revealed
        ? [CardText(w.reading, size: 22, bold: true), CardText(_meaning(w), size: 20, bold: true)]
        : [
            if (w.sentence.isNotEmpty) CardText('« ${w.sentence} »', size: 18),
            const CardText('Comment ça se lit ? Et le sens ?', mute: true),
          ],
    drawing: stamp(w.word, book),
    answer: _revealed ? [..._details(w), orderLink()] : const [],
    actions: _revealed
        ? [
            (label: 'Oublié', onTap: () => _answer(false), main: false),
            (label: 'Je savais', onTap: () => _answer(true), main: true),
          ]
        : [(label: 'Voir la réponse', onTap: () => setState(() => _revealed = true), main: true)],
  );

  static String _meaning(VocabWord w) => '${w.meanings.take(3).join(', ')}${w.lang == 'en' ? ' (anglais)' : ''}';

  /// Sous la réponse : la bulle d'origine ou, pour un mot des cours, le sens
  /// de chacun de ses kanji (日 soleil ; jour).
  static List<Widget> _details(VocabWord w) {
    if (w.sentence.isNotEmpty) return [CardText('« ${w.sentence} »', size: 14, mute: true)];
    final kanji = [
      for (final r in w.word.runes)
        if (_courseKanji[String.fromCharCode(r)] case final k?) '${k.kanji} ${k.meaning}',
    ];
    return [if (kanji.isNotEmpty) CardText(kanji.join(' · '), size: 14, mute: true)];
  }

  static final _courseKanji = {
    for (final l in kanjiLessons)
      for (final k in l.kanji) k.kanji: k,
  };
}
