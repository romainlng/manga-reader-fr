// Onglet Cours : les premiers pas (les trois écritures), les hiragana, les
// katakana, et bientôt les premiers kanji (leçons de 1re année d'école).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../review_screen.dart';
import '../ui/cartoon.dart';
import 'app_settings_screen.dart';

class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key, required this.data});

  final AppData data;

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

/// Les 4 leçons de kanji prévues (pas encore disponibles).
const kanjiLessons = [
  ('Les nombres', '一二三四五'),
  ('Le soleil et la nature', '日月火水木'),
  ('Les gens et le corps', '人口目耳手'),
  ('Grand, petit, haut, bas', '大小上下中'),
];

class _CourseScreenState extends State<CourseScreen> {
  Future<void> _train() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReviewScreen(deck: widget.data.deck),
    ));
    if (mounted) setState(() {});
  }

  void _firstSteps() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Trois écritures'),
        content: const SingleChildScrollView(
          child: Text(
            'Le japonais mélange trois écritures dans la même phrase :\n\n'
            '• Hiragana (ひらがな) : 46 signes ronds, un par son. Pour la grammaire '
            'et les terminaisons : たべ「ます」.\n\n'
            '• Katakana (カタカナ) : les mêmes sons, en anguleux. Pour les mots '
            'étrangers : パン (pain).\n\n'
            '• Kanji (漢字) : des signes venus de Chine, chacun porte un sens. '
            '山 = montagne, 日 = soleil, jour.\n\n'
            'Dans un manga, les petites lettres au-dessus des kanji (furigana) '
            'donnent leur lecture en hiragana. Commence par les hiragana : '
            'ils débloquent tout le reste.',
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Compris !')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final hira = data.hiraganaIntroduced, kata = data.katakanaIntroduced;
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Cours',
          color: Pastel.lavender,
          actions: [
            SquareIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Réglages',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AppSettingsScreen(data: data)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _Lesson(
          glyph: 'あア字',
          title: 'Premiers pas',
          subtitle: 'Les trois écritures du japonais, en 1 minute.',
          color: Pastel.yellow,
          onTap: _firstSteps,
        ),
        const SectionTitle('Les kana'),
        _Lesson(
          glyph: 'あ',
          title: 'Hiragana',
          subtitle: '$hira / ${AppData.hiraganaTotal} · une rangée de plus chaque jour',
          color: Pastel.pink,
          progress: hira / AppData.hiraganaTotal,
          onTap: _train,
        ),
        const SizedBox(height: 12),
        _Lesson(
          glyph: 'ア',
          title: 'Katakana',
          subtitle: kata == 0
              ? 'S’ouvre après les hiragana.'
              : '$kata / ${AppData.katakanaTotal}',
          color: Pastel.sky,
          progress: kata == 0 ? null : kata / AppData.katakanaTotal,
          locked: kata == 0,
          onTap: kata == 0 ? null : _train,
        ),
        SectionTitle(
          'Premiers kanji',
          trailing: Text('Bientôt', style: TextStyle(color: c.mute, fontWeight: FontWeight.w800)),
        ),
        for (final (i, (title, kanji)) in kanjiLessons.indexed) ...[
          _Lesson(
            glyph: kanji.substring(0, 1),
            title: '${i + 1}. $title',
            subtitle: kanji.split('').join(' '),
            color: Pastel.mint,
            locked: true,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _Lesson extends StatelessWidget {
  const _Lesson({
    required this.glyph,
    required this.title,
    required this.subtitle,
    required this.color,
    this.progress,
    this.locked = false,
    this.onTap,
  });

  final String glyph, title, subtitle;
  final Color color;
  final double? progress;
  final bool locked; // pas encore disponible : contour pointillé, pas d'ombre
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: CartoonBox(
        dashed: locked,
        shadow: locked ? 0 : 4,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: locked ? c.soft : color,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line, width: 2.5),
              ),
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    glyph,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: locked ? c.mute : Pastel.ink),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontFamily: titleFont, fontSize: 17, color: locked ? c.mute : c.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
                  if (progress != null) ...[
                    const SizedBox(height: 8),
                    CartoonProgress(value: progress!, color: color),
                  ],
                ],
              ),
            ),
            if (locked) Icon(Icons.lock_outline, color: c.mute) else if (onTap != null) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
