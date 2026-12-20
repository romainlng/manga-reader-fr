// Onglet Révision : la série de jours (flamme dessinée), les cartes du jour (mots puis kana)
// et ta collection (kanji connus, mots, kana).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../progress.dart';
import '../review_screen.dart';
import '../ui/cartoon.dart';
import '../ui/drawings.dart';
import '../vocab_screen.dart';
import 'app_settings_screen.dart';

class RevisionScreen extends StatefulWidget {
  const RevisionScreen({super.key, required this.data});

  final AppData data;

  @override
  State<RevisionScreen> createState() => _RevisionScreenState();
}

class _RevisionScreenState extends State<RevisionScreen> {
  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {}); // compteurs et série à jour
  }

  /// Les mots d'abord (ils viennent de tes mangas), puis les kana.
  void _start() {
    final now = DateTime.now().toUtc();
    if (widget.data.wordsDue(now) > 0) {
      _push(VocabScreen(vocab: widget.data.vocab));
    } else {
      _push(ReviewScreen(deck: widget.data.deck));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final now = DateTime.now();
    final nowUtc = now.toUtc();
    final words = data.wordsDue(nowUtc), kana = data.kanaDue(nowUtc);
    final due = words + kana;
    final done = data.doneToday(now);
    final recent = data.vocab.words.values.toList().reversed.take(8).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Révision',
          color: Pastel.pink,
          actions: [
            SquareIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Réglages',
              onPressed: () => _push(AppSettingsScreen(data: data)),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: _StreakCard(days: data.days, streak: data.streak(now), record: data.record, now: now),
        ),
        const SectionTitle('Cartes du jour'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: CartoonBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Ring(done: done, total: done + due),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            due == 0 ? 'Tout est fait !' : '$due carte${due > 1 ? 's' : ''} à revoir',
                            style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 18, color: c.ink),
                          ),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            _Pill('Mots · $words', Pastel.pink),
                            _Pill('Kana · $kana', Pastel.sky),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CartoonButton(
                  label: due == 0 ? 'Revoir les kana' : "C'est parti ! $due carte${due > 1 ? 's' : ''}",
                  icon: Icons.play_arrow_rounded,
                  color: due == 0 ? Pastel.sky : Pastel.yellow,
                  onPressed: _start,
                ),
              ],
            ),
          ),
        ),
        SectionTitle(
          'Ma collection',
          trailing: TextButton(
            onPressed: () => _push(VocabScreen(vocab: data.vocab)),
            child: const Text('Tout voir →'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: CartoonBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (recent.isEmpty)
                  Text(
                    'Touche une bulle en lisant, puis « Ajouter » : tes mots arrivent ici.',
                    style: TextStyle(color: c.mute),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in recent)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: c.soft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: c.line, width: 1.3),
                          ),
                          child: Text(w.word, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.ink)),
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Count(data.knownKanjiSet.length, 'kanji connus', Pastel.mint),
                    const SizedBox(width: 8),
                    _Count(data.vocab.words.length, 'mots', Pastel.pink),
                    const SizedBox(width: 8),
                    _Count(data.deck.cards.length, 'kana', Pastel.sky),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.days, required this.streak, required this.record, required this.now});

  final Set<DateTime> days;
  final int streak, record;
  final DateTime now;

  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final week = weekStatus(days, now);
    final c = Cartoon.of(context);
    return CartoonBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FlameIcon(size: 46, lit: streak > 0),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak jour${streak > 1 ? 's' : ''}',
                      style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 26, color: c.ink),
                    ),
                    Text(
                      streak == 0 ? 'Une carte aujourd’hui pour lancer ta série !' : 'd’affilée · record $record',
                      style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: week[i] == true ? Pastel.flame : c.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.line, width: 1.3, style: week[i] == null ? BorderStyle.none : BorderStyle.solid),
                      ),
                      child: week[i] == true
                          ? const Icon(Icons.check, size: 18, color: Pastel.ink)
                          : week[i] == null
                              ? const Icon(Icons.circle, size: 6, color: Colors.black26)
                              : null,
                    ),
                    const SizedBox(height: 4),
                    Text(_letters[i], style: TextStyle(color: c.mute, fontWeight: FontWeight.w800, fontSize: 12)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Anneau de progression : cartes faites / cartes du jour.
class _Ring extends StatelessWidget {
  const _Ring({required this.done, required this.total});

  final int done, total;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return SizedBox(
      width: 74,
      height: 74,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: total == 0 ? 1 : done / total,
            strokeWidth: 9,
            color: Pastel.mint,
            backgroundColor: c.soft,
          ),
          Center(
            child: Text(
              total == 0 ? '✓' : '$done/$total',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Pastel.ink, width: 1.3),
      ),
      child: Text(text, style: const TextStyle(color: Pastel.ink, fontWeight: FontWeight.w800, fontSize: 13)),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.color);

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Pastel.ink, width: 1.3),
        ),
        child: Column(
          children: [
            Text('$value', style: const TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 20, color: Pastel.ink)),
            Text(label, style: const TextStyle(color: Pastel.ink, fontWeight: FontWeight.w700, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
