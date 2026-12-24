// Le mini tutoriel de la première ouverture : 4 pages d'une phrase ou deux,
// une par chose à savoir faire. « Passer » à tout moment ; on le revoit depuis
// les Réglages.

import 'package:material_ui/material_ui.dart';

import '../ui/blob_ring.dart' show blobPath;
import '../ui/cartoon.dart';
import '../ui/logo.dart';
import '../ui/pressable.dart' show animate;
import '../ui/tab_icons.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _Step {
  const _Step(this.color, this.title, this.text, this.icon);

  final Color color;
  final String title, text;
  final TabIcon? icon; // null : le logo de Yonde
}

const _steps = [
  _Step(
    Pastel.sky,
    'Bienvenue dans Yonde',
    'Yonde, 読んで, veut dire « lis ! ». Ici, tu apprends le japonais pour lire des mangas.',
    null,
  ),
  _Step(
    Pastel.mint,
    'Apprends les bases',
    'Tu débutes ? Commence par l’onglet au crayon : les hiragana, puis les katakana, les kanji et la grammaire.',
    TabIcon.course,
  ),
  _Step(
    Pastel.yellow,
    'Lis ton manga',
    'Touche « + » pour importer ton manga (PDF, CBZ, EPUB, images), puis touche une bulle : mots, lectures et sens s’affichent. '
        'Glisse vers la droite pour tourner la page, écarte deux doigts pour zoomer.',
    TabIcon.library,
  ),
  _Step(
    Pastel.pink,
    'Révise un peu chaque jour',
    'Yonde te remontre chaque carte juste avant que tu l’oublies. Quelques minutes par jour suffisent, et ta série grandit.',
    TabIcon.review,
  ),
];

class _TutorialScreenState extends State<TutorialScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _steps.length - 1) {
      Navigator.of(context).pop();
    } else if (animate(context)) {
      _pages.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    } else {
      _pages.jumpToPage(_page + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final last = _page == _steps.length - 1;
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
                  child: Visibility(
                    visible: !last,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Passer')),
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [for (final s in _steps) _StepView(s)],
                ),
              ),
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.all(4),
                        width: i == _page ? 26 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: i == _page ? _steps[i].color : c.soft,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: c.line, width: 1.3),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: CartoonButton(label: last ? 'C’est parti !' : 'Suivant', onPressed: _next),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  const _StepView(this.step);

  final _Step step;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final icon = step.icon;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        child: Column(
          children: [
            SizedBox.square(
              dimension: 230,
              child: CustomPaint(
                painter: _StepBlob(step.color, c.line),
                child: Center(
                  child: icon == null
                      ? const YondeLogo(size: 118)
                      : TabGlyph(icon, color: Pastel.ink, fill: Colors.white, size: 112),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              step.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: titleFont,
                fontWeight: FontWeight.w800,
                fontSize: 27,
                height: 1.15,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              step.text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, height: 1.45, color: c.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepBlob extends CustomPainter {
  _StepBlob(this.color, this.line);

  final Color color, line;

  @override
  void paint(Canvas canvas, Size size) {
    final path = blobPath(size.center(Offset.zero), size.shortestSide / 2 - 8);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth,
    );
  }

  @override
  bool shouldRepaint(_StepBlob old) => old.color != color || old.line != line;
}
