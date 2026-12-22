// L'animation des boutons, dans le style dessiné de l'appli : sous le doigt,
// l'élément s'enfonce un peu et son trait se redessine (comme un dessin animé
// au crayon, où deux images du même objet ne sont jamais identiques). Quand
// on relâche, il rebondit légèrement au-delà de sa taille.

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Animations activées ? Réglage de l'appli (AppPrefs) ; le réglage
/// « supprimer les animations » d'Android l'emporte toujours.
bool animationsEnabled = true;

bool animate(BuildContext context) => animationsEnabled && !MediaQuery.disableAnimationsOf(context);

/// Construit un élément qui réagit au doigt. Le [builder] reçoit :
///   - redraw : à ajouter à la graine du trait, pour le redessiner ;
///   - onHighlight : à brancher sur InkWell.onHighlightChanged.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.builder, this.depth = 0.06});

  final Widget Function(BuildContext context, int redraw, ValueChanged<bool> onHighlight) builder;

  /// De combien l'élément rapetisse (0,06 = 6 %). Petit pour une grande carte.
  final double depth;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    reverseDuration: const Duration(milliseconds: 260),
  );
  // easeInBack lu à l'envers : l'élément dépasse un peu sa taille puis se pose.
  late final _curve = CurvedAnimation(parent: _press, curve: Curves.easeOut, reverseCurve: Curves.easeInBack);
  bool _down = false;

  @override
  void dispose() {
    _curve.dispose();
    _press.dispose();
    super.dispose();
  }

  void _onHighlight(bool down) {
    // InkWell peut prévenir pendant un build (bouton désactivé sous le
    // doigt) : on ne lance alors l'animation qu'après.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _set(down));
    } else {
      _set(down);
    }
  }

  void _set(bool down) {
    if (!mounted || !animate(context)) return;
    _down = down;
    if (down) {
      _press.forward().then((_) => _release());
    } else {
      _release();
    }
  }

  /// Un toucher bref finit d'abord de s'enfoncer, sinon on ne verrait rien.
  void _release() {
    if (mounted && !_down && _press.status == AnimationStatus.completed) _press.reverse();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _press,
    builder: (context, _) => Transform.scale(
      scale: 1 - widget.depth * _curve.value,
      child: widget.builder(
        context,
        // Trois dessins : repos, enfoncé, retour.
        _press.isDismissed ? 0 : (_press.status == AnimationStatus.reverse ? 202 : 101),
        _onHighlight,
      ),
    ),
  );
}

/// La même réaction pour les boutons de Flutter (FilledButton, IconButton…),
/// branchée dans le thème par ButtonStyle.foregroundBuilder.
Widget pressScaleBuilder(BuildContext context, Set<WidgetState> states, Widget? child) => AnimatedScale(
  scale: states.contains(WidgetState.pressed) && animate(context) ? 0.88 : 1,
  duration: const Duration(milliseconds: 110),
  curve: Curves.easeOutBack,
  child: child,
);
