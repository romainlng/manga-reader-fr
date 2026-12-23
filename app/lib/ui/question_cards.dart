// Une question sur un kana ou sur un mot, posée avec la carte de révision
// (review_card.dart). Les révisions du jour (review_screen.dart,
// vocab_screen.dart) et le Randori (screens/randori_screen.dart) s'en servent :
// ce fichier pose la question, l'écran décide quoi faire de la réponse.
//
// À recréer (nouvelle clé) pour chaque carte.

import 'package:material_ui/material_ui.dart';

import '../answer_check.dart';
import '../confusions.dart';
import '../course/kana_examples.dart';
import '../course/kanji_lessons.dart';
import '../kana_data.dart';
import '../sounds.dart';
import '../speech.dart';
import '../strokes.dart';
import '../vocab_deck.dart';
import 'cartoon.dart';
import 'review_card.dart';

/// Un kana. En lecture, on tape son romaji et l'appli corrige ; en écriture,
/// son romaji est donné.
class KanaQuestion extends StatefulWidget {
  const KanaQuestion({
    super.key,
    required this.kana,
    required this.mode,
    required this.book,
    required this.series,
    required this.onResult,
    required this.onTypo,
    required this.onNext,
  });

  final Kana kana;
  final CardMode mode;
  final StrokeBook book;
  final Series series;
  final ValueChanged<bool> onResult; // appelé une fois, dès la réponse
  final VoidCallback onTypo; // la réponse fausse devient juste

  /// Carte suivante. Reçoit le kana répondu à la place du bon, s'il y en a un.
  final ValueChanged<Kana?> onNext;

  @override
  State<KanaQuestion> createState() => _KanaQuestionState();
}

class _KanaQuestionState extends State<KanaQuestion> with StrokeOrder {
  final _controller = TextEditingController();
  bool? _correct; // null : pas encore répondu
  Kana? _mixed; // le kana répondu à la place

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Le romaji tapé est validé (touche Entrée ou bouton).
  void _onSubmit() {
    if (_correct != null || _controller.text.trim().isEmpty) return;
    final correct = isCorrect(widget.kana, _controller.text);
    widget.onResult(correct);
    sounds.play(correct ? Sfx.good : Sfx.wrong);
    FocusScope.of(context).unfocus(); // la carte reprend toute sa place
    setState(() {
      _correct = correct;
      _mixed = kanaTyped(_controller.text, widget.kana);
    });
  }

  void _onTypo() {
    widget.onTypo();
    setState(() {
      _correct = true;
      _mixed = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final kana = widget.kana;
    if (widget.mode == CardMode.read || !widget.book.has(kana.char)) return _buildReading();
    final guided = widget.mode == CardMode.guided;
    return WritingCard(
      word: kana.char,
      chars: [kana.char],
      book: widget.book,
      guided: guided,
      series: widget.series,
      tag: guided ? 'Kana · nouveau' : 'Kana · écriture',
      color: guided ? Pastel.mint : Pastel.pink,
      question: [
        CardText(kana.romaji.first, size: 27, bold: true),
        CardText('en ${kana.isKatakana ? 'katakana' : 'hiragana'}${_twin(kana)}', mute: true),
      ],
      answer: _example(kana),
      onListen: () => speech.say(kana.char),
      onMixedUp: (char) => _mixed = allKana.firstWhere((k) => k.char == char),
      onAnswer: (remembered) {
        // Dernière carte : l'écran joue la fin de série.
        if (guided && remembered && widget.series.left != 1) sounds.play(Sfx.learned);
        widget.onResult(remembered);
        widget.onNext(_mixed);
      },
    );
  }

  Widget _buildReading() {
    final kana = widget.kana;
    final correct = _correct;
    return ReviewFrame(
      series: widget.series,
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
              CardText(
                correct
                    ? 'Correct !'
                    : 'Tu as écrit « ${_controller.text.trim()} »${_mixed == null ? '' : ', c’est ${_mixed!.char}'}',
                color: verdictColor(context, correct),
              ),
            ],
      drawing: stamp(kana.char, widget.book),
      answer: correct == null ? const [] : [..._example(kana), orderLink()],
      actions: correct == null
          ? [(label: 'Valider', onTap: _onSubmit, main: true)]
          : [
              if (!correct) (label: 'Faute de frappe', onTap: _onTypo, main: false),
              (label: 'Suivant', onTap: () => widget.onNext(_mixed), main: true),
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

/// Un mot. En lecture, on cherche sa lecture et son sens ; en écriture, on
/// trace ses kanji. On dit soi-même si on savait.
class WordQuestion extends StatefulWidget {
  const WordQuestion({
    super.key,
    required this.word,
    required this.mode,
    required this.book,
    required this.series,
    required this.onAnswer,
    this.say,
    this.note,
  });

  final VocabWord word;
  final CardMode mode;
  final StrokeBook book;
  final Series series;
  final ValueChanged<bool> onAnswer;
  final String? say; // à prononcer, si ce n'est pas la lecture du mot
  final String? note; // sous la réponse, à la place de la bulle d'origine

  @override
  State<WordQuestion> createState() => _WordQuestionState();
}

class _WordQuestionState extends State<WordQuestion> with StrokeOrder {
  bool _revealed = false; // carte de lecture : réponse montrée

  void _listen() => speech.say(widget.say ?? widget.word.reading);

  @override
  Widget build(BuildContext context) {
    final w = widget.word;
    final chars = charsToWrite(w.word, widget.book);
    if (widget.mode == CardMode.read || chars.isEmpty) return _buildReading();
    final guided = widget.mode == CardMode.guided;
    return WritingCard(
      word: w.word,
      chars: chars,
      book: widget.book,
      guided: guided,
      series: widget.series,
      tag: guided ? 'Écriture · nouveau' : 'Écriture',
      color: guided ? Pastel.mint : Pastel.pink,
      question: [
        CardText(_meaning(w), size: 25, bold: true),
        if (w.reading != w.word) CardText(w.reading, mute: true),
      ],
      answer: _details(),
      onListen: _listen,
      onAnswer: widget.onAnswer,
    );
  }

  Widget _buildReading() {
    final w = widget.word;
    return ReviewFrame(
      series: widget.series,
      tag: 'Lecture',
      color: Pastel.sky,
      onListen: _revealed ? _listen : null,
      question: _revealed
          ? [CardText(w.reading, size: 22, bold: true), CardText(_meaning(w), size: 20, bold: true)]
          : [
              if (w.sentence.isNotEmpty) CardText('« ${w.sentence} »', size: 18),
              const CardText('Comment ça se lit ? Et le sens ?', mute: true),
            ],
      drawing: stamp(w.word, widget.book),
      answer: _revealed ? [..._details(), orderLink()] : const [],
      actions: _revealed
          ? [
              (label: 'Oublié', onTap: () => widget.onAnswer(false), main: false),
              (label: 'Je savais', onTap: () => widget.onAnswer(true), main: true),
            ]
          : [
              (
                label: 'Voir la réponse',
                onTap: () {
                  sounds.play(Sfx.flip);
                  setState(() => _revealed = true);
                },
                main: true,
              ),
            ],
    );
  }

  static String _meaning(VocabWord w) => '${w.meanings.take(3).join(', ')}${w.lang == 'en' ? ' (anglais)' : ''}';

  /// Sous la réponse : la bulle d'origine ou, pour un mot des cours, le sens
  /// de chacun de ses kanji (日 soleil ; jour).
  List<Widget> _details() {
    final w = widget.word;
    if (widget.note case final note?) return [CardText(note, size: 15, mute: true)];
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
