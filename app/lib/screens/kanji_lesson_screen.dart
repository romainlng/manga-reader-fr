// Une leçon de kanji : 8 fiches (le kanji, son sens, ses lectures, un mot
// d'exemple), puis un petit quiz (sens du kanji, lecture du mot). Une
// réponse fausse revient à la fin du quiz.
//
// Une leçon déjà terminée se rouvre quand on veut : deux boutons en haut
// mènent directement aux fiches ou au quiz.
//
// À la fin : la leçon est notée terminée (les 8 kanji passent au vert dans
// les bulles et les histoires) et les 8 mots d'exemple rejoignent la
// collection, pour être révisés avec les autres mots (FSRS).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/kanji_lessons.dart';
import '../sounds.dart';
import '../storage.dart';
import '../ui/cartoon.dart';

class KanjiLessonScreen extends StatefulWidget {
  const KanjiLessonScreen({super.key, required this.data, required this.lesson, this.random});

  final AppData data;
  final int lesson; // numéro de la leçon (0 à 9)
  final math.Random? random; // pour des tests reproductibles

  @override
  State<KanjiLessonScreen> createState() => _KanjiLessonScreenState();
}

class _KanjiLessonScreenState extends State<KanjiLessonScreen> {
  late final KanjiLesson _lesson = kanjiLessons[widget.lesson];
  int _card = 0; // fiche affichée
  List<QuizQuestion>? _quiz; // null = on lit encore les fiches
  int _q = 0; // question en cours
  String? _picked; // réponse touchée (null = pas encore répondu)
  int _firstTry = 0; // bonnes réponses du premier coup
  final Set<QuizQuestion> _missed = {};
  int _questionCount = 0;
  bool _finished = false;
  int _wordsAdded = 0;

  /// Déjà terminée une fois : on circule librement.
  late final bool _again = widget.data.course.done.contains(widget.lesson);

  void _startQuiz() {
    final quiz = buildQuiz(widget.lesson, widget.random ?? math.Random());
    setState(() {
      _quiz = quiz;
      _questionCount = quiz.length;
      _q = 0;
      _picked = null;
      _firstTry = 0;
      _missed.clear();
    });
  }

  void _answer(String choice) {
    if (_picked != null) return;
    final q = _quiz![_q];
    sounds.play(choice == q.answer ? Sfx.good : Sfx.wrong);
    setState(() {
      _picked = choice;
      if (choice == q.answer) {
        if (!_missed.contains(q)) _firstTry++;
      } else {
        _missed.add(q);
        _quiz!.add(q); // on la repose à la fin
      }
    });
  }

  Future<void> _continue() async {
    if (_q + 1 < _quiz!.length) {
      setState(() {
        _q++;
        _picked = null;
      });
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    final data = widget.data;
    data.course.done.add(widget.lesson);
    await saveCourse(data.course);
    final now = DateTime.now().toUtc();
    var added = 0;
    for (final k in _lesson.kanji) {
      final w = data.vocab.add(
        word: k.example,
        reading: k.exampleReading,
        meanings: [k.exampleMeaning],
        lang: 'fr',
        sentence: '',
        now: now,
      );
      if (w != null) added++;
    }
    await saveVocab(data.vocab);
    if (mounted) {
      sounds.play(Sfx.lesson);
      setState(() {
        _finished = true;
        _wordsAdded = added;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_finished) {
      body = _buildEnd(context);
    } else if (_quiz != null) {
      body = _buildQuestion(context);
    } else {
      body = _buildCard(context);
    }
    return Scaffold(
      appBar: AppBar(title: Text('Leçon ${widget.lesson + 1} · ${_lesson.title}')),
      body: Halftone(
        child: SafeArea(
          top: false,
          child: !_again || _finished
              ? body
              : Column(
                  children: [
                    StepPills(
                      const ['Fiches', 'Quiz'],
                      selected: _quiz == null ? 0 : 1,
                      color: Pastel.mint,
                      onSelected: (i) => i == 1
                          ? _startQuiz()
                          : setState(() {
                              _quiz = null;
                              _card = 0;
                            }),
                    ),
                    Expanded(child: body),
                  ],
                ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- fiches

  Widget _buildCard(BuildContext context) {
    final c = Cartoon.of(context);
    final k = _lesson.kanji[_card];
    final last = _card == _lesson.kanji.length - 1;
    TextStyle label = TextStyle(color: c.mute, fontWeight: FontWeight.w700, fontSize: 13);
    TextStyle jp = TextStyle(fontFamily: japaneseFont, fontSize: 20, fontWeight: FontWeight.w700, color: c.ink);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: CartoonProgress(value: (_card + 1) / _lesson.kanji.length, color: Pastel.mint),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              CartoonBox(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(k.kanji, style: TextStyle(fontFamily: japaneseFont, fontSize: 110, fontWeight: FontWeight.w700, height: 1.15, color: c.ink)),
                    Text(k.meaning, textAlign: TextAlign.center, style: TextStyle(fontFamily: titleFont, fontSize: 24, fontWeight: FontWeight.w800, color: c.ink)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CartoonBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (k.kun.isNotEmpty) ...[
                      Text('Lecture japonaise (kun)', style: label),
                      Text(k.kun, style: jp),
                      const SizedBox(height: 8),
                    ],
                    if (k.on.isNotEmpty) ...[
                      Text('Lecture chinoise (on), surtout dans les mots composés', style: label),
                      Text(k.on, style: jp),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CartoonBox(
                color: Pastel.mint.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Exemple', style: label),
                    Text(k.exampleReading, style: TextStyle(fontFamily: japaneseFont, fontSize: 13, color: c.mute)),
                    Text(k.example, style: jp.copyWith(fontSize: 28)),
                    Text(k.exampleMeaning, style: TextStyle(fontWeight: FontWeight.w700, color: c.ink)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: Row(
            children: [
              if (_card > 0) ...[
                Expanded(
                  child: CartoonButton(
                    label: 'Précédent',
                    icon: Icons.chevron_left,
                    color: Colors.white,
                    onPressed: () => setState(() => _card--),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: CartoonButton(
                  label: last ? 'Passer au quiz' : 'Suivant',
                  icon: last ? Icons.quiz_outlined : Icons.chevron_right,
                  onPressed: last ? _startQuiz : () => setState(() => _card++),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- quiz

  Widget _buildQuestion(BuildContext context) {
    final c = Cartoon.of(context);
    final q = _quiz![_q];
    final answered = _picked != null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: CartoonProgress(value: (_q + 1) / _quiz!.length, color: Pastel.mint),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(q.prompt, textAlign: TextAlign.center, style: TextStyle(fontFamily: titleFont, fontSize: 20, fontWeight: FontWeight.w800, color: c.ink)),
              const SizedBox(height: 8),
              Center(
                child: Text(q.shown, style: TextStyle(fontFamily: japaneseFont, fontSize: 72, fontWeight: FontWeight.w700, color: c.ink)),
              ),
              const SizedBox(height: 12),
              for (final choice in q.choices) ...[
                _Choice(
                  text: choice,
                  japanese: q.japaneseChoices,
                  state: !answered
                      ? null
                      : choice == q.answer
                      ? true
                      : choice == _picked
                      ? false
                      : null,
                  onTap: () => _answer(choice),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        if (answered)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: CartoonButton(
              label: _picked == q.answer ? 'Bien joué ! Continuer' : 'Continuer (elle reviendra)',
              icon: Icons.arrow_forward,
              onPressed: _continue,
            ),
          ),
      ],
    );
  }

  Widget _buildEnd(BuildContext context) {
    final c = Cartoon.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Text('Leçon terminée !', textAlign: TextAlign.center, style: TextStyle(fontFamily: titleFont, fontSize: 28, fontWeight: FontWeight.w800, color: c.ink)),
        const SizedBox(height: 12),
        Text(_lesson.chars.split('').join(' '), textAlign: TextAlign.center, style: TextStyle(fontFamily: japaneseFont, fontSize: 34, fontWeight: FontWeight.w700, color: c.ink)),
        const SizedBox(height: 16),
        Text(
          '$_firstTry / $_questionCount réponses justes du premier coup.\n'
          '${_wordsAdded == 0 ? 'Les mots d’exemple étaient déjà dans ta collection.' : '$_wordsAdded mot${_wordsAdded > 1 ? 's' : ''} d’exemple ajouté${_wordsAdded > 1 ? 's' : ''} à tes révisions.'}\n'
          'Ces kanji apparaissent maintenant en kanji dans les histoires (écriture « Mes 漢字 »).',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700, height: 1.5),
        ),
        const SizedBox(height: 24),
        CartoonButton(label: 'Retour aux cours', icon: Icons.check, onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.text, required this.japanese, required this.state, required this.onTap});

  final String text;
  final bool japanese;
  final bool? state; // true = bonne réponse, false = mauvaise touchée, null = neutre
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final color = switch (state) {
      true => Pastel.knownBg,
      false => Pastel.newBg,
      null => null,
    };
    return CartoonBox(
      color: color,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: japanese ? japaneseFont : null,
                fontSize: japanese ? 22 : 17,
                fontWeight: FontWeight.w700,
                color: state == null ? c.ink : Pastel.ink,
              ),
            ),
          ),
          if (state == true) const Icon(Icons.check_circle, color: Pastel.knownLine),
          if (state == false) const Icon(Icons.cancel, color: Pastel.newLine),
        ],
      ),
    );
  }
}
