// Révision des mots ajoutés depuis les bulles.
//
// Une carte montre le mot ; « Voir la réponse » révèle la lecture, les sens
// et la bulle d'origine ; puis « Oublié » ou « Je savais » (FSRS). L'écran
// renvoie true quand la série est finie. La liste des mots est dans
// screens/collection_screen.dart.

import 'package:material_ui/material_ui.dart';

import 'sounds.dart';
import 'storage.dart';
import 'ui/cartoon.dart';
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
  bool _revealed = false;
  int _done = 0;

  DateTime _now() => DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _queue = _due();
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
    });
    sounds.play(_queue.isEmpty ? Sfx.win : (remembered ? Sfx.good : Sfx.wrong));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mots : ${_queue.length} à réviser')),
      body: _queue.isEmpty ? _buildEnd() : _buildCard(_queue.first),
    );
  }

  Widget _buildCard(VocabWord w) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),
          Text(w.word, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 24),
          if (!_revealed)
            FilledButton(
              onPressed: () => setState(() => _revealed = true),
              child: const Text('Voir la réponse'),
            )
          else ...[
            Text(w.reading, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 12),
            for (final m in w.meanings.take(3))
              Text(m, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            if (w.lang == 'en')
              Text('(anglais)', style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            if (w.sentence.isNotEmpty)
              Text('« ${w.sentence} »', textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _answer(false),
                    child: const Text('Oublié'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _answer(true),
                    child: const Text('Je savais'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEnd() {
    final c = Cartoon.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Text(
              'Tout est revu !',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 28, color: c.ink),
            ),
            const SizedBox(height: 10),
            Text(
              '$_done carte${_done > 1 ? 's' : ''} dans cette série.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: c.mute),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              child: CartoonButton(
                label: widget.nextLabel ?? 'Terminer',
                onPressed: () {
                  final next = widget.next;
                  if (next == null) return Navigator.pop(context);
                  Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: next));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
