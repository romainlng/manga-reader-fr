// Onglet Cours : les premiers pas (les trois écritures), les leçons de
// hiragana et de katakana (rangée par rangée), la grammaire (unités courtes
// en 6 paliers, chacun fini par une histoire) et les 80 premiers kanji (ceux
// de 1re année d'école) en 10 leçons.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/grammar_units.dart';
import '../course/kanji_lessons.dart';
import '../ui/cartoon.dart';
import 'catalog_screen.dart' show loadCatalog;
import 'grammar_unit_screen.dart';
import 'kana_course_screen.dart';
import 'kanji_lesson_screen.dart';
import 'story_screen.dart';

class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key, required this.data});

  final AppData data;

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {}); // avancée mise à jour
  }

  Future<void> _openStory(String id) async {
    final catalog = await loadCatalog();
    final entry = catalog.stories.where((s) => s.id == id).firstOrNull;
    if (entry == null || !mounted) return;
    await _open(StoryScreen(data: widget.data, entry: entry));
  }

  List<Widget> _grammar() {
    final grammar = widget.data.grammar;
    final mute = TextStyle(color: Cartoon.of(context).mute, fontWeight: FontWeight.w800);
    final ready = paliers.where((p) => p.available).toList();
    final later = paliers.where((p) => !p.available).toList();
    return [
      for (final p in ready) ...[
        SectionTitle(
          'Palier ${p.number} · ${p.title}',
          trailing: Text('${p.units.where((u) => grammar.done.contains(u.number)).length} / ${p.units.length} · ${p.level}', style: mute),
        ),
        for (final u in p.units) ...[
          _Lesson(
            glyph: '${u.number}',
            title: u.title,
            subtitle: '${u.point} · ${u.canDo}',
            color: Pastel.lavender,
            done: grammar.done.contains(u.number),
            locked: !grammar.isUnlocked(u.number),
            onTap: grammar.isUnlocked(u.number) ? () => _open(GrammarUnitScreen(data: widget.data, unit: u)) : null,
          ),
          const SizedBox(height: 12),
        ],
        if (p.storyId != null)
          _Lesson(
            glyph: '読',
            title: 'Histoire du palier ${p.number}',
            subtitle: grammar.isPalierDone(p) ? 'Tout ce qu’il faut pour la lire, tu l’as appris.' : 'Après les ${p.units.length} unités.',
            color: Pastel.yellow,
            locked: !grammar.isPalierDone(p),
            onTap: grammar.isPalierDone(p) ? () => _openStory(p.storyId!) : null,
          ),
      ],
      if (later.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Lesson(
          glyph: '…',
          title: 'Paliers ${later.first.number} à ${later.last.number} : bientôt',
          subtitle: later.map((p) => p.title).join(' · '),
          color: Pastel.lavender,
          locked: true,
        ),
      ],
    ];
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
    final course = data.course;
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Cours',
          color: Pastel.mint,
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
          subtitle: '$hira / ${AppData.hiraganaTotal} · 15 rangées',
          color: Pastel.pink,
          progress: hira / AppData.hiraganaTotal,
          onTap: () => _open(KanaCourseScreen(data: data, katakana: false)),
        ),
        const SizedBox(height: 12),
        _Lesson(
          glyph: 'ア',
          title: 'Katakana',
          subtitle: kata == 0 ? 'Après les hiragana · 15 rangées' : '$kata / ${AppData.katakanaTotal} · 15 rangées',
          color: Pastel.sky,
          progress: kata / AppData.katakanaTotal,
          onTap: () => _open(KanaCourseScreen(data: data, katakana: true)),
        ),
        ..._grammar(),
        SectionTitle(
          'Premiers kanji',
          trailing: Text(
            '${course.learnedKanji.length} / 80',
            style: TextStyle(color: c.mute, fontWeight: FontWeight.w800),
          ),
        ),
        for (final (i, lesson) in kanjiLessons.indexed) ...[
          _Lesson(
            glyph: lesson.kanji.first.kanji,
            title: '${i + 1}. ${lesson.title}',
            subtitle: lesson.chars.split('').join(' '),
            color: Pastel.mint,
            done: course.done.contains(i),
            locked: !course.isUnlocked(i),
            onTap: course.isUnlocked(i) ? () => _open(KanjiLessonScreen(data: data, lesson: i)) : null,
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
    this.done = false,
    this.onTap,
  });

  final String glyph, title, subtitle;
  final Color color;
  final double? progress;
  final bool locked; // pas encore disponible : contour pointillé
  final bool done; // leçon terminée : coche verte
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: CartoonBox(
        dashed: locked,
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
                border: Border.all(color: c.line, width: 1.5),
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
                  Text(title, style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 17, color: locked ? c.mute : c.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
                  if (progress != null) ...[
                    const SizedBox(height: 8),
                    CartoonProgress(value: progress!, color: color),
                  ],
                ],
              ),
            ),
            if (locked)
              Icon(Icons.lock_outline, color: c.mute)
            else if (done)
              const Icon(Icons.check_circle, color: Pastel.knownLine)
            else if (onTap != null)
              const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
