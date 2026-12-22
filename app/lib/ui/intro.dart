// L'ouverture de l'appli : le logo se dessine sur le bleu de l'icône, puis
// laisse voir l'accueil, déjà prêt dessous. Un toucher suffit pour passer.

import 'package:material_ui/material_ui.dart';

import '../sounds.dart';
import 'cartoon.dart';
import 'logo.dart';
import 'pressable.dart' show animate;

class Intro extends StatefulWidget {
  const Intro({super.key, required this.onDone, this.sound = true});

  final VoidCallback onDone;
  final bool sound; // « yonde » avec le dessin

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  /// Dessin (1,2 s), logo entier un instant, puis fondu.
  static const _total = 1650;
  static const _drawn = 1200 / _total, _fade = 1400 / _total;

  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: _total))
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Animations coupées dans les réglages du téléphone : pas d'ouverture.
      if (!animate(context)) return widget.onDone();
      _time.forward();
      if (widget.sound) sounds.play(Sfx.intro);
    });
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _skip() {
    if (_time.value >= _fade) return;
    sounds.stop(Sfx.intro);
    _time.forward(from: _fade);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _skip,
    child: AnimatedBuilder(
      animation: _time,
      builder: (context, _) => Opacity(
        opacity: 1 - const Interval(_fade, 1, curve: Curves.easeIn).transform(_time.value),
        child: ColoredBox(
          color: Pastel.sky,
          child: Center(child: YondeLogo(size: 190, progress: (_time.value / _drawn).clamp(0.0, 1.0))),
        ),
      ),
    ),
  );
}
