// La mini page qui s'ouvre sous la photo quand on touche une bulle.
//
// En haut : la phrase en japonais (mots touchables, furigana réglables).
// Dessous, trois onglets : Mots (sens de chaque mot), Kanji (vert = déjà dans
// ta collection, rouge = nouveau) et Grammaire (particules, terminaisons).
//
// La traduction de la bulle entière n'existe pas encore : le serveur n'a qu'un
// dictionnaire mot à mot. Un encart le dit en attendant la route /translate.

import 'package:material_ui/material_ui.dart';

import '../progress.dart';
import '../reading.dart';
import '../ui/cartoon.dart';
import '../word_view.dart';

class BubblePanel extends StatelessWidget {
  const BubblePanel({
    super.key,
    required this.reading,
    required this.error,
    required this.loading,
    required this.furigana,
    required this.known,
    required this.number,
    required this.total,
    required this.onWord,
    required this.onAddWords,
    required this.onEdit,
    required this.onClose,
    required this.bottom,
  });

  final Reading? reading;
  final String? error;
  final bool loading;
  final bool furigana;
  final Set<String> known; // kanji déjà dans la collection
  final int? number; // numéro de la bulle (null = cadre tracé au doigt)
  final int total;
  final void Function(Word) onWord;
  final void Function(List<Word>) onAddWords;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  final Widget bottom; // les boutons de navigation entre bulles

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkTag(number == null ? 'CADRE' : 'BULLE $number / $total'),
              const Spacer(),
              IconButton(
                tooltip: 'Corriger le texte',
                onPressed: reading == null ? null : onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(tooltip: 'Fermer', onPressed: onClose, icon: const Icon(Icons.close)),
            ],
          ),
          Expanded(child: _content(context, c)),
          const SizedBox(height: 10),
          bottom,
        ],
      ),
    );
  }

  Widget _content(BuildContext context, Cartoon c) {
    if (error != null) {
      return SingleChildScrollView(
        child: Text(error!, style: TextStyle(color: Pastel.newText, fontWeight: FontWeight.w700)),
      );
    }
    final r = reading;
    if (r == null) {
      return const Center(child: Text('Lecture de la bulle…'));
    }
    if (r.words.isEmpty) {
      return Center(
        child: Text('Aucun texte trouvé dans ce cadre.', style: TextStyle(color: c.mute)),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Flexible : la phrase rétrécit (et défile) si le panneau manque de place.
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 110),
              child: SingleChildScrollView(
                child: SentenceView(words: r.words, onTap: onWord, showReadings: furigana),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _TranslationNote(),
          TabBar(
            labelStyle: const TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w800),
            labelColor: c.ink,
            unselectedLabelColor: c.mute,
            indicatorColor: Pastel.pink,
            indicatorWeight: 4,
            tabs: [
              const Tab(text: 'Mots', height: 38),
              Tab(text: _kanjiTabLabel(r), height: 38),
              const Tab(text: 'Grammaire', height: 38),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _WordsTab(words: r.words, onWord: onWord),
                _KanjiTab(words: r.words, known: known, onWord: onWord, onAddWords: onAddWords),
                _GrammarTab(words: r.words),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _kanjiTabLabel(Reading r) {
    final n = kanjiIn(r.text).where((k) => !known.contains(k)).length;
    return n == 0 ? 'Kanji' : 'Kanji ($n)';
  }
}

class _TranslationNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(10)),
      child: Text(
        'Traduction de la bulle : bientôt. Touche un mot pour son sens.',
        style: TextStyle(fontSize: 12, color: c.mute, fontWeight: FontWeight.w700),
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
      return Center(child: Text('Que de la grammaire ici !', style: TextStyle(color: c.mute)));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(top: 6),
      itemCount: content.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: c.soft),
      itemBuilder: (context, i) {
        final w = content[i];
        return ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          onTap: () => onWord(w),
          title: Text.rich(TextSpan(children: [
            TextSpan(text: w.surface, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            if (w.needsReading)
              TextSpan(text: '  ${w.reading}', style: TextStyle(fontSize: 13, color: c.mute)),
          ])),
          subtitle: Text(firstGloss(w), maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right),
        );
      },
    );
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
      return Center(child: Text('Pas de kanji dans cette bulle.', style: TextStyle(color: c.mute)));
    }
    final newWords = <Word>{
      for (final e in byKanji.entries)
        if (!known.contains(e.key) && e.value.found) e.value,
    }.toList();
    return ListView(
      padding: const EdgeInsets.only(top: 10),
      children: [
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
    final c = Cartoon.of(context);
    final items = <(String, String)>[
      for (final w in words)
        if (w.isGrammar) (w.surface, w.grammar.isNotEmpty ? w.grammar : (w.found ? firstGloss(w) : w.pos)),
      for (final w in words)
        for (final a in w.aux) ('${w.surface} → ${a.surface}', a.meaning),
    ];
    if (items.isEmpty) {
      return Center(child: Text('Rien de spécial ici.', style: TextStyle(color: c.mute)));
    }
    return ListView(
      padding: const EdgeInsets.only(top: 6),
      children: [
        for (final (jp, fr) in items)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(jp, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            subtitle: Text(fr),
          ),
      ],
    );
  }
}
