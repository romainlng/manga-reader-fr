// Une unité de grammaire, en 5 étapes :
//  1. les mots (avec la voix) ;
//  2. la scène : un petit dialogue, traduction cachée (toucher pour la voir) ;
//  3. la remarque : la règle en français simple, et le piège courant ;
//  4. les exercices, du plus facile au plus dur (écouter, choisir, remettre
//     dans l'ordre, écrire en romaji). Une réponse fausse explique pourquoi et
//     la question revient à la fin ;
//  5. le bilan : l'unité est notée terminée et ses mots rejoignent la
//     collection (révision FSRS avec les autres mots).
//
// Une unité déjà terminée se rouvre quand on veut : une rangée de boutons mène
// directement à l'étape voulue.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/grammar.dart';
import '../course/romaji.dart';
import '../sounds.dart';
import '../speech.dart';
import '../storage.dart';
import '../ui/cartoon.dart';

enum _Step { words, scene, note, exercises, end }

class GrammarUnitScreen extends StatefulWidget {
  const GrammarUnitScreen({super.key, required this.data, required this.unit, this.random});

  final AppData data;
  final GrammarUnit unit;
  final math.Random? random; // pour des tests reproductibles

  @override
  State<GrammarUnitScreen> createState() => _GrammarUnitScreenState();
}

class _GrammarUnitScreenState extends State<GrammarUnitScreen> {
  late final math.Random _random = widget.random ?? math.Random();
  _Step _step = _Step.words;
  bool? _voice; // null : on ne sait pas encore si la voix japonaise est là

  // Exercices
  late List<Exercise> _queue = [...widget.unit.exercises];
  int _i = 0;
  final Set<Exercise> _missed = {};
  int _firstTry = 0;
  int _wordsAdded = 0;

  /// Déjà terminée une fois : on circule librement entre les étapes.
  late final bool _again = widget.data.grammar.done.contains(widget.unit.number);

  void _goTo(int step) => setState(() {
    _step = _Step.values[step];
    if (_step != _Step.exercises) return;
    _queue = [...widget.unit.exercises]; // les exercices repartent du début
    _i = _firstTry = 0;
    _missed.clear();
  });

  @override
  void initState() {
    super.initState();
    speech.available().then((ok) {
      if (mounted) setState(() => _voice = ok);
    });
  }

  void _next() => setState(() => _step = _Step.values[_step.index + 1]);

  /// Appelé par un exercice une fois la réponse vérifiée.
  void _answered(bool correct) {
    sounds.play(correct ? Sfx.good : Sfx.wrong);
    final ex = _queue[_i];
    if (correct) {
      if (!_missed.contains(ex)) _firstTry++;
    } else {
      _missed.add(ex);
      _queue.add(ex); // elle reviendra à la fin
    }
  }

  Future<void> _continue() async {
    if (_i + 1 < _queue.length) {
      setState(() => _i++);
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    final data = widget.data;
    data.grammar.done.add(widget.unit.number);
    await saveGrammar(data.grammar);
    final now = DateTime.now().toUtc();
    var added = 0;
    for (final w in widget.unit.words) {
      if (w.kana.startsWith('〜')) continue; // un morceau de grammaire, pas un mot
      final v = data.vocab.add(word: w.kana, reading: w.kana, meanings: [w.fr], lang: 'fr', sentence: '', now: now);
      if (v != null) added++;
    }
    await saveVocab(data.vocab);
    if (mounted) {
      sounds.play(Sfx.lesson);
      setState(() {
        _wordsAdded = added;
        _step = _Step.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_step) {
      _Step.words => _buildWords(context),
      _Step.scene => _buildScene(context),
      _Step.note => _buildNote(context),
      _Step.exercises => _buildExercise(context),
      _Step.end => _buildEnd(context),
    };
    return Scaffold(
      appBar: AppBar(title: Text(widget.unit.isMini ? 'Mini-cours · ${widget.unit.point}' : 'Unité ${widget.unit.number} · ${widget.unit.point}')),
      body: Halftone(
        child: SafeArea(
          top: false,
          child: !_again || _step == _Step.end
              ? body
              : Column(
                  children: [
                    StepPills(
                      const ['Mots', 'Scène', 'Règle', 'Exercices'],
                      selected: _step.index,
                      color: Pastel.lavender,
                      onSelected: _goTo,
                    ),
                    Expanded(child: body),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _page({required List<Widget> children, required String button, required VoidCallback onPressed, IconData icon = Icons.chevron_right}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: CartoonProgress(value: (_step.index + 1) / 5, color: Pastel.lavender),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(18), children: children),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: CartoonButton(label: button, icon: icon, onPressed: onPressed),
        ),
      ],
    );
  }

  Widget _voiceHint(BuildContext context) {
    if (_voice != false) return const SizedBox.shrink();
    final c = Cartoon.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CartoonBox(
        color: Pastel.yellow.withValues(alpha: 0.5),
        child: Text(
          'Pas de voix japonaise sur ce téléphone. Pour l’entendre : Paramètres > Gestion globale > '
          'Synthèse vocale, puis télécharge la langue japonaise.',
          style: TextStyle(color: c.ink, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ 1. mots

  Widget _buildWords(BuildContext context) {
    final c = Cartoon.of(context);
    final u = widget.unit;
    return _page(
      button: 'Voir la scène',
      onPressed: _next,
      children: [
        Text(
          u.title,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: japaneseFont, fontSize: 26, fontWeight: FontWeight.w700, color: c.ink),
        ),
        const SizedBox(height: 4),
        Text(
          u.canDo,
          textAlign: TextAlign.center,
          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _voiceHint(context),
        SectionLabel('Les mots de l’unité (${u.words.length})'),
        for (final w in u.words) ...[
          CartoonBox(
            onTap: () => speech.say(w.kana),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.kana,
                        style: TextStyle(fontFamily: japaneseFont, fontSize: 22, fontWeight: FontWeight.w700, color: c.ink),
                      ),
                      Text(
                        w.fr,
                        style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.volume_up_outlined, color: c.mute),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  // ------------------------------------------------------------ 2. scène

  Widget _buildScene(BuildContext context) {
    final c = Cartoon.of(context);
    return _page(
      button: 'Voir la règle',
      onPressed: _next,
      children: [
        Text(
          'La scène',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: titleFont, fontSize: 22, fontWeight: FontWeight.w800, color: c.ink),
        ),
        const SizedBox(height: 4),
        Text(
          'Écoute et devine le sens. Touche une réplique pour voir sa traduction.',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        for (final (i, line) in widget.unit.scene.indexed) ...[_SceneBubble(line: line, right: i.isOdd), const SizedBox(height: 10)],
      ],
    );
  }

  // ------------------------------------------------------------ 3. remarque

  Widget _buildNote(BuildContext context) {
    final c = Cartoon.of(context);
    final u = widget.unit;
    return _page(
      button: 'Aux exercices',
      icon: Icons.edit_outlined,
      onPressed: _next,
      children: [
        Text(
          u.point,
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: japaneseFont, fontSize: 26, fontWeight: FontWeight.w700, color: c.ink),
        ),
        const SizedBox(height: 14),
        CartoonBox(
          padding: const EdgeInsets.all(16),
          child: Text(
            u.note,
            style: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: c.ink),
          ),
        ),
        const SizedBox(height: 12),
        CartoonBox(
          color: Pastel.pink.withValues(alpha: 0.35),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Attention',
                style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, color: c.ink),
              ),
              const SizedBox(height: 4),
              Text(
                u.pitfall,
                style: TextStyle(height: 1.45, fontWeight: FontWeight.w600, color: c.ink),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------ 4. exercices

  Widget _buildExercise(BuildContext context) {
    final ex = _queue[_i];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: CartoonProgress(value: (_i + 1) / _queue.length, color: Pastel.lavender),
        ),
        Expanded(
          // La clé force un nouvel état à chaque question (même exercice repris).
          child: switch (ex) {
            ChoiceExercise() => _ChoiceView(key: ValueKey(_i), ex: ex, random: _random, onAnswered: _answered, onContinue: _continue),
            OrderExercise() => _OrderView(key: ValueKey(_i), ex: ex, random: _random, onAnswered: _answered, onContinue: _continue),
            WriteExercise() => _WriteView(key: ValueKey(_i), ex: ex, onAnswered: _answered, onContinue: _continue),
          },
        ),
      ],
    );
  }

  // ------------------------------------------------------------ 5. bilan

  Widget _buildEnd(BuildContext context) {
    final c = Cartoon.of(context);
    final total = widget.unit.exercises.length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Text(
          widget.unit.isMini ? 'Mini-cours terminé !' : 'Unité terminée !',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: titleFont, fontSize: 28, fontWeight: FontWeight.w800, color: c.ink),
        ),
        const SizedBox(height: 12),
        Text(
          widget.unit.canDo,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink),
        ),
        const SizedBox(height: 16),
        Text(
          '$_firstTry / $total exercices réussis du premier coup.\n'
          '${_wordsAdded == 0 ? 'Les mots de l’unité étaient déjà dans ta collection.' : '$_wordsAdded mot${_wordsAdded > 1 ? 's' : ''} ajouté${_wordsAdded > 1 ? 's' : ''} à tes révisions.'}',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700, height: 1.5),
        ),
        const SizedBox(height: 24),
        CartoonButton(label: 'Retour aux cours', icon: Icons.check, onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

/// Petit titre de liste, dans l'écran d'une unité.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 16, color: Cartoon.of(context).ink),
    ),
  );
}

class _SceneBubble extends StatefulWidget {
  const _SceneBubble({required this.line, required this.right});

  final SceneLine line;
  final bool right; // les répliques alternent à gauche et à droite

  @override
  State<_SceneBubble> createState() => _SceneBubbleState();
}

class _SceneBubbleState extends State<_SceneBubble> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final line = widget.line;
    return Padding(
      padding: EdgeInsets.only(left: widget.right ? 36 : 0, right: widget.right ? 0 : 36),
      child: CartoonBox(
        color: widget.right ? Pastel.sky.withValues(alpha: 0.35) : Pastel.mint.withValues(alpha: 0.35),
        onTap: () => setState(() => _shown = !_shown),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    line.speaker,
                    style: TextStyle(fontFamily: japaneseFont, color: c.mute, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Écouter',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.volume_up_outlined),
                  onPressed: () => speech.say(line.jp),
                ),
              ],
            ),
            Text(
              line.jp,
              style: TextStyle(fontFamily: japaneseFont, fontSize: 20, fontWeight: FontWeight.w700, color: c.ink),
            ),
            const SizedBox(height: 4),
            Text(
              _shown ? line.fr : 'Toucher pour traduire',
              style: TextStyle(color: c.mute, fontWeight: FontWeight.w700, fontStyle: _shown ? null : FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- exercices

TextStyle _jpStyle(BuildContext context, double size) =>
    TextStyle(fontFamily: japaneseFont, fontSize: size, fontWeight: FontWeight.w700, color: Cartoon.of(context).ink);

Widget _prompt(BuildContext context, String text) => Text(
  text,
  textAlign: TextAlign.center,
  style: TextStyle(fontFamily: titleFont, fontSize: 19, fontWeight: FontWeight.w800, color: Cartoon.of(context).ink),
);

/// Le bas d'un exercice : bouton Vérifier, puis la correction et Continuer.
class _Bottom extends StatelessWidget {
  const _Bottom({
    required this.checked,
    required this.correct,
    required this.answer,
    required this.explanation,
    this.tip,
    required this.onCheck,
    required this.onContinue,
  });

  final bool checked;
  final bool correct;
  final String answer; // la bonne réponse, montrée si c'est faux
  final String explanation;
  final String? tip; // remarque même si c'est juste (orthographe d'une particule)
  final VoidCallback? onCheck; // null : rien à vérifier encore
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    if (!checked) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: CartoonButton(label: 'Vérifier', icon: Icons.check, onPressed: onCheck),
      );
    }
    final japanese = RegExp(r'[\u3040-\u30ff]').hasMatch(answer);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CartoonBox(
            color: correct ? Pastel.knownBg : Pastel.newBg,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  correct ? 'Juste !' : 'Pas tout à fait',
                  style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 17, color: correct ? Pastel.knownText : Pastel.newText),
                ),
                if (!correct) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          answer,
                          style: japanese ? _jpStyle(context, 18).copyWith(color: Pastel.ink) : const TextStyle(fontWeight: FontWeight.w800, color: Pastel.ink),
                        ),
                      ),
                      if (japanese)
                        IconButton(
                          tooltip: 'Écouter',
                          icon: const Icon(Icons.volume_up_outlined, color: Pastel.ink),
                          onPressed: () => speech.say(answer),
                        ),
                    ],
                  ),
                ],
                if (!correct || tip != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    tip ?? explanation,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Pastel.ink, height: 1.4),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          CartoonButton(label: correct ? 'Continuer' : 'Continuer (il reviendra)', icon: Icons.arrow_forward, onPressed: onContinue),
        ],
      ),
    );
  }
}

class _ChoiceView extends StatefulWidget {
  const _ChoiceView({super.key, required this.ex, required this.random, required this.onAnswered, required this.onContinue});

  final ChoiceExercise ex;
  final math.Random random;
  final void Function(bool correct) onAnswered;
  final VoidCallback onContinue;

  @override
  State<_ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends State<_ChoiceView> {
  late final List<String> _choices = [...widget.ex.choices]..shuffle(widget.random);
  String? _picked;

  @override
  void initState() {
    super.initState();
    if (widget.ex.mode == ChoiceMode.listen) speech.say(widget.ex.jp);
  }

  void _pick(String c) {
    if (_picked != null) return;
    setState(() => _picked = c);
    widget.onAnswered(c == widget.ex.answer);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final ex = widget.ex;
    final listen = ex.mode == ChoiceMode.listen;
    final showJp = ex.jp.isNotEmpty && (!listen || _picked != null);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _prompt(context, ex.prompt),
              const SizedBox(height: 14),
              if (listen)
                Center(
                  child: CartoonButton(label: 'Réécouter', icon: Icons.volume_up, color: Pastel.sky, onPressed: () => speech.say(ex.jp)),
                ),
              if (showJp) ...[
                const SizedBox(height: 10),
                CartoonBox(
                  padding: const EdgeInsets.all(14),
                  child: Text(ex.jp, textAlign: TextAlign.center, style: _jpStyle(context, ex.mode == ChoiceMode.read ? 19 : 24)),
                ),
              ],
              const SizedBox(height: 16),
              for (final choice in _choices) ...[
                CartoonBox(
                  color: _picked == null
                      ? null
                      : choice == ex.answer
                      ? Pastel.knownBg
                      : choice == _picked
                      ? Pastel.newBg
                      : null,
                  onTap: () => _pick(choice),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    choice,
                    style: ex.japaneseChoices
                        ? _jpStyle(context, 20).copyWith(color: _picked == null ? c.ink : Pastel.ink)
                        : TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _picked == null ? c.ink : Pastel.ink),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        if (_picked != null)
          _Bottom(checked: true, correct: _picked == ex.answer, answer: ex.answer, explanation: ex.explanation, onCheck: null, onContinue: widget.onContinue),
      ],
    );
  }
}

class _OrderView extends StatefulWidget {
  const _OrderView({super.key, required this.ex, required this.random, required this.onAnswered, required this.onContinue});

  final OrderExercise ex;
  final math.Random random;
  final void Function(bool correct) onAnswered;
  final VoidCallback onContinue;

  @override
  State<_OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<_OrderView> {
  // Les tuiles, repérées par leur position (deux tuiles peuvent porter le même mot).
  late final List<String> _pool = [...widget.ex.tiles, ...widget.ex.extra]..shuffle(widget.random);
  final List<int> _chosen = [];
  bool? _correct;

  void _check() {
    final answer = [for (final i in _chosen) _pool[i]].join(' ');
    final ok = answer == widget.ex.answer;
    setState(() => _correct = ok);
    widget.onAnswered(ok);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final done = _correct != null;
    Widget tile(int i, {required bool inAnswer}) => ActionChip(
      label: Text(_pool[i], style: _jpStyle(context, 20)),
      backgroundColor: inAnswer ? Pastel.yellow.withValues(alpha: 0.6) : c.card,
      side: BorderSide(color: c.line, width: 1.5),
      onPressed: done
          ? null
          : () => setState(() {
              if (inAnswer) {
                _chosen.remove(i);
              } else {
                _chosen.add(i);
              }
            }),
    );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _prompt(context, 'Remets les mots dans l’ordre'),
              const SizedBox(height: 8),
              Text(
                widget.ex.fr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink),
              ),
              const SizedBox(height: 16),
              CartoonBox(
                padding: const EdgeInsets.all(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [for (final i in _chosen) tile(i, inAnswer: true)]),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _pool.length; i++)
                    if (!_chosen.contains(i)) tile(i, inAnswer: false),
                ],
              ),
            ],
          ),
        ),
        _Bottom(
          checked: done,
          correct: _correct == true,
          answer: widget.ex.answer,
          explanation: widget.ex.explanation,
          onCheck: _chosen.isEmpty ? null : _check,
          onContinue: widget.onContinue,
        ),
      ],
    );
  }
}

class _WriteView extends StatefulWidget {
  const _WriteView({super.key, required this.ex, required this.onAnswered, required this.onContinue});

  final WriteExercise ex;
  final void Function(bool correct) onAnswered;
  final VoidCallback onContinue;

  @override
  State<_WriteView> createState() => _WriteViewState();
}

class _WriteViewState extends State<_WriteView> {
  final _text = TextEditingController();
  AnswerMatch? _match;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _check() {
    final m = answerMatch(_text.text, widget.ex.answers);
    setState(() => _match = m);
    widget.onAnswered(m != AnswerMatch.wrong);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final done = _match != null;
    final kana = romajiToKana(_text.text);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _prompt(context, 'Écris en japonais'),
              const SizedBox(height: 8),
              Text(
                widget.ex.fr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.ink),
              ),
              const SizedBox(height: 16),
              CartoonBox(
                padding: const EdgeInsets.all(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Text(kana.isEmpty ? '…' : kana, style: _jpStyle(context, 24)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _text,
                enabled: !done,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Tape en romaji',
                  helperText: 'は = ha, を = wo, ん = nn, っ = consonne doublée (kitte)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _text.text.trim().isEmpty || done ? null : _check(),
              ),
            ],
          ),
        ),
        _Bottom(
          checked: done,
          correct: _match != AnswerMatch.wrong,
          answer: widget.ex.answers.first,
          explanation: widget.ex.explanation,
          tip: _match == AnswerMatch.particleSpelling ? 'Une particule s’écrit autrement qu’elle se prononce : は se tape « ha », を « wo », へ « he ».' : null,
          onCheck: _text.text.trim().isEmpty ? null : _check,
          onContinue: widget.onContinue,
        ),
      ],
    );
  }
}
