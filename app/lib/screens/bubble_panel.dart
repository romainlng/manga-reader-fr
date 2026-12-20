// La fiche d'une bulle : elle glisse du bas de l'écran, par-dessus la page,
// seulement quand on touche une bulle. On la tire vers le haut pour la voir en
// grand, vers le bas (ou la croix) pour la fermer.
//
// En haut : la phrase en japonais (mots touchables, furigana réglables).
// Dessous, trois onglets (pastilles) : Mots (sens de chaque mot), Kanji (vert = déjà dans
// ta collection, rouge = nouveau) et Grammaire (particules, terminaisons).
//
// Entre la phrase et les onglets : la traduction française de la bulle entière
// (route /translate). Cachée par défaut : on essaie d'abord de comprendre avec
// les mots, puis on la touche pour vérifier (réglage « Traduction visible »).

import 'package:material_ui/material_ui.dart';

import '../progress.dart';
import '../reading.dart';
import '../ui/cartoon.dart';
import '../word_view.dart';

class BubblePanel extends StatefulWidget {
  const BubblePanel({
    super.key,
    required this.reading,
    required this.error,
    required this.loading,
    required this.furigana,
    required this.translation,
    required this.showTranslation,
    this.timings,
    required this.known,
    required this.number,
    required this.total,
    required this.onWord,
    required this.onAddWords,
    required this.onEdit,
    required this.onClose,
    this.onPrevious,
    this.onNext,
    this.scrollController,
  });

  final Reading? reading;
  final String? error;
  final bool loading;
  final bool furigana;
  final Future<String>? translation; // demandée dès que la bulle est lue
  final bool showTranslation; // visible d'office, sans toucher
  final String? timings; // « OCR 850 ms · mots 12 ms… » (réglage Temps de calcul)
  final Set<String> known; // kanji déjà dans la collection
  final int? number; // numéro de la bulle (null = texte tapé à la main)
  final int total;
  final void Function(Word) onWord;
  final void Function(List<Word>) onAddWords;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  final VoidCallback? onPrevious; // bulle précédente (null = pas de flèche active)
  final VoidCallback? onNext; // bulle suivante
  /// Fourni par la feuille glissante (DraggableScrollableSheet) : faire défiler
  /// la fiche vers le haut l'agrandit, vers le bas la réduit.
  final ScrollController? scrollController;

  @override
  State<BubblePanel> createState() => _BubblePanelState();
}

class _BubblePanelState extends State<BubblePanel> {
  // Onglet affiché : 0 = Mots, 1 = Kanji, 2 = Grammaire.
  int _tab = 0;

  @override
  void didUpdateWidget(BubblePanel old) {
    super.didUpdateWidget(old);
    if (!identical(old.reading, widget.reading)) _tab = 0; // nouvelle bulle : retour aux mots
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    // Fiche d'explication sur fond bleu clair (maquette v9) ; bleu nuit en sombre.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final w = widget;
    return Material(
      color: dark ? const Color(0xFF1F3442) : Pastel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: c.line, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      // Un seul défilement pour toute la fiche : la phrase, la traduction et
      // les explications prennent toute la largeur et toute la hauteur
      // disponibles, au lieu d'être serrées dans des cases fixes.
      child: ListView(
        controller: w.scrollController,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          // Poignée : on tire la fiche vers le haut ou le bas.
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8, bottom: 4),
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: c.mute.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: InkTag(w.number == null ? 'TEXTE' : 'BULLE ${w.number} / ${w.total}'),
                  ),
                ),
              ),
              if (w.number != null) ...[
                IconButton(
                  tooltip: 'Bulle précédente',
                  onPressed: w.loading ? null : w.onPrevious,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Bulle suivante',
                  onPressed: w.loading ? null : w.onNext,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
              IconButton(
                tooltip: 'Corriger le texte',
                onPressed: w.reading == null ? null : w.onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(tooltip: 'Fermer', onPressed: w.onClose, icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 6),
          ..._content(context, c),
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, Cartoon c) {
    final w = widget;
    if (w.error != null) {
      return [Text(w.error!, style: TextStyle(color: Pastel.newText, fontWeight: FontWeight.w700))];
    }
    final r = w.reading;
    if (r == null) {
      return const [
        Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('Lecture de la bulle…'))),
      ];
    }
    if (r.words.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(child: Text('Aucun texte trouvé dans cette bulle.', style: TextStyle(color: c.mute))),
        ),
      ];
    }
    return [
      SentenceView(words: r.words, onTap: w.onWord, showReadings: w.furigana),
      if (w.timings != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(w.timings!, style: TextStyle(color: c.mute, fontSize: 12)),
        ),
      const SizedBox(height: 10),
      if (w.translation != null)
        _TranslationCard(
          // Nouvelle bulle = nouvelle carte, de nouveau cachée.
          key: ObjectKey(w.translation),
          translation: w.translation!,
          startRevealed: w.showTranslation,
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (i, label) in [(0, 'Mots'), (1, _kanjiTabLabel(r)), (2, 'Grammaire')])
            FilterPill(label: label, selected: _tab == i, onTap: () => setState(() => _tab = i)),
        ],
      ),
      const SizedBox(height: 6),
      switch (_tab) {
        0 => _WordsTab(words: r.words, onWord: w.onWord),
        1 => _KanjiTab(words: r.words, known: w.known, onWord: w.onWord, onAddWords: w.onAddWords),
        _ => _GrammarTab(words: r.words),
      },
    ];
  }

  String _kanjiTabLabel(Reading r) {
    final n = kanjiIn(r.text).where((k) => !widget.known.contains(k)).length;
    return n == 0 ? 'Kanji' : 'Kanji ($n)';
  }
}

/// La traduction de la bulle : un bouton « Voir la traduction » tant qu'elle
/// est cachée, puis la phrase en français (ou l'erreur du serveur).
class _TranslationCard extends StatefulWidget {
  const _TranslationCard({super.key, required this.translation, required this.startRevealed});

  final Future<String> translation;
  final bool startRevealed;

  @override
  State<_TranslationCard> createState() => _TranslationCardState();
}

class _TranslationCardState extends State<_TranslationCard> {
  late bool _revealed = widget.startRevealed;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final style = TextStyle(fontSize: 16, color: c.ink, fontWeight: FontWeight.w700);
    return Material(
      color: _revealed ? Pastel.yellow.withValues(alpha: 0.35) : c.soft,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        // Un toucher révèle ; un autre recache (pour se tester de nouveau).
        onTap: () => setState(() => _revealed = !_revealed),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: !_revealed
              ? Row(
                  children: [
                    Icon(Icons.visibility_outlined, size: 18, color: c.mute),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Voir la traduction',
                          style: TextStyle(fontSize: 13, color: c.mute, fontWeight: FontWeight.w800)),
                    ),
                  ],
                )
              : FutureBuilder<String>(
                  future: widget.translation,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Text('Traduction indisponible : ${snap.error}',
                          style: TextStyle(fontSize: 12, color: Pastel.newText, fontWeight: FontWeight.w700));
                    }
                    if (!snap.hasData) {
                      return Text('Traduction…', style: TextStyle(fontSize: 13, color: c.mute));
                    }
                    final fr = snap.data!.trim();
                    return Text.rich(TextSpan(children: [
                      const TextSpan(text: '🇫🇷  '),
                      TextSpan(text: fr.isEmpty ? '(rien à traduire)' : fr, style: style),
                    ]));
                  },
                ),
        ),
      ),
    );
  }
}

/// Premier sens d'un mot, ou une explication s'il n'est pas dans le dico.
String firstGloss(Word w) {
  if (!w.found) return w.grammar.isNotEmpty ? w.grammar : 'pas dans le dictionnaire';
  final senses = w.entries.first.senses;
  if (senses.isEmpty) return '';
  return senses.first.glosses.take(2).join(', ');
}

class _WordsTab extends StatelessWidget {
  const _WordsTab({required this.words, required this.onWord});

  final List<Word> words;
  final void Function(Word) onWord;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final content = words.where((w) => !w.isGrammar).toList();
    if (content.isEmpty) {
      return _Empty('Que de la grammaire ici !');
    }
    return Column(children: [
      for (final (i, w) in content.indexed) ...[
        if (i > 0) Divider(height: 1, color: c.soft),
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => onWord(w),
          title: Text.rich(TextSpan(children: [
            TextSpan(text: w.surface, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (w.needsReading)
              TextSpan(text: '  ${w.reading}', style: TextStyle(fontSize: 15, color: c.mute)),
          ])),
          subtitle: Text(firstGloss(w), maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right),
        ),
      ],
    ]);
  }
}

class _KanjiTab extends StatelessWidget {
  const _KanjiTab({required this.words, required this.known, required this.onWord, required this.onAddWords});

  final List<Word> words;
  final Set<String> known;
  final void Function(Word) onWord;
  final void Function(List<Word>) onAddWords;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    // Chaque kanji, avec le premier mot de la bulle qui le contient.
    final byKanji = <String, Word>{};
    for (final w in words) {
      for (final k in kanjiIn(w.surface)) {
        byKanji.putIfAbsent(k, () => w);
      }
    }
    if (byKanji.isEmpty) {
      return _Empty('Pas de kanji dans cette bulle.');
    }
    final newWords = <Word>{
      for (final e in byKanji.entries)
        if (!known.contains(e.key) && e.value.found) e.value,
    }.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in byKanji.entries)
              KanjiChip(kanji: e.key, known: known.contains(e.key), onTap: () => onWord(e.value)),
          ],
        ),
        const SizedBox(height: 12),
        if (newWords.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: CartoonButton(
              label: 'Ajouter ${newWords.length} mot${newWords.length > 1 ? 's' : ''} à ma collection',
              icon: Icons.add,
              color: Pastel.mint,
              height: 44,
              onPressed: () => onAddWords(newWords),
            ),
          )
        else
          Text('Tous ces kanji sont déjà dans ta collection.', style: TextStyle(color: c.mute)),
      ],
    );
  }
}

class _GrammarTab extends StatelessWidget {
  const _GrammarTab({required this.words});

  final List<Word> words;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String)>[
      for (final w in words)
        if (w.isGrammar) (w.surface, w.grammar.isNotEmpty ? w.grammar : (w.found ? firstGloss(w) : w.pos)),
      for (final w in words)
        for (final a in w.aux) ('${w.surface} → ${a.surface}', a.meaning),
    ];
    if (items.isEmpty) {
      return _Empty('Rien de spécial ici.');
    }
    return Column(
      children: [
        for (final (jp, fr) in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(jp, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            subtitle: Text(fr),
          ),
      ],
    );
  }
}

/// Message d'onglet vide, centré.
class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text(text, style: TextStyle(color: Cartoon.of(context).mute))),
      );
}
