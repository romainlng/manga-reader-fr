// Le titre japonais écrit sur les couvertures dessinées.
//
// Par ordre de préférence :
//   1. celui que l'utilisateur a saisi (Manga.titleJa, MangaFolder.nameJa) ;
//   2. le titre lui-même, s'il est déjà en japonais (fichier importé) ;
//   3. celui de la petite liste ci-dessous, pour les mangas les plus connus ;
//   4. à défaut, le numéro du tome en japonais : 第三巻 (« tome 3 »).
// Dart pur : testé par test/japanese_titles_test.dart.

import 'library.dart';

final _japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');

bool hasJapanese(String s) => _japanese.hasMatch(s);

/// Le titre japonais d'un tome. Un tome rangé profite de celui de son dossier.
String? japaneseTitle(Manga m, {MangaFolder? folder}) =>
    _find(m.titleJa, m.title) ?? (folder == null ? null : _find(folder.nameJa, folder.name));

/// Le titre japonais d'un dossier, sinon celui du premier de ses [tomes] qui
/// en a un.
String? folderJapaneseTitle(MangaFolder f, Iterable<Manga> tomes) =>
    _find(f.nameJa, f.name) ?? tomes.map((m) => _find(m.titleJa, m.title)).nonNulls.firstOrNull;

String? _find(String? saved, String title) {
  if (saved != null && saved.trim().isNotEmpty) return saved.trim();
  if (hasJapanese(title)) return title;
  return _known[_key(title)];
}

/// Titre sans accents, ponctuation, majuscules ni article, pour la recherche.
String _key(String s) {
  const from = 'àâäçéèêëîïôöûùüōū', to = 'aaaceeeeiioouuuou';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b
      .toString()
      .replaceAll('’', "'")
      .replaceFirst(RegExp(r"^(the |les |le |la |l')"), '')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');
}

/// « tome 3 » en japonais : 第三巻.
String volumeInJapanese(int n) => '第${kanjiNumber(n)}巻';

/// 1 à 999 en kanji (104 → 百四) ; en chiffres au-delà.
String kanjiNumber(int n) {
  if (n < 1 || n > 999) return '$n';
  const digits = ['', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  // « Un » ne s'écrit pas devant dix et cent : 十, 百.
  String part(int d, String unit) => d == 0 ? '' : '${d == 1 ? '' : digits[d]}$unit';
  return part(n ~/ 100, '百') + part(n ~/ 10 % 10, '十') + digits[n % 10];
}

/// Titres français, anglais ou romanisés (passés par [_key]) → japonais.
const _known = {
  '20thcenturyboys': '20世紀少年',
  'akira': 'アキラ',
  'assassinationclassroom': '暗殺教室',
  'astroboy': '鉄腕アトム',
  'attackontitan': '進撃の巨人',
  'attaquedestitans': '進撃の巨人',
  'shingekinokyojin': '進撃の巨人',
  'bakuman': 'バクマン。',
  'berserk': 'ベルセルク',
  'blackclover': 'ブラッククローバー',
  'bleach': 'ブリーチ',
  'blueexorcist': '青の祓魔師',
  'bluelock': 'ブルーロック',
  'cardcaptorsakura': 'カードキャプターさくら',
  'carnetsdelapothicaire': '薬屋のひとりごと',
  'chainsawman': 'チェンソーマン',
  'chevaliersduzodiaque': '聖闘士星矢',
  'saintseiya': '聖闘士星矢',
  'cityhunter': 'シティーハンター',
  'dandadan': 'ダンダダン',
  'deathnote': 'デスノート',
  'demonslayer': '鬼滅の刃',
  'kimetsunoyaiba': '鬼滅の刃',
  'detectiveconan': '名探偵コナン',
  'doraemon': 'ドラえもん',
  'dragonball': 'ドラゴンボール',
  'drstone': 'ドクターストーン',
  'fairytail': 'フェアリーテイル',
  'foodwars': '食戟のソーマ',
  'frieren': '葬送のフリーレン',
  'fruitsbasket': 'フルーツバスケット',
  'fullmetalalchemist': '鋼の錬金術師',
  'haikyu': 'ハイキュー!!',
  'haikyuu': 'ハイキュー!!',
  'hunterxhunter': 'ハンター×ハンター',
  'inuyasha': '犬夜叉',
  'jojosbizarreadventure': 'ジョジョの奇妙な冒険',
  'jujutsukaisen': '呪術廻戦',
  'kaijun8': '怪獣8号',
  'kingdom': 'キングダム',
  'madeinabyss': 'メイドインアビス',
  'monster': 'モンスター',
  'myheroacademia': '僕のヒーローアカデミア',
  'nana': 'ナナ',
  'naruto': 'ナルト',
  'noragami': 'ノラガミ',
  'onepiece': 'ワンピース',
  'onepunchman': 'ワンパンマン',
  'promisedneverland': '約束のネバーランド',
  'sailormoon': '美少女戦士セーラームーン',
  'silentvoice': '聲の形',
  'slamdunk': 'スラムダンク',
  'spyxfamily': 'スパイファミリー',
  'tokyoghoul': '東京喰種',
  'tokyorevengers': '東京卍リベンジャーズ',
  'vagabond': 'バガボンド',
  'vinlandsaga': 'ヴィンランド・サガ',
  'yotsuba': 'よつばと！',
};
