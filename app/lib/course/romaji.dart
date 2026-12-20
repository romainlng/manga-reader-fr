// Saisie en romaji : l'élève tape avec son clavier habituel, l'appli écrit
// en hiragana au fur et à mesure (« tabemasu » -> たべます), comme le clavier
// japonais d'un ordinateur. Pas de clavier japonais à installer.
//
// Règles (celles des claviers japonais) :
//  - une consonne doublée donne un petit っ : « kitte » -> きって, de même
//    « tch » : « matcha » -> まっちゃ ;
//  - « n » devant une consonne donne ん ; « nn » ou « n' » aussi
//    (« kon'ya » -> こんや, sinon « konya » -> こにゃ). « konnichiha » donne
//    こんにちは : un « nn » suivi d'une voyelle se lit ん + « n… ». Un « n »
//    final reste une lettre tant que la saisie n'est pas finie (on tape
//    peut-être « na ») ;
//  - les particules s'écrivent comme au clavier : は = « ha », を = « wo »,
//    へ = « he ». answerMatch accepte aussi わ / お / え, en le signalant ;
//  - « - » donne le trait d'allongement ー (ラーメン = « ra-men »).
//
// Dart pur (testé par test/romaji_test.dart).

const _table = <String, String>{
  'a': 'あ',
  'i': 'い',
  'u': 'う',
  'e': 'え',
  'o': 'お',
  'ka': 'か',
  'ki': 'き',
  'ku': 'く',
  'ke': 'け',
  'ko': 'こ',
  'sa': 'さ',
  'si': 'し',
  'shi': 'し',
  'su': 'す',
  'se': 'せ',
  'so': 'そ',
  'ta': 'た',
  'ti': 'ち',
  'chi': 'ち',
  'tu': 'つ',
  'tsu': 'つ',
  'te': 'て',
  'to': 'と',
  'na': 'な',
  'ni': 'に',
  'nu': 'ぬ',
  'ne': 'ね',
  'no': 'の',
  'ha': 'は',
  'hi': 'ひ',
  'hu': 'ふ',
  'fu': 'ふ',
  'he': 'へ',
  'ho': 'ほ',
  'ma': 'ま',
  'mi': 'み',
  'mu': 'む',
  'me': 'め',
  'mo': 'も',
  'ya': 'や',
  'yu': 'ゆ',
  'yo': 'よ',
  'ra': 'ら',
  'ri': 'り',
  'ru': 'る',
  're': 'れ',
  'ro': 'ろ',
  'wa': 'わ',
  'wo': 'を',
  'ga': 'が',
  'gi': 'ぎ',
  'gu': 'ぐ',
  'ge': 'げ',
  'go': 'ご',
  'za': 'ざ',
  'zi': 'じ',
  'ji': 'じ',
  'zu': 'ず',
  'ze': 'ぜ',
  'zo': 'ぞ',
  'da': 'だ',
  'di': 'ぢ',
  'du': 'づ',
  'de': 'で',
  'do': 'ど',
  'ba': 'ば',
  'bi': 'び',
  'bu': 'ぶ',
  'be': 'べ',
  'bo': 'ぼ',
  'pa': 'ぱ',
  'pi': 'ぴ',
  'pu': 'ぷ',
  'pe': 'ぺ',
  'po': 'ぽ',
  'kya': 'きゃ',
  'kyu': 'きゅ',
  'kyo': 'きょ',
  'sha': 'しゃ',
  'shu': 'しゅ',
  'sho': 'しょ',
  'she': 'しぇ',
  'sya': 'しゃ',
  'syu': 'しゅ',
  'syo': 'しょ',
  'cha': 'ちゃ',
  'chu': 'ちゅ',
  'cho': 'ちょ',
  'che': 'ちぇ',
  'tya': 'ちゃ',
  'tyu': 'ちゅ',
  'tyo': 'ちょ',
  'nya': 'にゃ',
  'nyu': 'にゅ',
  'nyo': 'にょ',
  'hya': 'ひゃ',
  'hyu': 'ひゅ',
  'hyo': 'ひょ',
  'mya': 'みゃ',
  'myu': 'みゅ',
  'myo': 'みょ',
  'rya': 'りゃ',
  'ryu': 'りゅ',
  'ryo': 'りょ',
  'gya': 'ぎゃ',
  'gyu': 'ぎゅ',
  'gyo': 'ぎょ',
  'ja': 'じゃ',
  'ju': 'じゅ',
  'jo': 'じょ',
  'je': 'じぇ',
  'jya': 'じゃ',
  'jyu': 'じゅ',
  'jyo': 'じょ',
  'zya': 'じゃ',
  'zyu': 'じゅ',
  'zyo': 'じょ',
  'bya': 'びゃ',
  'byu': 'びゅ',
  'byo': 'びょ',
  'pya': 'ぴゃ',
  'pyu': 'ぴゅ',
  'pyo': 'ぴょ',
  'fa': 'ふぁ',
  'fi': 'ふぃ',
  'fe': 'ふぇ',
  'fo': 'ふぉ',
  'xa': 'ぁ',
  'xi': 'ぃ',
  'xu': 'ぅ',
  'xe': 'ぇ',
  'xo': 'ぉ',
  'xya': 'ゃ',
  'xyu': 'ゅ',
  'xyo': 'ょ',
  'xtu': 'っ',
  'xtsu': 'っ',
};

const _vowels = 'aeiou';

/// Convertit du romaji en hiragana. Ce qui n'est pas du romaji (espaces,
/// ponctuation, kana déjà tapés) passe tel quel. [finished] : la saisie est
/// finie, un « n » final devient ん.
String romajiToKana(String input, {bool finished = false}) {
  final s = input.toLowerCase();
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final ch = s[i];
    final next = i + 1 < s.length ? s[i + 1] : null;
    if (ch == '-') {
      out.write('ー');
      i++;
      continue;
    }
    if (ch == 'n') {
      if (next == "'") {
        out.write('ん');
        i += 2;
        continue;
      }
      if (next == 'n') {
        // « konnichiha » : ん puis « ni » ; « konnbanha » : « nn » = ん.
        final after = i + 2 < s.length ? s[i + 2] : null;
        final nStartsSyllable = after != null && (_vowels.contains(after) || after == 'y');
        out.write('ん');
        i += nStartsSyllable ? 1 : 2;
        continue;
      }
      if (next == null) {
        out.write(finished ? 'ん' : 'n');
        i++;
        continue;
      }
      if (!_vowels.contains(next) && next != 'y') {
        out.write('ん');
        i++;
        continue;
      }
    }
    // Consonne doublée (sauf n) : petit っ, la seconde consonne reste.
    // « tch » aussi : « matcha » -> まっちゃ.
    if (ch == 't' && next == 'c' && i + 2 < s.length && s[i + 2] == 'h') {
      out.write('っ');
      i++;
      continue;
    }
    if (next == ch && _isLetter(ch) && !_vowels.contains(ch)) {
      out.write('っ');
      i++;
      continue;
    }
    String? hit;
    var len = 0;
    for (var l = 4; l >= 1; l--) {
      if (i + l > s.length) continue;
      final k = _table[s.substring(i, i + l)];
      if (k != null) {
        hit = k;
        len = l;
        break;
      }
    }
    if (hit != null) {
      out.write(hit);
      i += len;
    } else {
      out.write(input[i]); // lettre en attente (« k » de « ka ») ou autre signe
      i++;
    }
  }
  return out.toString();
}

bool _isLetter(String ch) => ch.compareTo('a') >= 0 && ch.compareTo('z') <= 0;

/// Katakana -> hiragana (トイレ -> といれ), pour comparer sans tenir compte
/// de l'écriture.
String toHiragana(String s) => String.fromCharCodes(s.runes.map((r) => r >= 0x30A1 && r <= 0x30F6 ? r - 0x60 : r));

/// Retire espaces et ponctuation, passe en hiragana.
String normalizeKana(String s) => toHiragana(s).replaceAll(RegExp(r'[\s。、．，,.!?！？「」…〜~]'), '');

/// Résultat d'une réponse tapée.
enum AnswerMatch {
  exact,

  /// Juste, mais une particule est écrite comme elle se prononce (わ au lieu
  /// de は, お au lieu de を, え au lieu de へ).
  particleSpelling,
  wrong,
}

/// Compare une réponse tapée (en kana) aux réponses acceptées.
AnswerMatch answerMatch(String typed, List<String> accepted) {
  final t = normalizeKana(romajiToKana(typed, finished: true));
  if (t.isEmpty) return AnswerMatch.wrong;
  final answers = accepted.map(normalizeKana).toList();
  if (answers.contains(t)) return AnswerMatch.exact;
  String loose(String s) => s.replaceAll('は', 'わ').replaceAll('を', 'お').replaceAll('へ', 'え');
  if (answers.any((a) => loose(a) == loose(t))) return AnswerMatch.particleSpelling;
  return AnswerMatch.wrong;
}
