// Les 80 kanji de 1re année d'école japonaise, en 10 leçons de 8.
//
// Dart pur (testé par test/course_test.dart). Pour chaque kanji : son sens,
// ses lectures (on = lecture venue du chinois, écrite en katakana ; kun =
// lecture japonaise, écrite en hiragana) et un mot d'exemple courant. Les
// exemples n'utilisent, autant que possible, que des kanji déjà vus.
//
// Lectures : seules les plus utiles sont gardées. Entre parenthèses, les kana
// qui suivent le kanji dans le mot (okurigana) : た(つ) = 立つ.

import 'dart:math' as math;

class KanjiInfo {
  const KanjiInfo(this.kanji, this.meaning, this.on, this.kun, this.example, this.exampleReading, this.exampleMeaning);

  final String kanji;
  final String meaning; // sens en français
  final String on; // lectures on, en katakana (vide si aucune d'usage courant)
  final String kun; // lectures kun, en hiragana (vide si aucune)
  final String example; // mot d'exemple
  final String exampleReading;
  final String exampleMeaning;
}

class KanjiLesson {
  const KanjiLesson(this.title, this.kanji);

  final String title;
  final List<KanjiInfo> kanji;

  String get chars => kanji.map((k) => k.kanji).join();
}

const kanjiLessons = <KanjiLesson>[
  KanjiLesson('Les nombres de 1 à 8', [
    KanjiInfo('一', 'un', 'イチ', 'ひと(つ)', '一つ', 'ひとつ', 'un (objet)'),
    KanjiInfo('二', 'deux', 'ニ', 'ふた(つ)', '二つ', 'ふたつ', 'deux (objets)'),
    KanjiInfo('三', 'trois', 'サン', 'みっ(つ)', '三つ', 'みっつ', 'trois (objets)'),
    KanjiInfo('四', 'quatre', 'シ', 'よん、よっ(つ)', '四つ', 'よっつ', 'quatre (objets)'),
    KanjiInfo('五', 'cinq', 'ゴ', 'いつ(つ)', '五つ', 'いつつ', 'cinq (objets)'),
    KanjiInfo('六', 'six', 'ロク', 'むっ(つ)', '六つ', 'むっつ', 'six (objets)'),
    KanjiInfo('七', 'sept', 'シチ', 'なな(つ)', '七つ', 'ななつ', 'sept (objets)'),
    KanjiInfo('八', 'huit', 'ハチ', 'やっ(つ)', '八つ', 'やっつ', 'huit (objets)'),
  ]),
  KanjiLesson('Les grands nombres et le temps', [
    KanjiInfo('九', 'neuf', 'キュウ、ク', 'ここの(つ)', '九つ', 'ここのつ', 'neuf (objets)'),
    KanjiInfo('十', 'dix', 'ジュウ', 'とお', '十日', 'とおか', 'le 10 du mois, dix jours'),
    KanjiInfo('百', 'cent', 'ヒャク', '', '三百', 'さんびゃく', 'trois cents'),
    KanjiInfo('千', 'mille', 'セン', 'ち', '千円', 'せんえん', 'mille yens'),
    KanjiInfo('円', 'yen ; rond', 'エン', 'まる(い)', '百円', 'ひゃくえん', 'cent yens'),
    KanjiInfo('年', 'année', 'ネン', 'とし', '一年', 'いちねん', 'un an'),
    KanjiInfo('月', 'lune ; mois', 'ゲツ、ガツ', 'つき', '一月', 'いちがつ', 'janvier'),
    KanjiInfo('日', 'soleil ; jour', 'ニチ、ジツ', 'ひ、か', '三日', 'みっか', 'le 3 du mois, trois jours'),
  ]),
  KanjiLesson('La nature', [
    KanjiInfo('山', 'montagne', 'サン', 'やま', '山', 'やま', 'la montagne'),
    KanjiInfo('川', 'rivière', 'セン', 'かわ', '川', 'かわ', 'la rivière'),
    KanjiInfo('田', 'rizière', 'デン', 'た', '田んぼ', 'たんぼ', 'la rizière'),
    KanjiInfo('土', 'terre, sol', 'ド、ト', 'つち', '土日', 'どにち', 'le week-end (samedi et dimanche)'),
    KanjiInfo('石', 'pierre', 'セキ', 'いし', '石', 'いし', 'la pierre'),
    KanjiInfo('木', 'arbre ; bois', 'モク、ボク', 'き', '木', 'き', 'l’arbre'),
    KanjiInfo('林', 'bois (petite forêt)', 'リン', 'はやし', '林', 'はやし', 'le bois, le bosquet'),
    KanjiInfo('森', 'forêt', 'シン', 'もり', '森', 'もり', 'la forêt'),
  ]),
  KanjiLesson('Le ciel et les éléments', [
    KanjiInfo('火', 'feu', 'カ', 'ひ', '火山', 'かざん', 'le volcan'),
    KanjiInfo('水', 'eau', 'スイ', 'みず', '水', 'みず', 'l’eau'),
    KanjiInfo('金', 'or ; argent (monnaie)', 'キン、コン', 'かね', 'お金', 'おかね', 'l’argent'),
    KanjiInfo('天', 'ciel ; paradis', 'テン', 'あま', '天気', 'てんき', 'la météo, le temps qu’il fait'),
    KanjiInfo('空', 'ciel ; vide', 'クウ', 'そら、あ(く)', '空', 'そら', 'le ciel'),
    KanjiInfo('雨', 'pluie', 'ウ', 'あめ', '雨', 'あめ', 'la pluie'),
    KanjiInfo('気', 'esprit, énergie', 'キ、ケ', '', '空気', 'くうき', 'l’air'),
    KanjiInfo('夕', 'soir', 'セキ', 'ゆう', '夕日', 'ゆうひ', 'le soleil couchant'),
  ]),
  KanjiLesson('Les gens', [
    KanjiInfo('人', 'personne', 'ジン、ニン', 'ひと', '三人', 'さんにん', 'trois personnes'),
    KanjiInfo('子', 'enfant', 'シ、ス', 'こ', '子ども', 'こども', 'l’enfant'),
    KanjiInfo('女', 'femme', 'ジョ、ニョ', 'おんな', '女の子', 'おんなのこ', 'la fille'),
    KanjiInfo('男', 'homme', 'ダン、ナン', 'おとこ', '男の子', 'おとこのこ', 'le garçon'),
    KanjiInfo('王', 'roi', 'オウ', '', '王子', 'おうじ', 'le prince'),
    KanjiInfo('名', 'nom', 'メイ、ミョウ', 'な', '名人', 'めいじん', 'le maître, l’expert'),
    KanjiInfo('先', 'avant ; devant', 'セン', 'さき', '先', 'さき', 'le bout, ce qui est devant'),
    KanjiInfo('生', 'vie ; naître', 'セイ、ショウ', 'い(きる)、う(まれる)', '先生', 'せんせい', 'le professeur'),
  ]),
  KanjiLesson('Le corps', [
    KanjiInfo('口', 'bouche', 'コウ、ク', 'くち', '人口', 'じんこう', 'la population'),
    KanjiInfo('目', 'œil', 'モク', 'め', '目', 'め', 'l’œil'),
    KanjiInfo('耳', 'oreille', 'ジ', 'みみ', '耳', 'みみ', 'l’oreille'),
    KanjiInfo('手', 'main', 'シュ', 'て', '手', 'て', 'la main'),
    KanjiInfo('足', 'pied, jambe ; suffire', 'ソク', 'あし、た(りる)', '足', 'あし', 'le pied, la jambe'),
    KanjiInfo('力', 'force', 'リョク、リキ', 'ちから', '力', 'ちから', 'la force'),
    KanjiInfo('立', 'se lever, debout', 'リツ', 'た(つ)', '立つ', 'たつ', 'se lever, se tenir debout'),
    KanjiInfo('見', 'voir', 'ケン', 'み(る)', '見る', 'みる', 'voir, regarder'),
  ]),
  KanjiLesson('Les positions', [
    KanjiInfo('上', 'dessus ; monter', 'ジョウ', 'うえ、あ(がる)', '上手', 'じょうず', 'doué, habile'),
    KanjiInfo('下', 'dessous ; descendre', 'カ、ゲ', 'した、さ(がる)', '下手', 'へた', 'maladroit, pas doué'),
    KanjiInfo('中', 'milieu ; dedans', 'チュウ', 'なか', '中', 'なか', 'l’intérieur, le milieu'),
    KanjiInfo('大', 'grand', 'ダイ、タイ', 'おお(きい)', '大きい', 'おおきい', 'grand'),
    KanjiInfo('小', 'petit', 'ショウ', 'ちい(さい)、こ', '小さい', 'ちいさい', 'petit'),
    KanjiInfo('右', 'droite', 'ウ、ユウ', 'みぎ', '右手', 'みぎて', 'la main droite'),
    KanjiInfo('左', 'gauche', 'サ', 'ひだり', '左足', 'ひだりあし', 'le pied gauche'),
    KanjiInfo('出', 'sortir', 'シュツ', 'で(る)、だ(す)', '出口', 'でぐち', 'la sortie'),
  ]),
  KanjiLesson('Les couleurs et les choses', [
    KanjiInfo('白', 'blanc', 'ハク', 'しろ', '白い', 'しろい', 'blanc'),
    KanjiInfo('青', 'bleu', 'セイ', 'あお', '青い', 'あおい', 'bleu'),
    KanjiInfo('赤', 'rouge', 'セキ', 'あか', '赤い', 'あかい', 'rouge'),
    KanjiInfo('玉', 'boule, bille', 'ギョク', 'たま', '目玉', 'めだま', 'le globe oculaire'),
    KanjiInfo('貝', 'coquillage', '', 'かい', '貝', 'かい', 'le coquillage'),
    KanjiInfo('糸', 'fil', 'シ', 'いと', '糸', 'いと', 'le fil'),
    KanjiInfo('竹', 'bambou', 'チク', 'たけ', '竹', 'たけ', 'le bambou'),
    KanjiInfo('花', 'fleur', 'カ', 'はな', '花火', 'はなび', 'le feu d’artifice'),
  ]),
  KanjiLesson('L’école', [
    KanjiInfo('学', 'étudier', 'ガク', 'まな(ぶ)', '学生', 'がくせい', 'l’étudiant'),
    KanjiInfo('校', 'école', 'コウ', '', '学校', 'がっこう', 'l’école'),
    KanjiInfo('文', 'phrase, texte', 'ブン、モン', 'ふみ', '文', 'ぶん', 'la phrase'),
    KanjiInfo('字', 'caractère, lettre', 'ジ', '', '文字', 'もじ', 'la lettre, le caractère'),
    KanjiInfo('本', 'livre ; origine', 'ホン', 'もと', '日本', 'にほん', 'le Japon'),
    KanjiInfo('音', 'son', 'オン', 'おと、ね', '足音', 'あしおと', 'le bruit de pas'),
    KanjiInfo('休', 'se reposer', 'キュウ', 'やす(む)', '休み', 'やすみ', 'la pause, les vacances'),
    KanjiInfo('入', 'entrer', 'ニュウ', 'はい(る)、い(る)', '入口', 'いりぐち', 'l’entrée'),
  ]),
  KanjiLesson('La ville et la campagne', [
    KanjiInfo('町', 'ville (quartier)', 'チョウ', 'まち', '町', 'まち', 'la ville, le quartier'),
    KanjiInfo('村', 'village', 'ソン', 'むら', '村', 'むら', 'le village'),
    KanjiInfo('車', 'voiture ; roue', 'シャ', 'くるま', '車', 'くるま', 'la voiture'),
    KanjiInfo('虫', 'insecte', 'チュウ', 'むし', '虫', 'むし', 'l’insecte'),
    KanjiInfo('犬', 'chien', 'ケン', 'いぬ', '子犬', 'こいぬ', 'le chiot'),
    KanjiInfo('草', 'herbe', 'ソウ', 'くさ', '草', 'くさ', 'l’herbe'),
    KanjiInfo('早', 'tôt ; rapide', 'ソウ', 'はや(い)', '早い', 'はやい', 'tôt, rapide'),
    KanjiInfo('正', 'juste, correct', 'セイ、ショウ', 'ただ(しい)', '正月', 'しょうがつ', 'le Nouvel An'),
  ]),
];

/// Les kanji appris : ceux des leçons terminées.
Set<String> kanjiOfLessons(Iterable<int> done) => {
  for (final i in done)
    if (i >= 0 && i < kanjiLessons.length) ...kanjiLessons[i].kanji.map((k) => k.kanji),
};

// ------------------------------------------------------------------ quiz

/// Une question du quiz de fin de leçon : 4 réponses, une seule juste.
class QuizQuestion {
  const QuizQuestion({required this.prompt, required this.shown, required this.choices, required this.answer, this.japaneseChoices = false});

  final String prompt; // « Que veut dire ce kanji ? »
  final String shown; // le kanji ou le mot montré en grand
  final List<String> choices;
  final String answer;
  final bool japaneseChoices; // réponses en kana (police japonaise, plus grande)
}

/// Le quiz d'une leçon : pour chaque kanji, son sens, puis la lecture de son
/// mot d'exemple. Les mauvaises réponses sont tirées des autres kanji (sens)
/// et des autres mots de la leçon (lectures). [rng] : pour des tests
/// reproductibles.
List<QuizQuestion> buildQuiz(int lesson, math.Random rng) {
  final kanji = kanjiLessons[lesson].kanji;
  final allMeanings = [for (final l in kanjiLessons) for (final k in l.kanji) k.meaning];
  List<String> pick(String answer, List<String> pool) {
    final others = pool.where((p) => p != answer).toSet().toList()..shuffle(rng);
    return [answer, ...others.take(3)]..shuffle(rng);
  }

  final questions = [
    for (final k in kanji) ...[
      QuizQuestion(prompt: 'Que veut dire ce kanji ?', shown: k.kanji, choices: pick(k.meaning, allMeanings), answer: k.meaning),
      QuizQuestion(
        prompt: 'Comment se lit ce mot ?',
        shown: k.example,
        choices: pick(k.exampleReading, [for (final o in kanji) o.exampleReading]),
        answer: k.exampleReading,
        japaneseChoices: true,
      ),
    ],
  ];
  return questions..shuffle(rng);
}
