// Ma collection : tous tes kanji (toucher = leur fiche) et tous tes mots
// (toucher = leur carte).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/kanji_lessons.dart';
import '../progress.dart' show kanjiIn;
import '../randori.dart';
import '../speech.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../ui/kanji_stamp.dart';
import '../vocab_deck.dart';
import 'kanji_screen.dart';
import 'randori_screen.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, required this.data, this.words = false});

  final AppData data;
  final bool words; // ouvrir sur les mots plutôt que sur les kanji

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late bool _words = widget.words;

  Future<void> _openKanji(String kanji) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanjiScreen(data: widget.data, kanji: kanji),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openWord(VocabWord w) async {
    final kanji = await showWordCard(context, widget.data, w);
    if (!mounted) return;
    setState(() {}); // le mot a pu être retiré
    if (kanji != null) await _openKanji(kanji);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final kanji = widget.data.recentKanji;
    final words = widget.data.vocab.words.values.toList().reversed.toList();
    final empty = _words ? words.isEmpty : kanji.isEmpty;
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: ScreenHeader(
                  title: 'Ma collection',
                  color: Pastel.mint,
                  leading: [
                    SquareIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Retour',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterPill(
                        label: 'Kanji · ${kanji.length}',
                        selected: !_words,
                        color: Pastel.mint,
                        onTap: () => setState(() => _words = false),
                      ),
                      FilterPill(
                        label: 'Mots · ${words.length}',
                        selected: _words,
                        onTap: () => setState(() => _words = true),
                      ),
                    ],
                  ),
                ),
              ),
              if (!empty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  sliver: SliverToBoxAdapter(
                    child: RandoriButton(_words ? wordDrills(widget.data) : kanjiDrills(widget.data)),
                  ),
                ),
              if (empty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  sliver: SliverToBoxAdapter(
                    child: CartoonBox(
                      child: Text(
                        'Rien ici pour l’instant. Termine une leçon dans l’onglet Cours, ou touche '
                        'une bulle en lisant puis « Ajouter ».',
                        style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
                      ),
                    ),
                  ),
                )
              else if (_words)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                  sliver: SliverList.separated(
                    itemCount: words.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => WordRow(words[i], onTap: () => _openWord(words[i])),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 104,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      childAspectRatio: 0.84 / MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
                    ),
                    itemCount: kanji.length,
                    itemBuilder: (_, i) => KanjiStamp(
                      kanji[i],
                      caption:
                          courseKanji[kanji[i]]?.meaning.split(' ;').first ??
                          widget.data.wordsWith(kanji[i]).first.word,
                      onTap: () => _openKanji(kanji[i]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les 80 kanji du cours, par caractère.
final Map<String, KanjiInfo> courseKanji = {
  for (final l in kanjiLessons)
    for (final k in l.kanji) k.kanji: k,
};

/// « à revoir maintenant », « dans 3 jours »… : la prochaine révision d'un mot.
String nextReview(AppData data, VocabWord w, DateTime now) {
  final due = data.vocab.cards[w.id]!.due.toLocal();
  if (!due.isAfter(now)) return 'à revoir';
  final days = DateTime(due.year, due.month, due.day).difference(DateTime(now.year, now.month, now.day)).inHours / 24;
  return switch (days.round()) {
    0 => 'aujourd’hui',
    1 => 'demain',
    < 60 => 'dans ${days.round()} jours',
    _ => 'dans ${(days / 30).round()} mois',
  };
}

/// Une ligne de la liste des mots.
class WordRow extends StatelessWidget {
  const WordRow(this.word, {super.key, required this.onTap, this.note});

  final VocabWord word;
  final VoidCallback onTap;
  final String? note; // à droite (la prochaine révision)

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      word.word,
                      style: TextStyle(
                        fontFamily: japaneseFont,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    if (word.reading != word.word)
                      Text(
                        word.reading,
                        style: TextStyle(fontFamily: japaneseFont, color: c.mute),
                      ),
                  ],
                ),
                if (word.meanings.isNotEmpty)
                  Text(
                    word.meanings.first,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          if (note != null) ...[
            const SizedBox(width: 10),
            Text(
              note!,
              style: TextStyle(color: c.mute, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

/// La carte d'un mot : lecture, sens, phrase où tu l'as trouvé, prochaine
/// révision. Renvoie le kanji touché, s'il y en a un.
Future<String?> showWordCard(BuildContext context, AppData data, VocabWord w) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) {
    final c = Cartoon.of(context);
    final kanji = kanjiIn(w.word);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (w.reading != w.word)
                      Text(
                        w.reading,
                        style: TextStyle(fontFamily: japaneseFont, fontSize: 16, color: c.mute),
                      ),
                    Text(
                      w.word,
                      style: TextStyle(
                        fontFamily: japaneseFont,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
              SquareIconButton(
                icon: Icons.volume_up_outlined,
                tooltip: 'Écouter',
                onPressed: () => speech.say(w.reading),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final (i, m) in w.meanings.take(4).indexed)
            Text('${i + 1}. $m', style: TextStyle(fontSize: 16, height: 1.4, color: c.ink)),
          if (w.lang == 'en')
            Text('Sens en anglais : pas encore de traduction française.', style: TextStyle(color: c.mute)),
          if (w.sentence.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Trouvé dans',
              style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
            ),
            Text(
              '« ${w.sentence} »',
              style: TextStyle(fontFamily: japaneseFont, fontSize: 17, color: c.ink),
            ),
          ],
          if (kanji.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Ses kanji',
              style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final k in kanji)
                  SizedBox.square(dimension: 72, child: KanjiStamp(k, onTap: () => Navigator.pop(context, k))),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Prochaine révision : ${nextReview(data, w, DateTime.now())}',
                  style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('Retirer'),
                onPressed: () {
                  data.vocab.remove(w.id);
                  saveVocab(data.vocab);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ],
      ),
    );
  },
);
