// Les traits des caractères japonais (KanjiVG) et la vérification d'un tracé.
//
// Dart pur, testé par test/strokes_test.dart. Le fichier de traits est produit
// par scripts/build_strokes.py, qui en décrit le format. Toutes les
// coordonnées sont celles de KanjiVG : un carré de 109 de côté, (0, 0) en haut
// à gauche.
//
// Vérifier un trait, en trois temps :
//   1. ramener le tracé du doigt et le trait attendu à 24 points régulièrement
//      espacés, pour que la vitesse du doigt ne compte pas ;
//   2. comparer point à point : départs proches, arrivées proches, écart
//      moyen et longueur raisonnables ;
//   3. refaire la comparaison avec le tracé lu à l'envers. S'il ressemble
//      alors davantage au modèle, le trait est bon mais dans le mauvais sens.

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
  wrong,
}

/// Compare le tracé du doigt au trait numéro [index] de [strokes].
StrokeVerdict judgeStroke(List<Pt> drawn, List<Stroke> strokes, int index) {
  if (drawn.length < 2 || _length(drawn) < 4) return StrokeVerdict.wrong; // un simple toucher
  final forward = resample(drawn), backward = forward.reversed.toList();
  final model = strokes[index].points;
  final isBackward = _gap(backward, model) < _gap(forward, model);
  if (_fits(isBackward ? backward : forward, model)) {
    return isBackward ? StrokeVerdict.reversed : StrokeVerdict.good;
  }
  for (final later in strokes.skip(index + 1)) {
    if (_fits(forward, later.points) || _fits(backward, later.points)) return StrokeVerdict.tooEarly;
  }
  return StrokeVerdict.wrong;
}

/// Tolérances, sur un dessin de 109 de côté : départ à 23 près, arrivée à 25,
/// écart moyen de 14, longueur de la moitié à 1,8 fois celle du modèle.
bool _fits(List<Pt> drawn, List<Pt> model) {
  final ratio = _length(drawn) / _length(model);
  return _distance(drawn.first, model.first) < 23 &&
      _distance(drawn.last, model.last) < 25 &&
      _gap(drawn, model) < 14 &&
      ratio > 0.5 &&
      ratio < 1.8;
}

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
