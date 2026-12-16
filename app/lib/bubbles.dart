// Les bulles détectées par le serveur (POST /detect).
//
// Dart pur (pas de widgets) : testé par test/bubbles_test.dart.
// Les cadres sont en fractions de 0 à 1 de la photo, comme pour POST /read :
// (0, 0) = coin haut gauche, (1, 1) = coin bas droit. Ainsi ils ne dépendent
// ni de la taille de la photo ni de la taille de l'écran.

import 'dart:ui' show Offset, Rect;

class Bubble {
  const Bubble({required this.box, required this.score, required this.kind});

  final Rect box; // en fractions de la photo
  final double score; // confiance du détecteur, de 0 à 1
  final String kind; // « text_bubble » (dans une bulle) ou « text_free » (narration)

  factory Bubble.fromJson(Map<String, dynamic> json) {
    final b = [for (final v in json['box'] as List) (v as num).toDouble()];
    return Bubble(
      box: Rect.fromLTRB(b[0], b[1], b[2], b[3]),
      score: (json['score'] as num).toDouble(),
      kind: json['kind'] as String,
    );
  }
}

class Detection {
  const Detection({required this.bubbles, required this.timingsMs});

  /// Déjà dans l'ordre de lecture japonais (de droite à gauche, de haut en bas).
  final List<Bubble> bubbles;
  final Map<String, double> timingsMs;

  factory Detection.fromJson(Map<String, dynamic> json) => Detection(
        bubbles: [
          for (final b in json['bubbles'] as List) Bubble.fromJson(b as Map<String, dynamic>),
        ],
        timingsMs: {
          for (final e in (json['timings_ms'] as Map<String, dynamic>).entries)
            e.key: (e.value as num).toDouble(),
        },
      );
}

/// Numéro (à partir de 0) de la bulle sous le doigt, ou null.
///
/// [point] est en fractions de la photo. Si deux cadres se chevauchent, on
/// prend le plus petit : c'est le plus précis. [slop] agrandit un peu chaque
/// cadre, car le doigt est moins précis qu'une souris.
int? bubbleAt(List<Bubble> bubbles, Offset point, {double slop = 0.01}) {
  int? best;
  double bestArea = double.infinity;
  for (var i = 0; i < bubbles.length; i++) {
    final box = bubbles[i].box;
    if (!box.inflate(slop).contains(point)) continue;
    final area = box.width * box.height;
    if (area < bestArea) {
      best = i;
      bestArea = area;
    }
  }
  return best;
}
