// Une écriture simulée. Une vraie main ne fait pas que trembler : elle change
// les proportions, penche, arrondit, grossit une boucle, raccourcit une queue.
// C'est ce qui manquait à la première simulation, et ce que montrent les vrais
// tracés de romain_strokes.dart.

import 'dart:math' as math;

import 'package:kana_app/strokes.dart';

/// Une façon d'écrire un caractère, la même pour tous ses traits.
class Hand {
  Hand(this._r);

  final math.Random _r;

  double _noise(double s) => s * math.sqrt(-2 * math.log(1 - _r.nextDouble())) * math.cos(2 * math.pi * _r.nextDouble());

  late final _tilt = _noise(0.09); // en radians
  late final _wide = math.exp(_noise(0.12)), _high = math.exp(_noise(0.12));
  late final _dx = _noise(6), _dy = _noise(6);

  List<Pt> write(List<Pt> model) {
    final n = model.length;
    // Des ondulations lentes : chaque partie du trait s'écarte à sa façon.
    // Leur ampleur suit la longueur du trait, jusqu'à 5 sur 109.
    var length = 0.0;
    for (var i = 1; i < n; i++) {
      length += math.sqrt(math.pow(model[i].$1 - model[i - 1].$1, 2) + math.pow(model[i].$2 - model[i - 1].$2, 2));
    }
    final s = math.min(5.0, 0.12 * length);
    final waves = [for (var k = 1; k <= 3; k++) (k, _noise(s / k), _noise(s / k), 2 * math.pi * _r.nextDouble())];
    final (ex, ey) = (_noise(3), _noise(3));
    final cut = _r.nextInt(2); // une queue parfois écourtée
    return [
      for (final (i, (x, y)) in model.take(n - cut).indexed)
        () {
          final t = i / (n - 1);
          var (u, v) = ((x - strokeBox / 2) * _wide, (y - strokeBox / 2) * _high);
          for (final (k, a, b, phase) in waves) {
            u += a * math.sin(math.pi * k * t + phase);
            v += b * math.cos(math.pi * k * t + phase);
          }
          return (
            strokeBox / 2 + _dx + u * math.cos(_tilt) - v * math.sin(_tilt) + ex * t + _noise(0.5),
            strokeBox / 2 + _dy + u * math.sin(_tilt) + v * math.cos(_tilt) + ey * t + _noise(0.5),
          );
        }(),
    ];
  }
}

/// [drawn], relevé sur une photo, amené à la place et à la taille de [model].
List<Pt> fitted(List<Pt> drawn, List<Pt> model) {
  (double, double, double) box(List<Pt> p) {
    final xs = [for (final q in p) q.$1]..sort(), ys = [for (final q in p) q.$2]..sort();
    return ((xs.first + xs.last) / 2, (ys.first + ys.last) / 2, math.max(xs.last - xs.first, ys.last - ys.first));
  }

  final (dx, dy, d) = box(drawn);
  final (mx, my, m) = box(model);
  return [for (final (x, y) in drawn) (mx + (x - dx) * m / d, my + (y - dy) * m / d)];
}
