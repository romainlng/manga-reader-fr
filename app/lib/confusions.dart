// Les kana qu'on prend l'un pour l'autre (ぬ et め, シ et ツ…).
//
// Revoir une carte ratée ne suffit pas quand deux caractères se confondent :
// chacun, vu seul, semble connu. Il faut les voir ensemble, savoir ce qui les
// sépare, puis les reconnaître dans le désordre. L'appli retient donc ce qui a
// été répondu à la place du bon kana et, quand une paire revient, propose un
// face-à-face (screens/duel_screen.dart).
//
// Dart pur, testé par test/confusions_test.dart.

import 'dart:math' as math;

import 'kana_data.dart';

/// Les kana qui se ressemblent et, pour chacun, le détail qui le distingue de
/// ses voisins de groupe.
const List<Map<String, String>> lookAlikes = [
  {
    'ぬ': 'Finit par une boucle, comme un nœud : nœud, nu.',
    'め': 'Finit ouvert, sans boucle, comme un œil ouvert : « œil » se dit me.',
  },
  {
    'ね': 'Finit par une boucle : la queue enroulée du chat, neko.',
    'れ': 'Finit par un pied qui repart vers la droite.',
    'わ': 'Finit par un gros ventre rond, sans boucle.',
  },
  {
    'る': 'Finit par une petite boucle, ronde comme une roue : ru.',
    'ろ': 'Finit ouvert, sans boucle.',
  },
  {
    'さ': 'Le ventre est à gauche : un 5 vu dans un miroir.',
    'ち': 'Le ventre est à droite, comme un 5.',
  },
  {
    'き': 'Deux barres en haut.',
    'さ': 'Une seule barre en haut.',
  },
  {
    'は': 'À droite : une seule barre, et une boucle en bas.',
    'ほ': 'À droite : deux barres, et une boucle en bas.',
    'け': 'À droite : une barre, et pas de boucle.',
  },
  {
    'あ': 'La grande boucle coupe la tige ; pas de point.',
    'お': 'Un point à droite, tout seul.',
  },
  {
    'い': 'Large ; le trait de gauche est le plus long.',
    'り': 'Étroit ; le trait de droite est le plus long.',
  },
  {
    'シ': 'Deux petits traits l’un sous l’autre ; le grand part d’en bas et monte.',
    'ツ': 'Deux petits traits côte à côte ; le grand part d’en haut et descend.',
  },
  {
    'ソ': 'Le petit trait est debout ; le grand part d’en haut et descend.',
    'ン': 'Le petit trait est couché ; le grand part d’en bas et monte.',
  },
  {
    'ウ': 'Un petit trait debout sur le toit.',
    'ワ': 'Un toit et un petit mur à gauche, rien au-dessus.',
    'フ': 'Le toit seul, sans mur à gauche.',
  },
  {
    'ク': 'Rien à l’intérieur.',
    'タ': 'Un petit trait à l’intérieur.',
  },
  {
    'ス': 'Le petit trait part de la jambe sans la couper.',
    'ヌ': 'Le petit trait coupe la jambe.',
  },
  {
    'チ': 'La tige traverse la grande barre.',
    'テ': 'La tige part de sous la grande barre.',
  },
  {
    'コ': 'La barre du bas s’arrête au coin.',
    'ユ': 'La barre du bas dépasse à droite.',
  },
];

/// Les kana qu'on risque d'écrire à la place de [char]. Pas い et り : leurs
/// traits ont la même forme, seules les proportions changent, et un い étroit
/// serait refusé à tort.
Set<String> rivalsOf(String char) => {
  for (final group in lookAlikes)
    if (group.containsKey(char) && !group.containsKey('い')) ...group.keys,
}..remove(char);

/// Ce qui distingue [char] de [other] ; null pour une paire sans rapport.
String? cueFor(String char, String other) {
  for (final group in lookAlikes) {
    if (group.containsKey(char) && group.containsKey(other)) return group[char];
  }
  return null;
}

/// Le kana qui se lit [typed], de la même écriture que [asked] ; null si ce
/// n'est la lecture d'aucun autre.
Kana? kanaTyped(String typed, Kana asked) {
  final answer = typed.trim().toLowerCase();
  if (asked.romaji.contains(answer)) return null;
  for (final k in allKana) {
    if (k.isKatakana == asked.isKatakana && k.romaji.contains(answer)) return k;
  }
  return null;
}

/// Les paires confondues, et combien elles posent problème : une confusion
/// ajoute 4 points, une bonne réponse sur l'un des deux en retire 1. À 6, donc
/// à la deuxième confusion rapprochée, il est temps de les travailler.
class Confusions {
  Confusions([Map<String, int>? points]) : _points = points ?? {};

  factory Confusions.fromJson(Map<String, dynamic> json) =>
      Confusions({for (final MapEntry(:key, :value) in json.entries) key: value as int});

  static const _mixed = 4, _due = 6;

  final Map<String, int> _points; // « ぬめ », dans l'ordre Unicode

  Map<String, dynamic> toJson() => _points;

  static String _pair(String a, String b) => a.compareTo(b) < 0 ? '$a$b' : '$b$a';

  /// [asked] était demandé, [given] a été répondu. Rend vrai si la paire est à
  /// travailler.
  bool mixedUp(String asked, String given) {
    final n = _points.update(_pair(asked, given), (n) => math.min(n + _mixed, 3 * _mixed), ifAbsent: () => _mixed);
    return n >= _due;
  }

  /// Bonne réponse sur [char].
  void right(String char) {
    _points.updateAll((pair, n) => pair.contains(char) ? n - 1 : n);
    _points.removeWhere((_, n) => n <= 0);
  }

  /// Le face-à-face est proposé : il ne reviendra pas à la prochaine carte,
  /// mais une seule nouvelle confusion suffira à le rappeler.
  void shown(String a, String b) => _points[_pair(a, b)] = _due - _mixed;

  /// Le face-à-face est réussi.
  void settled(Iterable<String> chars) => _points.removeWhere((pair, _) => pair.split('').every(chars.contains));

  /// Les paires à revoir, la plus gênante d'abord.
  List<(String, String)> get pairs => [
    for (final e in _points.entries.toList()..sort((a, b) => b.value.compareTo(a.value))) (e.key[0], e.key[1]),
  ];
}

/// Les questions d'un face-à-face : par tours, chaque kana une fois par tour,
/// dans le désordre (en alternance stricte, on devinerait). Un tour de lecture,
/// un tour d'écriture, et ainsi de suite, jusqu'à [_streak] tours sans faute.
class Duel {
  Duel(this.kana, [math.Random? random]) : _random = random ?? math.Random();

  static const _least = 3, _streak = 2, _most = 8; // en tours

  final List<Kana> kana;
  final math.Random _random;
  final _round = <Kana>[];
  int _rounds = 0, _run = 0; // tours commencés ; réponses justes d'affilée

  late Kana current;
  bool get writing => _rounds.isEven;
  bool get won => _run >= _streak * kana.length;

  /// Passe à la question suivante. Faux quand c'est fini.
  bool next() {
    if (_round.isEmpty) {
      if (_rounds >= _least && won || _rounds >= _most) return false;
      _rounds++;
      _round.addAll([...kana]..shuffle(_random));
    }
    current = _round.removeLast();
    return true;
  }

  void answered(bool right) => _run = right ? _run + 1 : 0;
}

/// Les groupes de sosies dont on connaît au moins deux kana, réduits à ceux-là,
/// précédés des paires confondues récemment. [known] : les kana appris.
List<List<Kana>> duelsFor(Confusions confusions, Iterable<Kana> known) {
  final byChar = {for (final k in known) k.char: k};
  final out = <List<Kana>>[
    for (final (a, b) in confusions.pairs)
      if ((byChar[a], byChar[b]) case (final x?, final y?)) [x, y],
  ];
  for (final group in lookAlikes) {
    final list = [for (final char in group.keys) ?byChar[char]];
    if (list.length < 2) continue;
    if (out.any((d) => d.length == list.length && d.every(list.contains))) continue;
    out.add(list);
  }
  return out;
}
