// La fiche d'un kanji de ta collection : sens, lectures, comment l'utiliser,
// et tes cartes qui le contiennent.
//
// Pour les 80 kanji du cours, le mode d'emploi est écrit à la main
// (course/kanji_notes.dart). Pour les autres (il y en a plus de 2 000), il est
// déduit de tes propres mots, et les sens viennent du dictionnaire.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/kanji_notes.dart';
import '../local/local_engine.dart';
import '../progress.dart';
import '../reading.dart';
import '../speech.dart';
import '../ui/cartoon.dart';
import '../ui/kanji_stamp.dart';
import '../vocab_deck.dart';
import 'collection_screen.dart';

/// Ce que montre un mot sur l'emploi d'un kanji. Règle générale du japonais,
/// avec des exceptions : seul ou suivi de kana, un kanji se lit plutôt à la
/// japonaise (kun) ; collé à un autre kanji, plutôt à la chinoise (on).
String usageFromWord(String kanji, VocabWord w) {
  final i = w.word.indexOf(kanji);
  final before = i > 0 && isKanji(w.word[i - 1]);
  final after = i + 1 < w.word.length && isKanji(w.word[i + 1]);
  if (before || after) {
    return 'Dans ${w.word} (${w.reading}), il est collé à un autre kanji. Dans ce cas, un kanji prend '
        'souvent sa lecture venue du chinois (on), mais pas toujours : retiens la lecture du mot entier.';
  }
  if (w.word == kanji) {
    return 'Dans ta collection, ${w.word} est un mot à lui tout seul : ${w.reading}. C’est en général '
        'la lecture japonaise (kun).';
  }
  return 'Dans ${w.word} (${w.reading}), il est écrit avec des kana : c’est en général la lecture '
      'japonaise (kun). Les kana autour servent à former le mot et à le conjuguer.';
}

class KanjiScreen extends StatefulWidget {
  const KanjiScreen({super.key, required this.data, required this.kanji});

  final AppData data;
  final String kanji;

  @override
  State<KanjiScreen> createState() => _KanjiScreenState();
}

class _KanjiScreenState extends State<KanjiScreen> {
  /// Le kanji vu comme un mot du dictionnaire (hors cours). null : absent, ou
  /// dictionnaire pas encore téléchargé.
  DictEntry? _entry;

  @override
  void initState() {
    super.initState();
    if (courseKanji[widget.kanji] == null) _lookup();
  }

  Future<void> _lookup() async {
    try {
      final reading = await LocalEngine.instance.analyze(widget.kanji);
      final entry = reading.words.firstOrNull?.entries.firstOrNull;
      if (mounted && entry != null) setState(() => _entry = entry);
    } catch (e) {
      debugPrint('Kanji sans dictionnaire : $e'); // la fiche garde tes mots
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data, k = widget.kanji;
    final info = courseKanji[k];
    final note = kanjiNotes[k];
    final entry = _entry;
    final words = data.wordsWith(k);
    final now = DateTime.now();
    final label = TextStyle(color: c.mute, fontWeight: FontWeight.w700, fontSize: 13);
    final jp = TextStyle(fontFamily: japaneseFont, fontSize: 20, fontWeight: FontWeight.w700, color: c.ink);
    final body = TextStyle(color: c.ink, fontSize: 16, height: 1.45);
    final meaning = info?.meaning ?? entry?.senses.firstOrNull?.glosses.take(3).join(', ');

    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                title: 'Kanji',
                color: Pastel.mint,
                leading: [
                  SquareIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
                actions: [
                  if (info != null || entry != null || words.isNotEmpty)
                    SquareIconButton(
                      icon: Icons.volume_up_outlined,
                      tooltip: 'Écouter',
                      onPressed: () => speech.say(info?.exampleReading ?? entry?.kana.first ?? words.first.reading),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Center(child: SizedBox.square(dimension: 190, child: KanjiStamp(k, delay: 0))),
              if (meaning != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Text(
                    meaning,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: titleFont, fontSize: 24, fontWeight: FontWeight.w800, color: c.ink),
                  ),
                ),
              if (entry?.lang == 'en')
                Text(
                  '(sens en anglais)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.mute),
                ),
              const SizedBox(height: 18),
              if (info != null || entry != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: CartoonBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (info != null) ...[
                          if (info.kun.isNotEmpty) ...[
                            Text('Lecture japonaise (kun)', style: label),
                            Text(info.kun, style: jp),
                          ],
                          if (info.kun.isNotEmpty && info.on.isNotEmpty) const SizedBox(height: 8),
                          if (info.on.isNotEmpty) ...[
                            Text('Lecture venue du chinois (on)', style: label),
                            Text(info.on, style: jp),
                          ],
                        ] else ...[
                          Text('Lu tout seul', style: label),
                          Text(entry!.kana.take(3).join('、'), style: jp),
                        ],
                      ],
                    ),
                  ),
                ),
              if (note != null || words.isNotEmpty) ...[
                const SectionTitle('Comment l’utiliser'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: CartoonBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(note?.usage ?? usageFromWord(k, words.first), style: body),
                        if (note != null && info != null)
                          for (final (word, reading, fr) in [
                            (info.example, info.exampleReading, info.exampleMeaning),
                            ...note.words,
                          ]) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                Text(word, style: jp),
                                Text(
                                  reading,
                                  style: TextStyle(fontFamily: japaneseFont, color: c.mute),
                                ),
                                Text(fr, style: body),
                              ],
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
              ],
              if (words.isNotEmpty) ...[
                const SectionTitle('Tes cartes avec ce kanji'),
                for (final w in words)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    child: WordRow(w, note: nextReview(data, w, now), onTap: () => _openWord(w)),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openWord(VocabWord w) async {
    final kanji = await showWordCard(context, widget.data, w);
    if (!mounted) return;
    setState(() {});
    if (kanji != null && kanji != widget.kanji) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KanjiScreen(data: widget.data, kanji: kanji),
        ),
      );
      if (mounted) setState(() {});
    }
  }
}
