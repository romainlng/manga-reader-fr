// Affichage d'une phrase découpée en mots, et fiche détaillée d'un mot.

import 'package:material_ui/material_ui.dart';

import 'reading.dart';

/// La phrase, mot par mot, avec la lecture (furigana) au-dessus des kanji.
/// Un appui sur un mot appelle [onTap].
class SentenceView extends StatelessWidget {
  const SentenceView({super.key, required this.words, required this.onTap, this.showReadings = true});

  final List<Word> words;
  final void Function(Word) onTap;

  /// Furigana : la lecture en kana au-dessus des mots (réglable).
  final bool showReadings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 10,
      children: [
        for (final w in words)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onTap(w),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: w.isGrammar ? null : scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
                // Mot absent du dictionnaire : souligné en orange, sauf si on sait
                // quand même ce que c'est (nom de personne, bégaiement).
                border: w.found || w.grammar.isNotEmpty ? null : Border.all(color: Colors.orange),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    showReadings && w.needsReading ? w.reading : ' ',
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  ),
                  Text(
                    w.surface,
                    style: TextStyle(
                      fontSize: 24,
                      color: w.isGrammar ? scheme.onSurfaceVariant : scheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Fiche d'un mot, affichée en bas de l'écran.
class WordSheet extends StatelessWidget {
  const WordSheet({
    super.key,
    required this.word,
    required this.alreadyAdded,
    required this.onAdd,
  });

  final Word word;
  final bool alreadyAdded;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = word.found ? word.entries.first : null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(entry?.headword ?? word.base, style: const TextStyle(fontSize: 40)),
            Text(
              [if (entry != null) entry.kana.first, word.pos].join(' · '),
              style: theme.textTheme.titleMedium,
            ),
            if (word.grammar.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Rôle : ${word.grammar}', style: theme.textTheme.bodyLarge),
              ),
            if (word.surface != word.base) ...[
              const SizedBox(height: 12),
              Text('Dans la bulle : ${word.surface}', style: theme.textTheme.bodyLarge),
              for (final a in word.aux)
                if (a.meaning.isNotEmpty)
                  Text('  + ${a.surface} (${a.base}) : ${a.meaning}'),
            ],
            const Divider(height: 32),
            if (entry == null)
              Text(word.grammar.isEmpty ? 'Mot absent du dictionnaire.' : 'Pas de définition : ce n’est pas un mot du dictionnaire.')
            else ...[
              if (entry.lang == 'en')
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('Pas encore de traduction française, sens en anglais :',
                      style: TextStyle(color: theme.colorScheme.error)),
                ),
              for (final (i, s) in entry.senses.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${i + 1}. ${s.glosses.join(' ; ')}',
                      style: theme.textTheme.bodyLarge),
                ),
              if (entry.senses.any((s) => s.source == 'yonde'))
                Text('Traduction rédigée par une IA',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 16),
            if (entry != null)
              FilledButton.icon(
                onPressed: alreadyAdded ? null : onAdd,
                icon: Icon(alreadyAdded ? Icons.check : Icons.add),
                label: Text(alreadyAdded ? 'Déjà dans tes révisions' : 'Ajouter à mes révisions'),
              ),
          ],
        ),
      ),
    );
  }
}
