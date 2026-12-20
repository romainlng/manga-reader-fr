// Le glissement entre onglets, réglé comme sur Instagram (correctifs du
// 20 déc).
//
// Règle (demandée par Romain) :
//   - geste LENT : il faut glisser au moins la moitié de l'écran (50 %) ;
//   - geste RAPIDE (doigt lancé à plus de [fastVelocity] pixels par
//     seconde) : 8 % de l'écran suffisent (~30 dp), dans le sens du lancer.
//     D'abord 20 % : trop pour un petit coup de pouce (un sur deux était
//     refusé), ramené à 8 % le 20 déc.
// En dessous, même un lancer rapide revient sur l'onglet de départ (évite
// de changer d'onglet en voulant faire défiler la page de haut en bas).
// main.dart compte aussi les premiers pixels du geste
// (dragStartBehavior: down), sinon la « zone morte » du doigt est perdue.
//
// Autres réglages :
//   - le ressort qui cale la page est 4 fois plus raide que celui de Flutter
//     et amorti juste ce qu'il faut (pas de rebond) : ~0,15 s ;
//   - toucher un onglet de la barre glisse en 0,2 s (main.dart).
//
// Attention : PageView empile sa propre PageScrollPhysics (seuil fixe de
// 50 %) par-dessus celle qu'on lui donne ; main.dart la coupe avec
// pageSnapping: false, et c'est la classe ci-dessous qui cale page par page.

import 'package:flutter/widgets.dart';

class SnappyPageScrollPhysics extends PageScrollPhysics {
  const SnappyPageScrollPhysics({super.parent});

  /// Vitesse (pixels logiques par seconde) à partir de laquelle un geste
  /// compte comme « rapide ». Un glissement tranquille fait ~100-200 px/s,
  /// un petit coup de pouce plus de 500 px/s.
  static const double fastVelocity = 400;

  /// Part de l'écran à glisser pour un geste rapide.
  static const double fastThreshold = 0.08;

  @override
  SnappyPageScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnappyPageScrollPhysics(parent: buildParent(ancestor));

  // Défaut : masse 0,5, raideur 100, amortissement 1,1.
  @override
  SpringDescription get spring =>
      SpringDescription.withDampingRatio(mass: 0.5, stiffness: 400, ratio: 1.0);

  /// La page où se caler. [page] est la position en pages (1,3 = 30 % entre
  /// la page 1 et la page 2) ; [velocity] est positive quand le contenu
  /// avance vers l'onglet de droite.
  static double targetPage(double page, double velocity) {
    final base = page.floorToDouble();
    final frac = page - base;
    if (velocity >= fastVelocity) {
      return frac >= fastThreshold ? base + 1 : base; // lancé vers la droite
    }
    if (velocity <= -fastVelocity) {
      return frac <= 1 - fastThreshold ? base : base + 1; // lancé vers la gauche
    }
    return page.roundToDouble(); // geste lent : 50 %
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
    final page = targetPage(position.pixels / width, velocity);
    final target = (page * width).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }
}
