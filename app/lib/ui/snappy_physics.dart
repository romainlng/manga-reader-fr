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
//     (main.dart).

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
}
