// Données : les 142 kana (71 hiragana + 71 katakana), rangée par rangée.
//
// Fichier fourni (données, pas de logique à coder). Une « rangée » = une ligne
// du tableau des kana (あ い う え お, か き く け こ, ...). L'appli en ajoute
// une par jour.

/// Un kana à apprendre.
class Kana {
  /// Le caractère affiché, par exemple 'し' ou 'シ'.
  final String char;

  /// Les romaji acceptés. Le premier est la forme Hepburn, montrée en
  /// correction ; les suivants sont des variantes admises (ex. 'si' pour し).
  final List<String> romaji;

  /// Identifiant stable (0 à 141), utilisé comme `cardId` pour FSRS.
  final int id;

  const Kana(this.char, this.romaji, this.id);

  bool get isKatakana => _isKatakana(char);

  @override
  String toString() => '$char (${romaji.join('/')})';
}

// Hiragana : 10 rangées de base (46 kana), puis 5 rangées avec ゛ ou ゜ (25).
const List<List<(String, List<String>)>> _hiraganaRows = [
  [('あ', ['a']), ('い', ['i']), ('う', ['u']), ('え', ['e']), ('お', ['o'])],
  [('か', ['ka']), ('き', ['ki']), ('く', ['ku']), ('け', ['ke']), ('こ', ['ko'])],
  [('さ', ['sa']), ('し', ['shi', 'si']), ('す', ['su']), ('せ', ['se']), ('そ', ['so'])],
  [('た', ['ta']), ('ち', ['chi', 'ti']), ('つ', ['tsu', 'tu']), ('て', ['te']), ('と', ['to'])],
  [('な', ['na']), ('に', ['ni']), ('ぬ', ['nu']), ('ね', ['ne']), ('の', ['no'])],
  [('は', ['ha']), ('ひ', ['hi']), ('ふ', ['fu', 'hu']), ('へ', ['he']), ('ほ', ['ho'])],
  [('ま', ['ma']), ('み', ['mi']), ('む', ['mu']), ('め', ['me']), ('も', ['mo'])],
  [('や', ['ya']), ('ゆ', ['yu']), ('よ', ['yo'])],
  [('ら', ['ra']), ('り', ['ri']), ('る', ['ru']), ('れ', ['re']), ('ろ', ['ro'])],
  [('わ', ['wa']), ('を', ['wo', 'o']), ('ん', ['n', 'nn'])],
  [('が', ['ga']), ('ぎ', ['gi']), ('ぐ', ['gu']), ('げ', ['ge']), ('ご', ['go'])],
  [('ざ', ['za']), ('じ', ['ji', 'zi']), ('ず', ['zu']), ('ぜ', ['ze']), ('ぞ', ['zo'])],
  [('だ', ['da']), ('ぢ', ['ji', 'di']), ('づ', ['zu', 'du']), ('で', ['de']), ('ど', ['do'])],
  [('ば', ['ba']), ('び', ['bi']), ('ぶ', ['bu']), ('べ', ['be']), ('ぼ', ['bo'])],
  [('ぱ', ['pa']), ('ぴ', ['pi']), ('ぷ', ['pu']), ('ぺ', ['pe']), ('ぽ', ['po'])],
];

// En Unicode, chaque katakana est placé exactement 0x60 (96) cases après son
// hiragana : あ = U+3042, ア = U+30A2. On calcule donc les katakana au lieu de
// les recopier.
const int _offsetKatakana = 0x60;

String _toKatakana(String hira) =>
    String.fromCharCodes(hira.runes.map((c) => c + _offsetKatakana));

bool _isKatakana(String s) => s.runes.every((c) => c >= 0x30A0 && c <= 0x30FF);

List<List<Kana>> _buildRows() {
  final rows = <List<Kana>>[];
  var nextId = 0;
  // D'abord toutes les rangées hiragana, puis toutes les rangées katakana.
  for (final katakana in [false, true]) {
    for (final row in _hiraganaRows) {
      rows.add([
        for (final (char, romaji) in row)
          Kana(katakana ? _toKatakana(char) : char, romaji, nextId++),
      ]);
    }
  }
  return rows;
}

/// Les 30 rangées, dans l'ordre où l'appli les introduit (une par jour).
final List<List<Kana>> kanaRows = _buildRows();

/// Les 142 kana à plat, dans l'ordre. `allKana[k.id] == k`.
final List<Kana> allKana = [for (final row in kanaRows) ...row];
