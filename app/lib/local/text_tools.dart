// Petits traitements de texte autour des modèles, sur le téléphone.
//
// Chaque fonction a sa jumelle Python dans server/mobile/reference.py ; le
// script d'export vérifie sur le PC que les deux donnent le même résultat
// que les bibliothèques d'origine. Mêmes exemples dans les tests des deux
// côtés (test/text_tools_test.dart et tests/test_mobile_reference.py).
//
// Dart pur.

// ---------------------------------------------------------------- kana

bool isKatakana(String c) {
  final o = c.codeUnitAt(0);
  return (o >= 0x30A1 && o <= 0x30FA) || o == 0x30FC; // ァ…ヺ et ー
}

bool isHiragana(String c) {
  final o = c.codeUnitAt(0);
  return o >= 0x3041 && o <= 0x3096;
}

/// Kanji courants (et le signe de répétition 々).
bool isKanji(String c) {
  final o = c.codeUnitAt(0);
  return (o >= 0x4E00 && o <= 0x9FFF) || o == 0x3005;
}

bool isAllKana(String s) => s.split('').every((c) => isHiragana(c) || isKatakana(c));

/// Katakana -> hiragana (ア -> あ) ; le reste ne change pas.
String toHiragana(String s) => String.fromCharCodes(s.codeUnits.map(
    (o) => o >= 0x30A1 && o <= 0x30F6 ? o - 0x60 : o));

const _punctuation = ' \t\n\r　。、，．・！？!?…‥「」『』（）()〈〉《》【】［］[]～〜―—-♪♡♥☆★“”"\'.,:：;；/／*＊';

/// Signes qui ne sont pas des mots (comme « ponctuation » chez Sudachi).
bool isPunctuation(String c) => _punctuation.contains(c);

// ---------------------------------------------------------------- OCR

/// Numéros -> texte : on saute les jetons spéciaux ([CLS], [SEP]…).
String ocrDecode(List<int> ids, List<String> vocab, Set<int> special) => [
      for (final i in ids)
        if (!special.contains(i) && i < vocab.length)
          vocab[i].startsWith('##') ? vocab[i].substring(2) : vocab[i],
    ].join();

/// Même nettoyage que manga_ocr.ocr.post_process : espaces retirés,
/// « … » -> « ... », suites de points, puis latin en pleine chasse.
String ocrPostprocess(String text) {
  var t = text.replaceAll(RegExp(r'\s+'), '').replaceAll('…', '...');
  t = t.replaceAllMapped(RegExp(r'[・.]{2,}'), (m) => '.' * m[0]!.length);
  return String.fromCharCodes(t.codeUnits.map((o) => o >= 0x21 && o <= 0x7E ? o + 0xFEE0 : o));
}

// ---------------------------------------------------------------- traduction

final _repeats = RegExp(r'([…‥・ー～〜!！?？])\1{2,}');

/// Copie de server.translate.clean_for_translation : espaces retirés, suites
/// de 3 signes identiques ou plus réduites à 2.
String cleanForTranslation(String text) =>
    text.replaceAll(RegExp(r'\s+'), '').replaceAllMapped(_repeats, (m) => '${m[1]}${m[1]}');

/// Une petite partie de la normalisation NFKC de SentencePiece, celle qui
/// compte pour les bulles : latin pleine chasse -> ASCII, … -> ...
String spmNormalize(String text) {
  final b = StringBuffer();
  for (final r in text.runes) {
    if (r >= 0xFF01 && r <= 0xFF5E) {
      b.writeCharCode(r - 0xFEE0);
    } else if (r == 0x3000) {
      b.write(' ');
    } else if (r == 0x2026) {
      b.write('...');
    } else if (r == 0x2025) {
      b.write('..');
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

const unkPenalty = 10.0;

/// Découpage SentencePiece « unigram » (celui d'opus-mt) : parmi toutes les
/// façons de couper le texte en morceaux connus, celle dont la somme des
/// scores est la plus haute (algorithme de Viterbi). null = caractère
/// inconnu (`<unk>`). Voir server/mobile/reference.py pour le détail.
List<String?> unigramPieces(String text, Map<String, double> scores, {int? maxPieceLength}) {
  // On travaille sur les caractères Unicode (runes), pas les unités UTF-16.
  final chars = '▁${spmNormalize(text).trim().replaceAll(' ', '▁')}'.runes
      .map(String.fromCharCode)
      .toList();
  final n = chars.length;
  final maxLen = maxPieceLength ??
      scores.keys.fold<int>(1, (m, p) => p.runes.length > m ? p.runes.length : m);
  final unk = (scores.isEmpty ? 0.0 : scores.values.reduce((a, b) => a < b ? a : b)) - unkPenalty;
  final best = List<double>.filled(n + 1, double.negativeInfinity)..[0] = 0;
  final backStart = List<int>.filled(n + 1, 0);
  final backPiece = List<String?>.filled(n + 1, null);
  for (var i = 0; i < n; i++) {
    if (best[i] == double.negativeInfinity) continue;
    var foundSingle = false;
    final buf = StringBuffer();
    for (var len = 1; len <= maxLen && i + len <= n; len++) {
      buf.write(chars[i + len - 1]);
      final piece = buf.toString();
      final s = scores[piece];
      if (s == null) continue;
      if (len == 1) foundSingle = true;
      if (best[i] + s > best[i + len]) {
        best[i + len] = best[i] + s;
        backStart[i + len] = i;
        backPiece[i + len] = piece;
      }
    }
    if (!foundSingle && best[i] + unk > best[i + 1]) {
      best[i + 1] = best[i] + unk;
      backStart[i + 1] = i;
      backPiece[i + 1] = null;
    }
  }
  final pieces = <String?>[];
  for (var i = n; i > 0; i = backStart[i]) {
    pieces.add(backPiece[i]);
  }
  final merged = <String?>[];
  for (final p in pieces.reversed) {
    if (p == null && merged.isNotEmpty && merged.last == null) continue;
    merged.add(p);
  }
  return merged;
}

/// Texte japonais -> numéros pour l'encodeur, terminés par </s>.
List<int> marianEncode(String text, Map<String, double> scores, Map<String, int> vocab,
        {required int unkId, required int eosId, int? maxPieceLength}) =>
    [
      for (final p in unigramPieces(text, scores, maxPieceLength: maxPieceLength))
        p == null ? unkId : vocab[p] ?? unkId,
      eosId,
    ];

/// Numéros -> français : « ▁ » marque le début d'un mot (une espace).
String marianDecode(List<int> ids, List<String> tokens, Set<int> special) => [
      for (final i in ids)
        if (!special.contains(i) && i < tokens.length) tokens[i],
    ].join().replaceAll('▁', ' ').trim();

/// Chiffre arabe, en demi ou pleine chasse (3, ３).
bool isDigit(String c) {
  final u = c.codeUnitAt(0);
  return (u >= 0x30 && u <= 0x39) || (u >= 0xFF10 && u <= 0xFF19);
}
