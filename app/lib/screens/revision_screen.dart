// Onglet Révision : la série de jours (flamme dessinée ; toucher l'agenda ouvre
// l'historique par mois), les cartes du jour (une case pour les kanji trouvés en
// lisant, une pour les cours) et ta collection (voir collection_screen.dart).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../progress.dart';
import '../randori.dart';
import '../review_screen.dart';
import '../ui/cartoon.dart';
import '../ui/blob_ring.dart';
import '../ui/drawings.dart';
import '../ui/kanji_stamp.dart';
import '../vocab_screen.dart';
import 'collection_screen.dart';
import 'history_screen.dart';
import 'kanji_screen.dart';
import 'randori_screen.dart';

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

  /// Case « Cours » : les mots des leçons, puis les kana.
  void _startCourse() {
    final data = widget.data;
    final now = DateTime.now().toUtc();
    Widget kana(BuildContext _) => ReviewScreen(deck: data.deck, confusions: data.confusions);
    if (data.vocab.dueNow(now, fromCourse: true).isEmpty) {
      _push(Builder(builder: kana));
      return;
    }
    final more = data.kanaDue(now) > 0;
    _push(
      VocabScreen(
        vocab: data.vocab,
        fromCourse: true,
        nextLabel: more ? 'Continuer avec les kana' : null,
        next: more ? kana : null,
      ),
    );
  }

  /// Case « Kanji » : les mots trouvés en lisant.
  void _startReading() => _push(VocabScreen(vocab: widget.data.vocab, fromCourse: false));

  void _openCollection({bool words = false}) => _push(CollectionScreen(data: widget.data, words: words));

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final now = DateTime.now();
    final reading = data.readingCards(now), course = data.courseCards(now);
    final recent = data.recentKanji.take(8).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Révision',
          color: Pastel.pink,
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: _StreakCard(
            days: data.days,
            byDay: data.reviewsByDay,
            streak: data.streak(now),
            record: data.record,
            now: now,
            onTap: () => _push(HistoryScreen(byDay: data.reviewsByDay, now: now)),
          ),
        ),
        const SectionTitle('Cartes du jour'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _DueCard(
                    title: 'Kanji',
                    detail: 'trouvés en lisant',
                    cards: reading,
                    color: Pastel.pink,
                    empty: data.vocab.words.values.any((w) => !w.fromCourse)
                        ? null
                        : 'Ajoute des mots en lisant un manga',
                    onStart: _startReading,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DueCard(
                    title: 'Cours',
                    detail: 'kana et kanji de base',
                    cards: course,
                    color: Pastel.mint,
                    empty: data.deck.cards.isNotEmpty || data.vocab.words.values.any((w) => w.fromCourse)
                        ? null
                        : 'Commence une leçon dans l’onglet Cours',
                    onStart: _startCourse,
                  ),
                ),
              ],
            ),
          ),
        ),
        SectionTitle(
          'Ma collection',
          trailing: TextButton(onPressed: _openCollection, child: const Text('Tout voir →')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: CartoonBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (recent.isEmpty)
                  Text(
                    'Tes kanji arrivent ici : termine une leçon, ou touche une bulle en lisant puis « Ajouter ».',
                    style: TextStyle(color: c.mute),
                  )
                else
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final k in recent)
                        KanjiStamp(
                          k,
                          onTap: () => _push(KanjiScreen(data: data, kanji: k)),
                        ),
                    ],
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Count(data.knownKanjiSet.length, 'kanji connus', Pastel.mint, onTap: _openCollection),
                    const SizedBox(width: 8),
                    _Count(data.vocab.words.length, 'mots', Pastel.pink, onTap: () => _openCollection(words: true)),
                    const SizedBox(width: 8),
                    _Count(data.deck.cards.length, 'kana', Pastel.sky),
                  ],
                ),
                const SizedBox(height: 14),
                RandoriButton(kanjiDrills(data)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.days,
    required this.byDay,
    required this.streak,
    required this.record,
    required this.now,
    required this.onTap,
  });

  final Set<DateTime> days;
  final Map<DateTime, int> byDay;
  final VoidCallback onTap;
  final int streak, record;
  final DateTime now;

  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final week = weekStatus(days, now);
    final today = localDay(now);
    // Même couleur que dans l'historique : plus vive si la journée est chargée.
    int level(int i) => intensity(byDay[DateTime(today.year, today.month, today.day - today.weekday + 1 + i)] ?? 0);
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onTap,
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
              Tooltip(message: 'Historique', child: Icon(Icons.calendar_month_outlined, color: c.mute)),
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
                        color: week[i] == true ? intensityColors[level(i)] : c.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.line, width: 1.3, style: week[i] == null ? BorderStyle.none : BorderStyle.solid),
                      ),
                      child: week[i] == true
                          ? const Icon(Icons.check, size: 18, color: Pastel.ink)
                          : week[i] == null
                              ? Icon(Icons.circle, size: 6, color: c.mute.withValues(alpha: 0.4))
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

/// Une case des cartes du jour : l'avancée, ce qu'elle contient et le bouton.
class _DueCard extends StatelessWidget {
  const _DueCard({
    required this.title,
    required this.detail,
    required this.cards,
    required this.color,
    required this.empty,
    required this.onStart,
  });

  final String title, detail;
  final ({int due, int done}) cards;
  final Color color;
  final String? empty; // aucune carte pour l'instant : comment en avoir
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final (:due, :done) = cards;
    return CartoonBox(
      seed: title.hashCode,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 19, color: c.ink),
          ),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.mute, fontSize: 12.5, height: 1.2, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          const Spacer(),
          if (empty == null)
            BlobRing(done: done, total: due + done, color: color)
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                empty!,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.ink, height: 1.35),
              ),
            ),
          const Spacer(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: CartoonButton(
              label: due > 0 ? 'Réviser · $due' : (empty == null ? 'Tout est fait' : 'Rien à revoir'),
              onPressed: due > 0 ? onStart : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.color, {this.onTap});

  final VoidCallback? onTap;
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Pastel.ink, width: 1.3),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          enableFeedback: false,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontFamily: titleFont,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: Pastel.ink,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(color: Pastel.ink, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
