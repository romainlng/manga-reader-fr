// Révision des mots ajoutés depuis les bulles.
//
// Une carte montre le mot ; « Voir la réponse » révèle la lecture, les sens
// et la bulle d'origine ; puis « Oublié » ou « Je savais » (FSRS).

import 'package:material_ui/material_ui.dart';

import 'sounds.dart';
import 'storage.dart';
import 'vocab_deck.dart';

class VocabScreen extends StatefulWidget {
  const VocabScreen({super.key, required this.vocab});

  final VocabDeck vocab;

  @override
  State<VocabScreen> createState() => _VocabScreenState();
}

class _VocabScreenState extends State<VocabScreen> {
  List<VocabWord> _queue = [];
  bool _revealed = false;

  DateTime _now() => DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _queue = widget.vocab.dueNow(_now());
  }

  void _answer(bool remembered) {
    widget.vocab.review(_queue.first, remembered, _now());
    saveVocab(widget.vocab);
    setState(() {
      _queue.removeAt(0);
      if (_queue.isEmpty) _queue = widget.vocab.dueNow(_now());
      _revealed = false;
    });
    sounds.play(_queue.isEmpty ? Sfx.win : (remembered ? Sfx.good : Sfx.wrong));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mots : ${_queue.length} à réviser')),
      body: _queue.isEmpty ? _buildCollection() : _buildCard(_queue.first),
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
            Text('« ${w.sentence} »',
                textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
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

  Widget _buildCollection() {
    final words = widget.vocab.words.values.toList().reversed.toList();
    if (words.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Aucun mot pour l\'instant.\nAjoute des mots depuis l\'onglet « Lire ».',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      children: [
        const ListTile(title: Text('Rien à réviser. Ta collection :')),
        for (final w in words)
          ListTile(
            title: Text('${w.word}  ${w.reading}'),
            subtitle: Text(w.meanings.isEmpty ? '' : w.meanings.first),
            trailing: IconButton(
              tooltip: 'Retirer',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                setState(() => widget.vocab.remove(w.id));
                saveVocab(widget.vocab);
              },
            ),
          ),
      ],
    );
  }
}
