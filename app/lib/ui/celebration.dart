// La fête plein écran : série prolongée, puis badges gagnés. Une couleur
// envahit l'écran depuis le centre, avec des confettis dessinés et une petite
// musique.
//
// Pour ne pas lasser : deux pages au plus (tous les nouveaux badges tiennent
// sur la même), jamais au milieu d'une révision, un toucher suffit pour
// passer, et un réglage la désactive.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../achievements.dart';
import '../app_data.dart';
import '../badges.dart';
import '../progress.dart';
import '../sounds.dart';
import 'blob_ring.dart' show blobPath;
import 'cartoon.dart';
import 'drawings.dart';
import 'pressable.dart';

Route<void> celebrationRoute(News news, AppData data) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (_, _, _) => CelebrationScreen(news: news, data: data),
  transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
);

class CelebrationScreen extends StatefulWidget {
  const CelebrationScreen({super.key, required this.news, required this.data});

  final News news;
  final AppData data;

  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  /// Est-on sur la page de la série (sinon, celle des badges) ?
  late bool _streak = widget.news.streak > 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _play() {
    if (!mounted) return;
    sounds.play(_streak ? Sfx.streak : Sfx.badge);
    animate(context) ? _time.forward(from: 0) : _time.value = 1;
  }

  void _next() {
    if (_streak && widget.news.badges.isNotEmpty) {
      setState(() => _streak = false);
      _play();
    } else {
      Navigator.of(context).pop();
    }
  }

  /// L'avancée d'une étape qui dure de [from] à [to] (fractions de la fête).
  double _step(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      Interval(from, to, curve: curve).transform(_time.value);

  @override
  Widget build(BuildContext context) {
    final badges = widget.news.badges;
    final color = _streak ? Pastel.flame : badges.first.color;
    return Scaffold(
      backgroundColor: Cartoon.of(context).bg,
      body: Semantics(
        button: true,
        label: 'Continuer',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _next,
          child: AnimatedBuilder(
            animation: _time,
            builder: (context, _) => CustomPaint(
              painter: _PartyPainter(
                grow: _step(0, 0.3, Curves.easeInOutCubic),
                fall: _time.value,
                color: color,
                confetti: animate(context),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Expanded(
                        // Texte agrandi du téléphone : tout rétrécit au lieu de déborder.
                        child: Opacity(
                          opacity: _step(0.08, 0.2), // l'encre attend la couleur (fond sombre)
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: SizedBox(width: 330, child: _streak ? _buildStreak() : _buildBadges(badges)),
                            ),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: _step(0.35, 0.5),
                        child: CartoonButton(label: 'Continuer', color: Colors.white, onPressed: _next),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _title = TextStyle(
    fontFamily: titleFont,
    fontWeight: FontWeight.w800,
    fontSize: 30,
    height: 1.15,
    color: Pastel.ink,
  );
  static const _text = TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w700, color: Pastel.ink);

  Widget _pop(double from, Widget child) {
    final v = _step(from, from + 0.3, Curves.elasticOut);
    return Opacity(
      opacity: _step(from, from + 0.06),
      child: Transform.scale(scale: v, child: child),
    );
  }

  Widget _buildStreak() {
    final n = widget.news.streak;
    final now = DateTime.now();
    final week = weekStatus(widget.data.days, now);
    final record = n > 1 && n >= widget.data.record;
    // Le nombre passe d'hier à aujourd'hui quand la flamme a pris.
    final shown = _step(0.42, 0.44) > 0.5 ? n : n - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _pop(0.12, const FlameIcon(size: 170)),
        const SizedBox(height: 10),
        Transform.scale(
          scale: 1 + 0.35 * math.sin(math.pi * _step(0.42, 0.56, Curves.linear)),
          child: Text('$shown', style: _title.copyWith(fontSize: 84, height: 1)),
        ),
        Text(n > 1 ? 'jours d’affilée !' : 'jour : ta série commence !', textAlign: TextAlign.center, style: _title),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (i, letter) in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: week[i] == true ? Pastel.yellow : Colors.white.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                        border: Border.all(color: Pastel.ink, width: 1.5),
                      ),
                      child: week[i] == true
                          ? Transform.scale(
                              scale: i == now.weekday - 1 ? _step(0.5, 0.7, Curves.elasticOut) : 1,
                              child: const Icon(Icons.check, size: 20, color: Pastel.ink),
                            )
                          : null,
                    ),
                    Text(letter, style: _text.copyWith(fontSize: 13)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          record ? 'C’est ton record !' : 'Reviens demain pour continuer.',
          textAlign: TextAlign.center,
          style: _text,
        ),
      ],
    );
  }

  Widget _buildBadges(List<BadgeDef> badges) {
    final one = badges.length == 1;
    const max = 6;
    final total = widget.data.earnedBadges.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          one ? 'Nouveau badge !' : '${badges.length} nouveaux badges !',
          textAlign: TextAlign.center,
          style: _title,
        ),
        const SizedBox(height: 22),
        if (one)
          _pop(0.14, BadgeMedal.of(badges.single, size: 230))
        else
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 12,
            children: [
              for (final (i, b) in badges.take(max).indexed)
                SizedBox(
                  width: 104,
                  child: Column(
                    children: [
                      _pop(0.14 + 0.06 * i, BadgeMedal.of(b, size: 100)),
                      Text(b.name, textAlign: TextAlign.center, style: _text.copyWith(fontSize: 14, height: 1.15)),
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: 14),
        if (one) Text(badges.single.name, textAlign: TextAlign.center, style: _title.copyWith(fontSize: 26)),
        if (badges.length > max) Text('et ${badges.length - max} de plus', style: _text),
        const SizedBox(height: 6),
        Text('$total sur ${allBadges.length} dans ta collection', textAlign: TextAlign.center, style: _text),
      ],
    );
  }
}

/// La couleur qui envahit l'écran, le rond clair du centre et les confettis.
class _PartyPainter extends CustomPainter {
  _PartyPainter({required this.grow, required this.fall, required this.color, required this.confetti});

  final double grow, fall; // 0 à 1
  final Color color;
  final bool confetti;

  static const _colors = [Pastel.yellow, Pastel.pink, Pastel.sky, Pastel.mint, Pastel.lavender, Colors.white];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    // 0,74 : le creux le plus profond de la forme ; elle couvre alors les coins.
    final full = Offset(size.width, size.height).distance * 0.62 / 0.74;
    if (grow > 0) canvas.drawPath(blobPath(center, full * grow), Paint()..color = color);
    canvas.drawPath(blobPath(center, size.width * 0.52 * grow), Paint()..color = Colors.white.withValues(alpha: 0.42));
    if (!confetti || fall <= 0 || fall >= 1) return;
    final rng = math.Random(4); // toujours la même pluie : rien ne saute d'une image à l'autre
    final line = Paint()
      ..color = Pastel.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 46; i++) {
      final x = rng.nextDouble(), delay = rng.nextDouble() * 0.35, speed = 0.9 + rng.nextDouble() * 0.7;
      final spin = (rng.nextDouble() - 0.5) * 14, sway = rng.nextDouble() * 6.28, s = 5 + rng.nextDouble() * 6;
      final t = (fall - 0.08 - delay) * speed / 0.62;
      if (t <= 0) continue;
      final y = -20 + (size.height + 40) * t;
      if (y > size.height + 20) continue;
      canvas.save();
      canvas.translate(x * size.width + 14 * math.sin(sway + t * 7), y);
      canvas.rotate(spin * t);
      final shape = switch (i % 3) {
        0 => Path()..addRect(Rect.fromCenter(center: Offset.zero, width: s * 2, height: s * 1.1)),
        1 => blobPath(Offset.zero, s),
        _ =>
          Path()
            ..moveTo(0, -s)
            ..lineTo(s, s * 0.8)
            ..lineTo(-s, s * 0.8)
            ..close(),
      };
      canvas.drawPath(shape, Paint()..color = _colors[i % _colors.length]);
      canvas.drawPath(shape, line);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PartyPainter old) => old.grow != grow || old.fall != fall || old.color != color;
}
