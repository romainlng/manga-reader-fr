// Le glissement entre onglets, rendu plus « nerveux » (correctif du 20 déc).
//
// PageView utilise par défaut PageScrollPhysics : après le lâcher, la page
// rejoint sa place avec un ressort assez mou (~0,4 s), et il faut un geste
// déjà rapide pour qu'il compte comme un « lancer ». Ici :
//   - le ressort est 4 fois plus raide et amorti juste ce qu'il faut (pas de
//     rebond) : la page se cale en ~0,15 s ;
//   - un petit coup de doigt suffit pour changer d'onglet (vitesse minimale
//     d'un lancer abaissée de 50 à 20 pixels par seconde) ;
//   - toucher un onglet de la barre glisse en 0,2 s au lieu de 0,28 s
//     (main.dart) ;
//   - lâcher le doigt sans élan après avoir glissé 30 % de l'écran suffit
//     pour passer à l'onglet voisin (Flutter demande 50 %).

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

class SnappyPageScrollPhysics extends PageScrollPhysics {
  const SnappyPageScrollPhysics({super.parent});

  @override
  SnappyPageScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnappyPageScrollPhysics(parent: buildParent(ancestor));

  // Défaut : masse 0,5, raideur 100, amortissement 1,1.
  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 0.5, stiffness: 400, ratio: 1.0);

  @override
  double get minFlingVelocity => 20;

  /// Part de l'écran à glisser pour changer d'onglet sans élan.
  static const double switchThreshold = 0.3;

  /// La page où se caler. [page] est la position en pages (1,3 = 30 % entre
  /// la page 1 et la page 2), [direction] le sens du dernier glissement :
  /// - avec élan (lancer), on va dans le sens du lancer, comme Flutter ;
  /// - sans élan, on change de page dès 30 % dans le sens du glissement
  ///   (au lieu d'arrondir à la page la plus proche, soit 50 %).
  static double targetPage(double page, ScrollDirection direction, double velocity, double tolerance) {
    if (velocity < -tolerance) return (page - 0.5).roundToDouble();
    if (velocity > tolerance) return (page + 0.5).roundToDouble();
    final base = page.floorToDouble();
    final frac = page - base;
    return switch (direction) {
      // reverse = le contenu avance vers la fin (onglet de droite).
      ScrollDirection.reverse => frac >= switchThreshold ? base + 1 : base,
      ScrollDirection.forward => frac > 1 - switchThreshold ? base + 1 : base,
      ScrollDirection.idle => page.roundToDouble(),
    };
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    // Hors limites (rebond au bord) : on laisse faire Flutter.
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final width = position.viewportDimension;
    if (width <= 0) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    final direction = position is ScrollPosition ? position.userScrollDirection : ScrollDirection.idle;
    final page = targetPage(position.pixels / width, direction, velocity, tolerance.velocity);
    final target = (page * width).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }
}
