// Onglet Cours, en quatre parties bien séparées, chacune ouverte par une case
// « Premiers pas » qui explique comment elle marche :
//  - Débuter : les trois écritures, les hiragana et katakana (rangée par
//    rangée) ;
//  - Grammaire : unités courtes en 6 paliers, chacun fini par une histoire
//    (sections repliables en touchant leur titre) ;
//  - Kanji : les 80 premiers (ceux de 1re année d'école) en 10 leçons ;
//  - Mini-cours : des points propres au japonais (les compteurs…), hors du
//    parcours, à faire quand on veut.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../course/grammar_units.dart';
import '../course/kanji_lessons.dart';
import '../ui/cartoon.dart';
import '../ui/pressable.dart' show animate;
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

  /// Sections dépliées. Au départ, seulement le palier en cours ; ensuite, ce
  /// que l'utilisateur a laissé ouvert.
  Set<String> get _openSections {
    final saved = widget.data.prefs.openSections;
    if (saved != null) return saved;
    final grammar = widget.data.grammar;
    final current = paliers.where((p) => p.available && !grammar.isPalierDone(p)).firstOrNull;
    return {if (current != null) 'palier${current.number}'};
  }

  void _toggle(String id) {
    final open = {..._openSections};
    if (!open.remove(id)) open.add(id);
    widget.data.prefs.setOpenSections(open);
    setState(() {});
  }

  Widget _section({
    required String id,
    required String title,
    required String count,
    required double progress,
    required Color color,
    required List<Widget> children,
  }) =>
      _Section(title: title, count: count, progress: progress, color: color, open: _openSections.contains(id), onToggle: () => _toggle(id), children: children);

  List<Widget> _grammar() {
    final grammar = widget.data.grammar;
    final later = paliers.where((p) => !p.available).toList();
    return [
      for (final p in paliers.where((p) => p.available))
        () {
          final done = p.units.where((u) => grammar.done.contains(u.number)).length;
          return _section(
            id: 'palier${p.number}',
            title: 'Palier ${p.number} · ${p.title}',
            count: '$done / ${p.units.length} · ${p.level}',
            progress: done / p.units.length,
            color: Pastel.lavender,
            children: [
              for (final u in p.units)
                _Lesson(
                  glyph: '${u.number}',
                  title: u.title,
                  subtitle: '${u.point} · ${u.canDo}',
                  color: Pastel.lavender,
                  done: grammar.done.contains(u.number),
                  locked: !grammar.isUnlocked(u.number),
                  onTap: grammar.isUnlocked(u.number) ? () => _open(GrammarUnitScreen(data: widget.data, unit: u)) : null,
                ),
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
          );
        }(),
      if (later.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: _Lesson(
            glyph: '…',
            title: 'Paliers ${later.first.number} à ${later.last.number} : bientôt',
            subtitle: later.map((p) => p.title).join(' · '),
            color: Pastel.lavender,
            locked: true,
          ),
        ),
    ];
  }

  void _explain(String title, String text) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(text)),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Compris !'))],
      ),
    );
  }

  void _grammarIntro() => _explain(
    'La grammaire, pas à pas',
    'Le parcours compte 48 unités de 5 à 8 minutes, en 6 paliers : de zéro au niveau A2 '
        '(à peu près le JLPT N4). Une unité s’ouvre quand la précédente est finie.\n\n'
        'Chaque unité suit 5 étapes : les mots (touche-les pour les entendre), une petite scène '
        'à écouter, la règle en français simple, des exercices de plus en plus durs, puis le bilan. '
        'Une erreur est expliquée et la question revient à la fin.\n\n'
        'Trois idées à garder en tête :\n'
        '• le verbe va toujours à la fin de la phrase ;\n'
        '• de petites particules (は, を, に…) disent le rôle de chaque mot ;\n'
        '• on commence par la forme polie (です, ます), celle qui marche partout. '
        'La forme familière des mangas arrive au palier 4.\n\n'
        'Chaque palier finit par une histoire écrite avec ce que tu viens d’apprendre. '
        'Les mots des unités rejoignent tes révisions.',
  );

  void _kanjiIntro() => _explain(
    'Les kanji, pas à pas',
    'Un kanji est un signe qui porte un sens : 山 = montagne, 日 = soleil, jour.\n\n'
        'La plupart ont deux sortes de lectures :\n'
        '• la lecture japonaise (kun), souvent quand le kanji est seul : 山 = やま ;\n'
        '• la lecture venue du chinois (on), souvent dans les mots composés : 富士山 = ふじさん.\n\n'
        'On commence par les 80 kanji que les enfants japonais apprennent en 1re année d’école, '
        'en 10 leçons de 8. Chaque leçon montre le kanji, son sens, ses lectures et un mot d’exemple, '
        'puis un petit quiz.\n\n'
        'Un kanji appris s’affiche en kanji dans les histoires (écriture « Mes 漢字 ») : '
        'tes lectures grandissent avec toi.',
  );

  void _miniIntro() => _explain(
    'Les mini-cours',
    'Ce sont des points propres au japonais, qu’on ne trouve pas en français : compter avec '
        'des compteurs, dire l’heure et la date, parler de sa famille, les onomatopées des mangas…\n\n'
        'Ils sont hors du parcours : tu peux les faire quand tu veux, dans l’ordre que tu veux. '
        'Le palier 1 de grammaire suffit pour les suivre. Ils marchent comme une unité : '
        'les mots, une scène, la règle, des exercices.',
  );

  List<Widget> _minis() {
    final grammar = widget.data.grammar;
    return [
      for (final m in miniCourses) ...[
        const SizedBox(height: 12),
        _Lesson(
          glyph: m.title.characters.first,
          title: m.point,
          subtitle: m.canDo,
          color: Pastel.flame,
          done: grammar.done.contains(m.number),
          onTap: () => _open(GrammarUnitScreen(data: widget.data, unit: m)),
        ),
      ],
      const SizedBox(height: 12),
      const _Lesson(glyph: '…', title: 'Bientôt', subtitle: 'L’heure et la date · la famille · les onomatopées des mangas', color: Pastel.flame, locked: true),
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
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Compris !'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final hira = data.hiraganaIntroduced, kata = data.katakanaIntroduced;
    final course = data.course;
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(title: 'Cours', color: Pastel.mint),
        const _Group('Débuter', top: 18),
        _Lesson(glyph: 'あア字', title: 'Premiers pas', subtitle: 'Les trois écritures du japonais, en 1 minute.', color: Pastel.yellow, onTap: _firstSteps),
        const SizedBox(height: 14),
        // Hiragana et katakana : deux carrés alignés (croquis du 22 déc).
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _KanaSquare(
                    glyph: 'あ',
                    title: 'Hiragana',
                    known: hira,
                    total: AppData.hiraganaTotal,
                    color: Pastel.pink,
                    onTap: () => _open(KanaCourseScreen(data: data, katakana: false)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _KanaSquare(
                    glyph: 'ア',
                    title: 'Katakana',
                    known: kata,
                    total: AppData.katakanaTotal,
                    color: Pastel.sky,
                    onTap: () => _open(KanaCourseScreen(data: data, katakana: true)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const _Group('Grammaire'),
        _Lesson(
          glyph: 'は',
          title: 'Premiers pas en grammaire',
          subtitle: 'Comment marchent les unités et les paliers, en 1 minute.',
          color: Pastel.yellow,
          onTap: _grammarIntro,
        ),
        ..._grammar(),
        const _Group('Kanji'),
        _Lesson(glyph: '漢', title: 'Premiers pas en kanji', subtitle: 'Sens, lectures on et kun, en 1 minute.', color: Pastel.yellow, onTap: _kanjiIntro),
        _section(
          id: 'kanji',
          title: 'Premiers kanji',
          count: '${course.learnedKanji.length} / 80',
          progress: course.learnedKanji.length / 80,
          color: Pastel.mint,
          children: [
            for (final (i, lesson) in kanjiLessons.indexed)
              _Lesson(
                glyph: lesson.kanji.first.kanji,
                title: '${i + 1}. ${lesson.title}',
                subtitle: lesson.chars.split('').join(' '),
                color: Pastel.mint,
                done: course.done.contains(i),
                locked: !course.isUnlocked(i),
                onTap: course.isUnlocked(i) ? () => _open(KanjiLessonScreen(data: data, lesson: i)) : null,
              ),
          ],
        ),
        const _Group('Mini-cours'),
        _Lesson(
          glyph: '？',
          title: 'C’est quoi, un mini-cours ?',
          subtitle: 'Des points propres au japonais, à faire quand tu veux.',
          color: Pastel.yellow,
          onTap: _miniIntro,
        ),
        ..._minis(),
      ],
    );
  }
}

/// Titre d'une des quatre parties de l'onglet, bien détaché de la précédente.
class _Group extends StatelessWidget {
  const _Group(this.title, {this.top = 40});

  final String title;
  final double top; // espace au-dessus : grand entre deux parties

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(18, top, 18, 12),
    child: Row(
      children: [
        Text(
          title,
          style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 24, color: Cartoon.of(context).ink),
        ),
        const SizedBox(width: 12),
        Expanded(child: Divider(color: Cartoon.of(context).line.withValues(alpha: 0.35), thickness: 1.5)),
      ],
    ),
  );
}

/// Une carte carrée : le signe en grand, le nom et l'avancée.
class _KanaSquare extends StatelessWidget {
  const _KanaSquare({required this.glyph, required this.title, required this.known, required this.total, required this.color, required this.onTap});

  final String glyph, title;
  final int known, total;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      seed: glyph.hashCode,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.line, width: 1.5),
            ),
            child: Text(
              glyph,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontFamily: japaneseFont, fontSize: 40, height: 1.1, fontWeight: FontWeight.w800, color: Pastel.ink),
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 18, color: c.ink),
            ),
          ),
          Text(
            '$known / $total',
            style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          CartoonProgress(value: known / total, color: color),
        ],
      ),
    );
  }
}

/// Une section repliable : toucher le titre montre ou cache les leçons.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.count,
    required this.progress,
    required this.color,
    required this.open,
    required this.onToggle,
    required this.children,
  });

  final String title, count;
  final double progress;
  final Color color;
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final duration = animate(context) ? const Duration(milliseconds: 220) : Duration.zero;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: Semantics(
            button: true,
            expanded: open,
            child: CartoonBox(
              seed: title.hashCode,
              onTap: onToggle,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 18, color: c.ink),
                        ),
                        Text(
                          count,
                          style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        CartoonProgress(value: progress, color: color),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: duration,
                    child: Icon(Icons.expand_more, color: c.ink, size: 28),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          // Repliée, la section ne construit pas ses leçons.
          child: SizedBox(
            width: double.infinity,
            child: open
                ? Column(
                    children: [for (final child in children) Padding(padding: const EdgeInsets.only(top: 12), child: child)],
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _Lesson extends StatelessWidget {
  const _Lesson({required this.glyph, required this.title, required this.subtitle, required this.color, this.locked = false, this.done = false, this.onTap});

  final String glyph, title, subtitle;
  final Color color;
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
                  Text(
                    title,
                    style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 17, color: locked ? c.mute : c.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                  ),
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
