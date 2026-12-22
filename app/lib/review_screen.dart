// Révision des kana, avec la même carte que les mots (ui/review_card.dart).
//
// La première fois, on trace le kana en suivant le modèle ; ensuite alternent
// la lecture (le kana est montré, on tape son romaji, l'appli corrige) et
// l'écriture de mémoire (le romaji est donné).

import 'package:material_ui/material_ui.dart';

import 'answer_check.dart';
import 'course/kana_examples.dart';
import 'deck.dart';
import 'kana_data.dart';
import 'sounds.dart';
import 'speech.dart';
import 'storage.dart';
import 'strokes.dart';
import 'ui/cartoon.dart';
import 'ui/review_card.dart';
import 'ui/stroke_art.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.deck});

  final Deck deck;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> with StrokeOrder {
  final _controller = TextEditingController();

  /// Les kana qui restent à faire dans cette série. Le premier est affiché.
  List<Kana> _queue = [];
  int _done = 0;
  StrokeBook? _book; // null : en cours de lecture

  /// Carte de lecture. null : pas encore répondu ; true / false : résultat.
  bool? _correct;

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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Reprend les cartes dues si la file est vide, et choisit le mode de la
  /// première.
  void _refill() {
    if (_queue.isEmpty) _queue = widget.deck.dueNow(_now());
    if (_queue.isNotEmpty) _mode = modeAfter(widget.deck.reviewsOf(_queue.first));
  }

  void _record(bool correct) {
    widget.deck.review(_queue.first, correct, _now());
    saveDeck(widget.deck);
  }

  void _next() {
    setState(() {
      _queue.removeAt(0);
      _done++;
      _correct = null;
      _controller.clear();
      resetOrder();
      _refill();
    });
    if (_queue.isEmpty) sounds.play(Sfx.win); // série terminée
  }

  /// Le romaji tapé est validé (touche Entrée ou bouton).
  void _onSubmit() {
    if (_correct != null || _controller.text.trim().isEmpty) return;
    final correct = isCorrect(_queue.first, _controller.text);
    _record(correct);
    sounds.play(correct ? Sfx.good : Sfx.wrong);
    FocusScope.of(context).unfocus(); // la carte reprend toute sa place
    setState(() => _correct = correct);
  }

  void _onTypo() {
    if (!widget.deck.fixTypo(_now())) return;
    saveDeck(widget.deck);
    setState(() => _correct = true);
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    if (_queue.isEmpty) {
      return ReviewEnd(done: _done, label: 'Terminer', onPressed: () => Navigator.pop(context));
    }
    if (book == null) return const Scaffold(body: Halftone(child: SizedBox.expand()));
    final kana = _queue.first;
    if (_mode == CardMode.read || !book.has(kana.char)) return _buildReading(kana, book);
    return WritingCard(
      key: ValueKey(_done),
      word: kana.char,
      chars: [kana.char],
      book: book,
      guided: _mode == CardMode.guided,
      done: _done,
      left: _queue.length,
      tag: _mode == CardMode.guided ? 'Kana · nouveau' : 'Kana · écriture',
      color: _mode == CardMode.guided ? Pastel.mint : Pastel.pink,
      question: [
        CardText(kana.romaji.first, size: 27, bold: true),
        CardText('en ${kana.isKatakana ? 'katakana' : 'hiragana'}${_twin(kana)}', mute: true),
      ],
      answer: _example(kana),
      onListen: () => speech.say(kana.char),
      onAnswer: (remembered) {
        _record(remembered);
        _next();
      },
    );
  }

  Widget _buildReading(Kana kana, StrokeBook book) {
    final correct = _correct;
    return ReviewFrame(
      done: _done,
      left: _queue.length,
      tag: 'Kana · lecture',
      color: Pastel.sky,
      onListen: correct == null ? null : () => speech.say(kana.char),
      question: correct == null
          ? [
              TextField(
                controller: _controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(hintText: 'romaji'),
                onSubmitted: (_) => _onSubmit(),
              ),
            ]
          : [
              CardText(kana.romaji.first, size: 27, bold: true),
              CardText(correct ? 'Correct !' : 'Tu as écrit « ${_controller.text.trim()} »', color: verdictColor(context, correct)),
            ],
      drawing: stamp(kana.char, book),
      answer: correct == null ? const [] : [..._example(kana), orderLink()],
      actions: correct == null
          ? [(label: 'Valider', onTap: _onSubmit, main: true)]
          : [
              if (!correct) (label: 'Faute de frappe', onTap: _onTypo, main: false),
              (label: 'Suivant', onTap: _next, main: true),
            ],
    );
  }

  static List<Widget> _example(Kana kana) => [
    if (kanaExamples[kana.char] case (final word, final meaning)) CardText('$word · $meaning', size: 15, mute: true),
  ];

  /// Deux kana se lisent « ji » et deux « zu » : on précise les plus rares,
  /// dérivés de ち et de つ.
  static String _twin(Kana kana) => switch (kana.char) {
    'ぢ' => ', dérivé de ち',
    'づ' => ', dérivé de つ',
    'ヂ' => ', dérivé de チ',
    'ヅ' => ', dérivé de ツ',
    _ => '',
  };
}
