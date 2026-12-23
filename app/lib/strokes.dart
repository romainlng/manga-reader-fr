// Les traits des caractères japonais (KanjiVG) et la vérification d'un tracé.
//
// Dart pur, testé par test/strokes_test.dart. Le fichier de traits est produit
// par scripts/build_strokes.py, qui en décrit le format. Toutes les
// coordonnées sont celles de KanjiVG : un carré de 109 de côté, (0, 0) en haut
// à gauche.
//
// Vérifier un trait, en quatre temps :
//   1. ramener le tracé du doigt et le trait attendu à 24 points régulièrement
//      espacés, pour que la vitesse du doigt ne compte pas ;
//   2. comparer leur forme, une fois le tracé recentré et remis à la taille du
//      modèle : savoir écrire un kanji, ce n'est pas viser au millimètre.
//      Un long trait courbe (み, ぬ, ゆ…) a droit à une comparaison élastique
//      (_elastic) : chacun fait ses boucles et ses queues à sa façon ;
//   3. regarder ensuite la place et la taille, avec une large tolérance. Deux
//      règles gardent ce qui distingue les caractères : le trait ne doit pas
//      ressembler davantage à un autre, et il reste plus long (ou plus court)
//      que ses parallèles déjà écrits (土 et 士, 未 et 末) ;
//   4. refaire la comparaison avec le tracé lu à l'envers. S'il ressemble
//      alors davantage au modèle, le trait est bon mais dans le mauvais sens.
//
// Cette souplesse a un garde-fou, writtenInstead : un tracé qui ressemble
// plus au caractère voisin (め pour ぬ) n'est pas accepté.
//
// Un trait accepté est redessiné au propre, à sa place (ui/stroke_art.dart) :
// les suivants ont donc toujours un repère juste.

import 'dart:math' as math;
import 'dart:typed_data';

/// Côté du carré de dessin.
const double strokeBox = 109;

typedef Pt = (double x, double y);

/// Un trait : son départ, puis des courbes de Bézier.
class Stroke {
  Stroke(this.data);

  /// x0, y0, puis 6 nombres par courbe (deux points de contrôle, arrivée).
  final List<double> data;

  /// 24 points régulièrement espacés, dans le sens d'écriture.
  late final List<Pt> points = resample(_flatten());

  Pt get start => (data[0], data[1]);

  List<Pt> _flatten() {
    final out = <Pt>[start];
    for (var i = 2; i + 5 < data.length; i += 6) {
      final (x0, y0) = (data[i - 2], data[i - 1]);
      for (var s = 1; s <= 12; s++) {
        final t = s / 12, u = 1 - t;
        double at(double p0, double p1, double p2, double p3) =>
            u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3;
        out.add((at(x0, data[i], data[i + 2], data[i + 4]), at(y0, data[i + 1], data[i + 3], data[i + 5])));
      }
    }
    return out;
  }
}

/// Tous les caractères, lus à la demande dans le fichier de traits.
class StrokeBook {
  StrokeBook(ByteData data) : _data = data, _count = data.lengthInBytes < 4 ? 0 : data.getUint32(0, Endian.little);

  /// Sans aucun trait : les cartes retombent sur le texte.
  StrokeBook.empty() : this(ByteData(0));

  final ByteData _data;
  final int _count;
  final _cache = <String, List<Stroke>?>{};

  /// Les traits de [char], dans l'ordre d'écriture ; null s'il est inconnu.
  List<Stroke>? of(String char) => _cache.putIfAbsent(char, () => _read(char.runes.first));

  bool has(String char) => of(char) != null;

  List<Stroke>? _read(int code) {
    // Recherche dichotomique : l'index est trié par code Unicode.
    var low = 0, high = _count - 1;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final found = _data.getUint32(4 + 8 * mid, Endian.little);
      if (found == code) return _strokesAt(_data.getUint32(8 + 8 * mid, Endian.little));
      if (found < code) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return null;
  }

  List<Stroke> _strokesAt(int p) => [
    for (var n = _data.getUint8(p++); n > 0; n--)
      Stroke([for (var k = 2 + 6 * _data.getUint8(p++); k > 0; k--) _data.getUint8(p++) / 2 - 9]),
  ];
}

/// Ce que vaut un tracé.
enum StrokeVerdict {
  good,
  reversed, // bon trait, mauvais sens
  tooEarly, // un trait qui vient plus tard
  tooShort, // bon trait, mais plus court qu'un voisin qu'il doit dépasser
  tooLong,
  wrong,
}

/// Compare le tracé du doigt au trait numéro [index] de [strokes]. Les traits
/// d'avant sont déjà écrits, à leur place.
StrokeVerdict judgeStroke(List<Pt> drawn, List<Stroke> strokes, int index) {
  if (drawn.length < 2 || _length(drawn) < 4) return StrokeVerdict.wrong; // un simple toucher
  final forward = resample(drawn), backward = forward.reversed.toList();
  final model = strokes[index].points;
  final isBackward = _closerBackward(forward, backward, model);
  final read = isBackward ? backward : forward;

  // Le trait auquel le tracé ressemble le plus, place comprise. Dans le carré
  // encore vide, rien ne dit où commencer : la place compte trois fois moins.
  final weight = index == 0 ? 0.35 : 1.0;
  double cost(List<Pt> d, List<Pt> m) => _gap(_centered(d, m), m) + weight * _distance(_center(d), _center(m));
  final own = cost(read, model);
  bool better(int i) {
    final m = strokes[i].points;
    // Les deux points de ゛ sont trop voisins pour qu'on les départage.
    if (_isDot(m) && _isDot(model) && _distance(_center(m), _center(model)) < 18) return false;
    final d = _closerBackward(forward, backward, m) ? backward : forward;
    return _fits(d, m) && cost(d, m) < 0.6 * own;
  }

  final fits = _fits(read, model);
  for (var i = index + 1; i < strokes.length; i++) {
    if (better(i)) return StrokeVerdict.tooEarly;
  }
  if (!fits) return StrokeVerdict.wrong;
  for (var i = 0; i < index; i++) {
    if (better(i)) return StrokeVerdict.wrong; // repasse sur un trait déjà écrit
  }
  if (isBackward) return StrokeVerdict.reversed;
  return _lengthAmong(_length(read), strokes, index);
}

/// Un petit trait, comme ceux de ゛ : le doigt en maîtrise mal la forme et la
/// longueur.
bool _isDot(List<Pt> model) => _length(model) < 22;

/// La forme (tracé recentré et remis à l'échelle), puis la place (à 32 près
/// sur un dessin de 109) et la longueur (de 0,45 à 2 fois celle du modèle,
/// davantage pour un petit trait).
bool _fits(List<Pt> drawn, List<Pt> model) {
  final length = _length(model), ratio = _length(drawn) / length;
  return (_isDot(model) ? ratio > 0.3 && ratio < 2.6 : ratio > 0.45 && ratio < 2) &&
      _distance(_center(drawn), _center(model)) < 32 &&
      (_shapeGap(drawn, model) < math.min(10, 4 + 0.12 * length) ||
          _isCurve(model) && _elastic(drawn, model) < _elasticLimit);
}

bool _closerBackward(List<Pt> forward, List<Pt> backward, List<Pt> model) => _isCurve(model)
    ? _elastic(backward, model) < _elastic(forward, model)
    : _shapeGap(backward, model) < _shapeGap(forward, model);

/// Un long trait qui tourne : boucle, ventre, crochet, angle.
bool _isCurve(List<Pt> model) => _length(model) > 40 && _distance(model.first, model.last) < 0.9 * _length(model);

/// Au-dessous, deux traits ont la même forme pour [_elastic]. Réglé sur les
/// tracés de Romain (0,07 à 0,12) et sur les caractères voisins (0,13 et plus).
const _elasticLimit = 0.13;

/// Écart de forme élastique, sans la place ni la taille : 0 pour deux tracés
/// identiques, plus de 0,5 pour un tracé à l'envers.
///
/// Comparer point à point suppose que chaque partie du trait occupe la même
/// part de la longueur. Une boucle plus grande que celle du modèle décale tout
/// le reste, et un み bien écrit semble faux. Ici, on cherche la meilleure mise
/// en correspondance des deux lignes, dans l'ordre (déformation temporelle
/// dynamique, ou DTW) : un point peut en attendre plusieurs. L'écart compte la
/// distance et la direction du trait.
double _elastic(List<Pt> drawn, List<Pt> model) {
  const n = 32, window = 11, far = 1e9;
  final a = resample(drawn, n: n), b = resample(model, n: n);
  final (ax, ay, aw, ah) = _bounds(a);
  final (bx, by, bw, bh) = _bounds(b);
  final size = math.max(bw, bh), whole = size / math.max(aw, ah);
  // Plus large ou plus haut que le modèle : corrigé, mais pas au point de
  // transformer une barre en cercle.
  double stretch(double from, double to) => (to / math.max(from, 1e-6)).clamp(whole / 1.6, whole * 1.6);
  final sx = stretch(aw, bw), sy = stretch(ah, bh);
  final p = [for (final (x, y) in a) ((x - ax) * sx / size, (y - ay) * sy / size)];
  final q = [for (final (x, y) in b) ((x - bx) / size, (y - by) / size)];
  double angle(List<Pt> l, int i) {
    final (from, to) = (l[math.max(0, i - 1)], l[math.min(n - 1, i + 1)]);
    return math.atan2(to.$2 - from.$2, to.$1 - from.$1);
  }

  final pa = [for (var i = 0; i < n; i++) angle(p, i)], qa = [for (var i = 0; i < n; i++) angle(q, i)];
  // best[j] : le moindre écart pour arriver au point i de p et j de q.
  var best = List.filled(n, far);
  for (var i = 0; i < n; i++) {
    final row = List.filled(n, far);
    for (var j = math.max(0, i - window); j <= math.min(n - 1, i + window); j++) {
      final gap = _distance(p[i], q[j]) + 0.1 * (1 - math.cos(pa[i] - qa[j]));
      row[j] = i == 0 && j == 0
          ? gap
          : [
              if (i > 0 && j > 0) best[j - 1] + gap,
              if (i > 0) best[j] + 0.75 * gap,
              if (j > 0) row[j - 1] + 0.75 * gap,
            ].reduce(math.min);
    }
    best = row;
  }
  return best.last / n;
}

/// Le centre et les dimensions du rectangle qui entoure [p].
(double, double, double, double) _bounds(List<Pt> p) {
  final xs = [for (final q in p) q.$1], ys = [for (final q in p) q.$2];
  final (left, right) = (xs.reduce(math.min), xs.reduce(math.max));
  final (top, bottom) = (ys.reduce(math.min), ys.reduce(math.max));
  return ((left + right) / 2, (top + bottom) / 2, right - left, bottom - top);
}

/// Le caractère de [rivals] qu'on est en train d'écrire à la place du bon, ou
/// null. Seuls comptent les longs traits qui les distinguent vraiment, et il
/// faut que le tracé ressemble plus au rival qu'au modèle.
String? writtenInstead(List<Pt> drawn, List<Stroke> strokes, int index, Map<String, List<Stroke>> rivals) {
  if (drawn.length < 2 || _length(drawn) < 20) return null;
  final model = strokes[index].points;
  final own = _elastic(drawn, model);
  String? found;
  var least = math.min(_elasticLimit, 0.9 * own);
  for (final MapEntry(key: char, value: other) in rivals.entries) {
    if (index >= other.length) continue;
    final m = other[index].points;
    if (_length(m) < 40 || _elastic(m, model) < 0.06) continue; // le même trait dans les deux
    final gap = _elastic(drawn, m);
    if (gap < least) (found, least) = (char, gap);
  }
  return found;
}

/// Face aux traits parallèles déjà écrits et nettement plus courts (ou plus
/// longs) que le modèle, le tracé doit l'être aussi.
StrokeVerdict _lengthAmong(double drawn, List<Stroke> strokes, int index) {
  final model = strokes[index].points, length = _length(model);
  if (_isDot(model)) return StrokeVerdict.good;
  for (final other in strokes.take(index)) {
    final l = _length(other.points);
    if (!_parallel(model, other.points)) continue;
    if (length > 1.25 * l && drawn < l) return StrokeVerdict.tooShort;
    if (l > 1.25 * length && drawn > l) return StrokeVerdict.tooLong;
  }
  return StrokeVerdict.good;
}

/// Deux traits presque droits, à moins de 15 degrés l'un de l'autre.
bool _parallel(List<Pt> a, List<Pt> b) {
  bool straight(List<Pt> p) => _distance(p.first, p.last) > 0.9 * _length(p);
  double angle(List<Pt> p) => math.atan2(p.last.$2 - p.first.$2, p.last.$1 - p.first.$1);
  return straight(a) && straight(b) && math.cos(angle(a) - angle(b)) > math.cos(math.pi / 12);
}

Pt _center(List<Pt> p) {
  var (x, y) = (0.0, 0.0);
  for (final q in p) {
    x += q.$1;
    y += q.$2;
  }
  return (x / p.length, y / p.length);
}

/// [drawn] déplacé sur le centre de [model], agrandi [scale] fois.
List<Pt> _centered(List<Pt> drawn, List<Pt> model, [double scale = 1]) {
  final (dx, dy) = _center(drawn);
  final (mx, my) = _center(model);
  return [for (final (x, y) in drawn) (mx + (x - dx) * scale, my + (y - dy) * scale)];
}

/// Écart de forme, sans la place ni la taille.
double _shapeGap(List<Pt> drawn, List<Pt> model) =>
    _gap(_centered(drawn, model, _length(model) / _length(drawn)), model);

double _distance(Pt a, Pt b) => math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

double _length(List<Pt> p) {
  var sum = 0.0;
  for (var i = 1; i < p.length; i++) {
    sum += _distance(p[i - 1], p[i]);
  }
  return sum;
}

/// Écart moyen, point à point.
double _gap(List<Pt> a, List<Pt> b) {
  var sum = 0.0;
  for (var i = 0; i < a.length; i++) {
    sum += _distance(a[i], b[i]);
  }
  return sum / a.length;
}

/// [n] points régulièrement espacés le long de la ligne [p].
List<Pt> resample(List<Pt> p, {int n = 24}) {
  final step = _length(p) / (n - 1);
  final out = <Pt>[p.first];
  var done = 0.0; // longueur parcourue jusqu'au point p[k - 1]
  for (var k = 1; k < p.length; k++) {
    final d = _distance(p[k - 1], p[k]);
    while (d > 0 && out.length < n - 1 && done + d >= step * out.length) {
      final t = (step * out.length - done) / d;
      out.add((p[k - 1].$1 + (p[k].$1 - p[k - 1].$1) * t, p[k - 1].$2 + (p[k].$2 - p[k - 1].$2) * t));
    }
    done += d;
  }
  while (out.length < n) {
    out.add(p.last);
  }
  return out;
}

// ------------------------------------------------------------ quelle carte ?

/// Ce qu'une carte demande.
enum CardMode {
  guided, // écrire en suivant le modèle (première rencontre)
  read, // lire : le dessin est montré, on cherche la lecture et le sens
  write, // écrire de mémoire
}

/// La première fois, on suit le modèle ; ensuite la lecture et l'écriture
/// alternent d'une révision à l'autre. [reviews] : révisions déjà faites.
CardMode modeAfter(int reviews) => reviews == 0
    ? CardMode.guided
    : reviews.isOdd
    ? CardMode.read
    : CardMode.write;

/// Les caractères à tracer dans [word] : ses kanji (les kana autour sont
/// donnés) ou, s'il n'en a pas, ses kana. Vide s'il n'y a rien à tracer : pas
/// de modèle, ou un long mot en kana, plus pénible qu'utile à recopier.
List<String> charsToWrite(String word, StrokeBook book) {
  final chars = [for (final r in word.runes) String.fromCharCode(r)];
  final kanji = chars.where(isKanji).toList();
  final list = kanji.isNotEmpty ? kanji : chars;
  if (kanji.isEmpty && chars.length > 5) return const [];
  return list.every(book.has) ? list : const [];
}

bool isKanji(String char) {
  final c = char.runes.first;
  return (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0x3400 && c <= 0x4DBF) || c == 0x3005; // 々 : répétition
}
