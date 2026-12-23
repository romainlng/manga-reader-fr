// Cours de kana : les 15 rangées d'une écriture (hiragana ou katakana), puis
// la leçon d'une rangée (chaque kana, sa lecture, un mot d'exemple).
//
// En haut, le Randori sur les kana déjà appris (voir randori.dart). Une rangée
// apprise s'entraîne aussi toute seule, quand on veut. « À ne pas confondre »
// ouvre le face-à-face des kana qui se ressemblent (voir confusions.dart).
//
// Le bouton « Apprendre cette rangée » ajoute la rangée aux révisions (paquet
// FSRS des kana) et lance l'entraînement. Les rangées s'apprennent dans
// l'ordre du paquet : hiragana d'abord, puis katakana.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../confusions.dart';
import '../course/kana_examples.dart';
import '../kana_data.dart';
import '../randori.dart';
import '../review_screen.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import 'duel_screen.dart';
import 'randori_screen.dart';

/// Les rangées d'une écriture, avec leur numéro dans le paquet (0 à 29).
List<(int, List<Kana>)> rowsOf({required bool katakana}) => [
  for (final (i, row) in kanaRows.indexed)
    if (row.first.isKatakana == katakana) (i, row),
];

/// Rangées avec ゛ ou ゜ : les 5 dernières de chaque écriture.
bool _isVoiced(int row) => row % 15 >= 10;

class KanaCourseScreen extends StatefulWidget {
  const KanaCourseScreen({super.key, required this.data, required this.katakana});

  final AppData data;
  final bool katakana;

  @override
  State<KanaCourseScreen> createState() => _KanaCourseScreenState();
}

class _KanaCourseScreenState extends State<KanaCourseScreen> {
  Future<void> _open(int row) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KanaRowScreen(data: widget.data, row: row)));
    if (mounted) setState(() {});
  }

  Future<void> _train() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReviewScreen(deck: widget.data.deck, confusions: widget.data.confusions)));
    if (mounted) setState(() {});
  }

  Future<void> _duel(List<Kana> kana) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => DuelScreen(kana: kana, confusions: widget.data.confusions)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final deck = widget.data.deck;
    final due = widget.data.kanaDue(DateTime.now().toUtc());
    final color = widget.katakana ? Pastel.sky : Pastel.pink;
    final drills = kanaDrills(widget.data, katakana: widget.katakana);
    final duels = duelsFor(widget.data.confusions, [for (final d in drills) if (d case KanaDrill(:final kana)) kana]);
    return Scaffold(
      appBar: AppBar(title: Text(widget.katakana ? 'Katakana' : 'Hiragana')),
      body: Halftone(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Text(
              widget.katakana
                  ? 'Les katakana notent les mêmes sons que les hiragana, en plus anguleux. '
                      'On s’en sert surtout pour les mots venus d’autres langues : '
                      'テレビ (terebi), la télé.'
                  : 'Les hiragana sont la base : un signe = un son. Apprends une rangée, '
                      'puis entraîne-toi jusqu’à la reconnaître sans hésiter.',
              style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            RandoriButton(drills, confusions: widget.data.confusions),
            if (due > 0) ...[
              const SizedBox(height: 12),
              CartoonButton(label: 'Réviser mes kana ($due)', icon: Icons.replay, color: color, onPressed: _train),
            ],
            if (duels.isNotEmpty) ...[
              const SectionTitle('À ne pas confondre'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final duel in duels) _DuelTile(chars: duel.map((k) => k.char).join(' '), onTap: () => _duel(duel)),
                ],
              ),
              const SectionTitle('Les rangées'),
            ] else
              const SizedBox(height: 8),
            for (final (i, row) in rowsOf(katakana: widget.katakana)) ...[
              if (_isVoiced(i) && !_isVoiced(i - 1)) const SectionTitle('Avec ゛ et ゜'),
              const SizedBox(height: 10),
              _RowTile(
                chars: row.map((k) => k.char).join(' '),
                romaji: row.map((k) => k.romaji.first).join(' '),
                color: color,
                learned: i < deck.rowsIntroduced,
                next: i == deck.rowsIntroduced,
                onTap: () => _open(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Des kana qui se ressemblent : ouvre leur face-à-face.
class _DuelTile extends StatelessWidget {
  const _DuelTile({required this.chars, required this.onTap});

  final String chars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CartoonBox(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: Text(
      chars,
      style: TextStyle(fontFamily: japaneseFont, fontSize: 24, fontWeight: FontWeight.w800, color: Cartoon.of(context).ink),
    ),
  );
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.chars, required this.romaji, required this.color, required this.learned, required this.next, required this.onTap});

  final String chars, romaji;
  final Color color;
  final bool learned, next;
  final VoidCallback onTap;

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
                Text(chars, style: TextStyle(fontFamily: japaneseFont, fontSize: 24, fontWeight: FontWeight.w800, color: c.ink)),
                Text(romaji, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (learned)
            _Chip('Appris', color)
          else if (next)
            const _Chip('À apprendre', Pastel.yellow)
          else
            Icon(Icons.chevron_right, color: c.mute),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.line, width: 1.3)),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Pastel.ink)),
    );
  }
}

// ------------------------------------------------------------------ une rangée

class KanaRowScreen extends StatelessWidget {
  const KanaRowScreen({super.key, required this.data, required this.row});

  final AppData data;
  final int row; // numéro dans le paquet (0 à 29)

  Future<void> _learn(BuildContext context) async {
    data.deck.introduceNextRow(DateTime.now().toUtc());
    await saveDeck(data.deck);
    if (!context.mounted) return;
    await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => ReviewScreen(deck: data.deck, confusions: data.confusions)));
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final kana = kanaRows[row];
    final introduced = data.deck.rowsIntroduced;
    final learned = row < introduced, next = row == introduced;
    final color = kana.first.isKatakana ? Pastel.sky : Pastel.pink;
    final voiced = _isVoiced(row);
    final Widget action;
    if (learned) {
      action = RandoriButton(rowDrills(row), confusions: data.confusions, label: 'S’entraîner sur cette rangée');
    } else if (next) {
      action = CartoonButton(label: 'Apprendre cette rangée', icon: Icons.school_outlined, onPressed: () => _learn(context));
    } else {
      final first = kanaRows[introduced].first.char;
      action = Text(
        'Apprends d’abord la rangée $first : les rangées se suivent dans l’ordre.',
        textAlign: TextAlign.center,
        style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Rangée ${kana.first.char}')),
      body: Halftone(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  children: [
                    if (voiced)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          kana.first.romaji.first.startsWith('p')
                              ? 'Le petit rond ゜ transforme le son h en p : は (ha) → ぱ (pa).'
                              : 'Les deux petits traits ゛ rendent le son plus doux : '
                                  'k → g, s → z, t → d, h → b. か (ka) → が (ga).',
                          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                        ),
                      ),
                    for (final k in kana) ...[
                      _KanaCard(kana: k, color: color),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 16), child: action),
            ],
          ),
        ),
      ),
    );
  }
}

class _KanaCard extends StatelessWidget {
  const _KanaCard({required this.kana, required this.color});

  final Kana kana;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final example = kanaExamples[kana.char];
    return CartoonBox(
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line, width: 1.5)),
            child: Text(kana.char, style: const TextStyle(fontFamily: japaneseFont, fontSize: 40, fontWeight: FontWeight.w800, color: Pastel.ink)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kana.romaji.first, style: TextStyle(fontFamily: titleFont, fontSize: 24, fontWeight: FontWeight.w800, color: c.ink)),
                if (example != null) ...[
                  Text(example.$1, style: TextStyle(fontFamily: japaneseFont, fontSize: 18, fontWeight: FontWeight.w700, color: c.ink)),
                  Text(example.$2, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
