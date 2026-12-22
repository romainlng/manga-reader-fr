// Le mode d'emploi des 80 kanji du cours : comment on les lit et les emploie,
// et deux mots de plus que celui de la leçon. Montré dans la fiche d'un kanji
// (screens/kanji_screen.dart).
//
// Textes écrits pour Yonde par une IA (Claude). Lectures des mots comparées à
// celles de Sudachi. Dart pur (testé par test/collection_test.dart).

class KanjiNote {
  const KanjiNote(this.usage, this.words);

  final String usage;

  /// (mot, lecture, sens)
  final List<(String, String, String)> words;
}

const kanjiNotes = <String, KanjiNote>{
  '一': KanjiNote(
    'Pour compter des objets, on dit ひとつ. Devant un autre kanji (一年, 一月), on dit plutôt いち. Attention, « une personne » se lit autrement : ひとり.',
    [('一人', 'ひとり', 'une personne, seul'), ('一番', 'いちばん', 'le premier, le plus')],
  ),
  '二': KanjiNote('Même logique que 一 : ふたつ pour des objets, に dans les mots composés. « Deux personnes » se dit ふたり.', [
    ('二人', 'ふたり', 'deux personnes'),
    ('二月', 'にがつ', 'février'),
  ]),
  '三': KanjiNote(
    'みっつ pour des objets, さん presque partout ailleurs. Devant certains mots, le son qui suit change : 三百 se lit さんびゃく.',
    [('三人', 'さんにん', 'trois personnes'), ('三月', 'さんがつ', 'mars')],
  ),
  '四': KanjiNote(
    'On évite souvent し, qui se prononce comme « la mort » (死). On dit よん pour compter, mais し pour le mois d’avril.',
    [('四月', 'しがつ', 'avril'), ('四人', 'よにん', 'quatre personnes')],
  ),
  '五': KanjiNote('ご dans les mots composés, いつつ pour des objets. C’est l’un des chiffres les plus réguliers.', [
    ('五月', 'ごがつ', 'mai'),
    ('五日', 'いつか', 'le 5 du mois, cinq jours'),
  ]),
  '六': KanjiNote('ろく le plus souvent, むっつ pour des objets. Devant 百, le son se resserre : 六百 se lit ろっぴゃく.', [
    ('六月', 'ろくがつ', 'juin'),
    ('六百', 'ろっぴゃく', 'six cents'),
  ]),
  '七': KanjiNote(
    'Deux lectures vivantes : なな pour compter, しち dans quelques mots comme 七月. Dans le doute, なな est mieux compris.',
    [('七月', 'しちがつ', 'juillet'), ('七日', 'なのか', 'le 7 du mois, sept jours')],
  ),
  '八': KanjiNote('はち le plus souvent, やっつ pour des objets. Devant 百, il se resserre : 八百 se lit はっぴゃく.', [
    ('八月', 'はちがつ', 'août'),
    ('八百', 'はっぴゃく', 'huit cents'),
  ]),
  '九': KanjiNote('きゅう pour compter, く dans 九月 (septembre) et 九時 (9 heures). Les deux sont à connaître.', [
    ('九月', 'くがつ', 'septembre'),
    ('九時', 'くじ', 'neuf heures'),
  ]),
  '十': KanjiNote('Il construit les dizaines : 二十 = 2 × 10 = 20. Placé avant un chiffre, il s’additionne : 十二 = 12.', [
    ('二十', 'にじゅう', 'vingt'),
    ('十分', 'じゅうぶん', 'suffisant, assez'),
  ]),
  '百': KanjiNote(
    'Il se place après le chiffre, comme en français : 二百 = deux cents. Pour cent tout court, on ne met pas 一.',
    [('二百', 'にひゃく', 'deux cents'), ('百年', 'ひゃくねん', 'cent ans')],
  ),
  '千': KanjiNote('Comme 百 : 二千 = deux mille. Après 三, le son devient ぜん : 三千 se lit さんぜん.', [
    ('二千', 'にせん', 'deux mille'),
    ('三千', 'さんぜん', 'trois mille'),
  ]),
  '円': KanjiNote('Écrit après un prix, il se lit えん : c’est le yen. Avec い, il devient l’adjectif « rond » : 円い.', [
    ('一円', 'いちえん', 'un yen'),
    ('円い', 'まるい', 'rond'),
  ]),
  '年': KanjiNote('Après un nombre, il se lit ねん et compte les années. Seul, とし veut dire « année » ou « âge ».', [
    ('今年', 'ことし', 'cette année'),
    ('来年', 'らいねん', 'l’année prochaine'),
  ]),
  '月': KanjiNote(
    'Seul, c’est la lune : つき. Après un chiffre, がつ donne le nom du mois : 一月 est le « mois 1 », janvier.',
    [('今月', 'こんげつ', 'ce mois-ci'), ('月曜日', 'げつようび', 'lundi')],
  ),
  '日': KanjiNote(
    'Un des kanji aux lectures les plus variées. Seul : ひ (soleil, jour). Dans les dates : にち ou か. Apprends-le mot par mot.',
    [('今日', 'きょう', 'aujourd’hui'), ('日曜日', 'にちようび', 'dimanche')],
  ),
  '山': KanjiNote('Seul, c’est やま. Après le nom d’une montagne, on le lit souvent さん : 富士山 (ふじさん), le mont Fuji.', [
    ('富士山', 'ふじさん', 'le mont Fuji'),
    ('火山', 'かざん', 'le volcan'),
  ]),
  '川': KanjiNote(
    'Presque toujours かわ. Il termine beaucoup de noms de rivières et de familles, avec un son adouci : がわ.',
    [('小川', 'おがわ', 'le ruisseau'), ('川口', 'かわぐち', 'l’embouchure')],
  ),
  '田': KanjiNote('Tu le verras surtout dans les noms de famille : 田中, 山田, 本田. Il s’y lit た ou だ.', [
    ('田中', 'たなか', 'Tanaka (nom de famille)'),
    ('水田', 'すいでん', 'la rizière inondée'),
  ]),
  '土': KanjiNote('Seul, つち désigne la terre qu’on touche. Il sert aussi à écrire samedi : 土曜日.', [
    ('土曜日', 'どようび', 'samedi'),
    ('土地', 'とち', 'le terrain'),
  ]),
  '石': KanjiNote('Seul, いし. Dans un mot composé, せき : 宝石, la pierre précieuse.', [
    ('小石', 'こいし', 'le caillou'),
    ('宝石', 'ほうせき', 'la pierre précieuse'),
  ]),
  '木': KanjiNote(
    'Seul, き veut dire arbre ou bois. もく dans 木曜日 (jeudi). Il apparaît comme élément dans beaucoup de kanji de plantes et d’objets en bois.',
    [('木曜日', 'もくようび', 'jeudi'), ('大木', 'たいぼく', 'le grand arbre')],
  ),
  '林': KanjiNote('Deux arbres côte à côte : un petit bois. À lire はやし quand il est seul, りん en composition.', [
    ('森林', 'しんりん', 'la forêt'),
    ('小林', 'こばやし', 'Kobayashi (nom de famille)'),
  ]),
  '森': KanjiNote('Trois arbres : plus dense que 林, c’est la forêt. Seul, on dit もり. Très courant dans les contes.', [
    ('森林', 'しんりん', 'la forêt'),
    ('青森', 'あおもり', 'Aomori (ville du nord)'),
  ]),
  '火': KanjiNote('Seul, ひ : le feu, la flamme. か dans les mots composés, dont 火曜日 (mardi).', [
    ('火曜日', 'かようび', 'mardi'),
    ('花火', 'はなび', 'le feu d’artifice'),
  ]),
  '水': KanjiNote('みず, c’est l’eau froide ou à température normale ; l’eau chaude a son propre mot, お湯 (おゆ).', [
    ('水曜日', 'すいようび', 'mercredi'),
    ('水中', 'すいちゅう', 'sous l’eau'),
  ]),
  '金': KanjiNote('Avec お devant, お金 (おかね) est l’argent qu’on dépense. きん seul est le métal, l’or.', [
    ('金曜日', 'きんようび', 'vendredi'),
    ('大金', 'たいきん', 'une grosse somme'),
  ]),
  '天': KanjiNote(
    'On le rencontre rarement seul. Retiens surtout 天気 (la météo) et 天才 (le génie), fréquent dans les mangas.',
    [('天才', 'てんさい', 'le génie'), ('天国', 'てんごく', 'le paradis')],
  ),
  '空': KanjiNote('Trois sens à ne pas mélanger : そら (le ciel), から (vide) et あく (se libérer, pour une place).', [
    ('空港', 'くうこう', 'l’aéroport'),
    ('空手', 'からて', 'le karaté'),
  ]),
  '雨': KanjiNote('Seul, あめ. Dans certains mots, il devient あま : 雨戸, le volet. « Il pleut » se dit 雨がふる.', [
    ('大雨', 'おおあめ', 'la forte pluie'),
    ('雨水', 'あまみず', 'l’eau de pluie'),
  ]),
  '気': KanjiNote(
    'Il parle de l’humeur et de l’énergie. On le trouve dans des dizaines d’expressions : 元気 (en forme), 気をつけて (fais attention).',
    [('元気', 'げんき', 'en forme'), ('人気', 'にんき', 'la popularité')],
  ),
  '夕': KanjiNote('Il ne s’emploie presque jamais seul : cherche-le dans 夕方 (la fin d’après-midi) et 夕日.', [
    ('夕方', 'ゆうがた', 'la fin d’après-midi'),
    ('夕食', 'ゆうしょく', 'le dîner'),
  ]),
  '人': KanjiNote('Seul : ひと. Après un pays, じん donne la nationalité (日本人). Après un nombre, にん compte les personnes.', [
    ('日本人', 'にほんじん', 'un Japonais, une Japonaise'),
    ('大人', 'おとな', 'l’adulte'),
  ]),
  '子': KanjiNote('こ veut dire enfant. Il termine aussi beaucoup de prénoms féminins : 花子 (はなこ).', [
    ('女子', 'じょし', 'les filles, les femmes'),
    ('王子', 'おうじ', 'le prince'),
  ]),
  '女': KanjiNote(
    'おんな seul est un peu sec pour parler de quelqu’un : on dit plutôt 女の人 (une femme) ou 女の子 (une fille).',
    [('女の人', 'おんなのひと', 'la femme'), ('女王', 'じょおう', 'la reine')],
  ),
  '男': KanjiNote('Même remarque que pour 女 : dis plutôt 男の人 (un homme) ou 男の子 (un garçon).', [
    ('男の人', 'おとこのひと', 'l’homme'),
    ('男子', 'だんし', 'les garçons, les hommes'),
  ]),
  '王': KanjiNote(
    'Toujours おう ou presque. Fréquent dans les mangas d’aventure : 王様 (おうさま), le roi ; 魔王 (まおう), le roi démon.',
    [('王様', 'おうさま', 'le roi'), ('国王', 'こくおう', 'le roi d’un pays')],
  ),
  '名': KanjiNote('な est le nom ; pour demander le nom de quelqu’un, on dit 名前 (なまえ). めい apparaît dans 有名 (célèbre).', [
    ('名前', 'なまえ', 'le nom, le prénom'),
    ('有名', 'ゆうめい', 'célèbre'),
  ]),
  '先': KanjiNote('Il marque ce qui vient avant ou devant. お先に (おさきに) se dit quand on part avant les autres.', [
    ('先月', 'せんげつ', 'le mois dernier'),
    ('先週', 'せんしゅう', 'la semaine dernière'),
  ]),
  '生': KanjiNote(
    'Le kanji aux lectures les plus nombreuses. N’essaie pas de toutes les apprendre : retiens les mots. いきる : vivre ; うまれる : naître.',
    [('学生', 'がくせい', 'l’étudiant'), ('人生', 'じんせい', 'la vie (d’une personne)')],
  ),
  '口': KanjiNote(
    'くち est la bouche, et par image toute ouverture : 入口 (entrée), 出口 (sortie). Le son devient alors ぐち.',
    [('入口', 'いりぐち', 'l’entrée'), ('出口', 'でぐち', 'la sortie')],
  ),
  '目': KanjiNote('め est l’œil. Après un nombre et un compteur, il donne l’ordre : 二つ目 (ふたつめ), le deuxième.', [
    ('目立つ', 'めだつ', 'se faire remarquer'),
    ('目的', 'もくてき', 'le but'),
  ]),
  '耳': KanjiNote('Presque toujours みみ, seul ou dans un mot. じ reste réservé au vocabulaire médical.', [
    ('耳元', 'みみもと', 'près de l’oreille'),
    ('早耳', 'はやみみ', 'qui sait tout avant les autres'),
  ]),
  '手': KanjiNote(
    'て seul ou dans beaucoup de mots composés. Après un verbe ou une activité, しゅ désigne celui qui la fait : 歌手, le chanteur.',
    [('手紙', 'てがみ', 'la lettre (courrier)'), ('歌手', 'かしゅ', 'le chanteur')],
  ),
  '足': KanjiNote('あし désigne le pied et la jambe. Le verbe 足りる (たりる) veut dire suffire : 足りない, il en manque.', [
    ('足りる', 'たりる', 'suffire'),
    ('手足', 'てあし', 'les bras et les jambes'),
  ]),
  '力': KanjiNote('Seul : ちから. Dans un mot composé : りょく le plus souvent. Ne le confonds pas avec le katakana カ (ka).', [
    ('体力', 'たいりょく', 'l’endurance'),
    ('電力', 'でんりょく', 'l’électricité'),
  ]),
  '立': KanjiNote(
    '立つ (たつ) : être debout, se lever. 立てる (たてる) : mettre debout. Les kana qui suivent font la différence.',
    [('国立', 'こくりつ', 'national'), ('目立つ', 'めだつ', 'se faire remarquer')],
  ),
  '見': KanjiNote(
    'Trois verbes très proches : 見る (regarder), 見える (être visible), 見せる (montrer). Regarde les kana après le kanji.',
    [('見せる', 'みせる', 'montrer'), ('花見', 'はなみ', 'la sortie sous les cerisiers')],
  ),
  '上': KanjiNote(
    'うえ indique la position : つくえの上, sur la table. 上がる (あがる) : monter. 上手 (じょうず) se lit d’une façon à part.',
    [('上着', 'うわぎ', 'la veste'), ('年上', 'としうえ', 'plus âgé')],
  ),
  '下': KanjiNote('Le contraire de 上 : した pour la position, 下がる (さがる) pour descendre. ください s’écrit parfois 下さい.', [
    ('地下', 'ちか', 'le sous-sol'),
    ('年下', 'としした', 'plus jeune'),
  ]),
  '中': KanjiNote(
    'なか : à l’intérieur. Après un nom, ちゅう ou じゅう veut dire « en plein » ou « partout dans » : 世界中, dans le monde entier.',
    [('中学校', 'ちゅうがっこう', 'le collège'), ('一日中', 'いちにちじゅう', 'toute la journée')],
  ),
  '大': KanjiNote('大きい (おおきい) pour la taille. En composition, だい ou たい : 大学 (université), 大切 (important).', [
    ('大学', 'だいがく', 'l’université'),
    ('大好き', 'だいすき', 'adorer'),
  ]),
  '小': KanjiNote('小さい (ちいさい) pour la taille. Devant un nom, il se lit souvent こ : 小鳥, le petit oiseau.', [
    ('小学生', 'しょうがくせい', 'l’écolier'),
    ('小鳥', 'ことり', 'le petit oiseau'),
  ]),
  '右': KanjiNote('みぎ, seul ou devant un nom. Pour te repérer : 右 contient une bouche (口), 左 contient 工.', [
    ('右足', 'みぎあし', 'le pied droit'),
    ('左右', 'さゆう', 'la gauche et la droite'),
  ]),
  '左': KanjiNote('ひだり, seul ou devant un nom. On lit un manga japonais de droite à gauche : 右から左へ.', [
    ('左手', 'ひだりて', 'la main gauche'),
    ('左右', 'さゆう', 'la gauche et la droite'),
  ]),
  '出': KanjiNote(
    '出る (でる) : sortir soi-même. 出す (だす) : sortir quelque chose, remettre un devoir. Deux verbes à bien séparer.',
    [('出す', 'だす', 'sortir quelque chose'), ('外出', 'がいしゅつ', 'la sortie (hors de chez soi)')],
  ),
  '白': KanjiNote('しろ est le nom de la couleur, 白い (しろい) l’adjectif : 白いねこ, un chat blanc.', [
    ('白黒', 'しろくろ', 'le noir et blanc'),
    ('白紙', 'はくし', 'la feuille blanche'),
  ]),
  '青': KanjiNote('あお couvre le bleu et parfois le vert : le feu vert se dit 青信号 (あおしんごう).', [
    ('青空', 'あおぞら', 'le ciel bleu'),
    ('青年', 'せいねん', 'le jeune homme'),
  ]),
  '赤': KanjiNote('あか est la couleur, 赤い (あかい) l’adjectif. Le bébé se dit 赤ちゃん, « le petit rouge ».', [
    ('赤ちゃん', 'あかちゃん', 'le bébé'),
    ('真っ赤', 'まっか', 'tout rouge'),
  ]),
  '玉': KanjiNote('たま est une petite boule. Il ne diffère de 王 (roi) que par un point : regarde bien en bas à droite.', [
    ('水玉', 'みずたま', 'la goutte d’eau, le pois'),
    ('お年玉', 'おとしだま', 'les étrennes'),
  ]),
  '貝': KanjiNote(
    'かい, presque toujours seul. Il sert surtout d’élément dans les kanji liés à l’argent (買, 貯), car les coquillages servaient de monnaie.',
    [('貝がら', 'かいがら', 'la coquille'), ('二枚貝', 'にまいがい', 'le coquillage à deux valves')],
  ),
  '糸': KanjiNote(
    'いと seul. Comme élément, à gauche d’un kanji, il annonce souvent un lien avec le fil : 紙 (papier), 線 (ligne).',
    [('毛糸', 'けいと', 'la laine à tricoter'), ('糸口', 'いとぐち', 'le début d’une piste')],
  ),
  '竹': KanjiNote(
    'たけ seul. Écrasé en haut d’un kanji, il signale un objet en bambou à l’origine : 箱 (boîte), 筆 (pinceau).',
    [('竹林', 'ちくりん', 'la forêt de bambous'), ('竹の子', 'たけのこ', 'la pousse de bambou')],
  ),
  '花': KanjiNote('はな seul ou au début d’un mot. Le même son はな veut aussi dire nez (鼻) : le kanji lève le doute.', [
    ('花見', 'はなみ', 'la sortie sous les cerisiers'),
    ('花びん', 'かびん', 'le vase'),
  ]),
  '学': KanjiNote(
    'がく forme presque tous les mots de l’école. Le verbe 学ぶ (まなぶ), apprendre, est plus soutenu que 勉強する.',
    [('大学', 'だいがく', 'l’université'), ('学ぶ', 'まなぶ', 'apprendre')],
  ),
  '校': KanjiNote('Il ne s’emploie pas seul : on le lit こう à la fin des mots qui désignent un établissement.', [
    ('高校', 'こうこう', 'le lycée'),
    ('校長', 'こうちょう', 'le directeur d’école'),
  ]),
  '文': KanjiNote('ぶん est la phrase ou le texte. もん apparaît dans peu de mots, dont 文句 (もんく), la plainte.', [
    ('作文', 'さくぶん', 'la rédaction'),
    ('文化', 'ぶんか', 'la culture'),
  ]),
  '字': KanjiNote('じ est le caractère écrit : 漢字 veut dire « caractère chinois ». 字がきれい : avoir une belle écriture.', [
    ('漢字', 'かんじ', 'le kanji'),
    ('数字', 'すうじ', 'le chiffre'),
  ]),
  '本': KanjiNote(
    'ほん seul est le livre. Après un nombre, il compte les objets longs (crayons, bouteilles) : 一本 (いっぽん).',
    [('本当', 'ほんとう', 'vrai, vraiment'), ('一本', 'いっぽん', 'un (objet long)')],
  ),
  '音': KanjiNote('おと est un bruit, un son. ね s’emploie pour un son agréable, comme celui d’une cloche.', [
    ('音楽', 'おんがく', 'la musique'),
    ('発音', 'はつおん', 'la prononciation'),
  ]),
  '休': KanjiNote('Une personne (人) contre un arbre (木) : se reposer. 休む (やすむ) veut aussi dire être absent.', [
    ('休む', 'やすむ', 'se reposer, être absent'),
    ('休日', 'きゅうじつ', 'le jour de repos'),
  ]),
  '入': KanjiNote(
    '入る (はいる) : entrer. 入れる (いれる) : mettre dans. Ne le confonds pas avec 人 : ici, le trait de droite dépasse en haut.',
    [('入れる', 'いれる', 'mettre dans'), ('入学', 'にゅうがく', 'l’entrée à l’école')],
  ),
  '町': KanjiNote('まち est la ville ou le quartier où l’on vit. Dans une adresse, il se lit ちょう ou まち selon les lieux.', [
    ('下町', 'したまち', 'le quartier populaire'),
    ('町長', 'ちょうちょう', 'le maire'),
  ]),
  '村': KanjiNote('むら seul, そん en composition. Dans les mangas d’aventure, l’histoire commence souvent dans un 村.', [
    ('村人', 'むらびと', 'le villageois'),
    ('村長', 'そんちょう', 'le chef du village'),
  ]),
  '車': KanjiNote('くるま seul est la voiture. しゃ termine les noms de véhicules : 電車 (train), 自転車 (vélo).', [
    ('電車', 'でんしゃ', 'le train'),
    ('自転車', 'じてんしゃ', 'le vélo'),
  ]),
  '虫': KanjiNote(
    'むし couvre les insectes et les petites bêtes. On le retrouve à gauche dans beaucoup de noms d’animaux : 蛇, le serpent.',
    [('虫歯', 'むしば', 'la carie'), ('弱虫', 'よわむし', 'le peureux')],
  ),
  '犬': KanjiNote('いぬ seul, けん pour les races et les types de chiens. Un point le distingue de 大 (grand).', [
    ('番犬', 'ばんけん', 'le chien de garde'),
    ('犬小屋', 'いぬごや', 'la niche'),
  ]),
  '草': KanjiNote(
    'くさ est l’herbe. Sur internet, 草 veut dire « mdr » : les « w » des rires japonais ressemblent à des brins d’herbe.',
    [('草原', 'そうげん', 'la prairie'), ('雑草', 'ざっそう', 'la mauvaise herbe')],
  ),
  '早': KanjiNote('早い (はやい) parle de l’heure : tôt. Pour la vitesse, on écrit 速い, qui se lit pareil.', [
    ('早朝', 'そうちょう', 'tôt le matin'),
    ('早口', 'はやくち', 'qui parle vite'),
  ]),
  '正': KanjiNote(
    '正しい (ただしい) : juste, correct. Ses cinq traits servent aussi à compter, comme nos bâtons groupés par cinq.',
    [('正解', 'せいかい', 'la bonne réponse'), ('正直', 'しょうじき', 'honnête')],
  ),
};
