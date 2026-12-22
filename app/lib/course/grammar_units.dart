// Contenu du cours de grammaire : les 6 paliers (unités 1 à 48), puis les
// mini-cours (hors parcours).
//
// Règles d'écriture (voir le plan) :
//  - un seul point de grammaire nouveau par unité, 8 mots nouveaux au plus,
//    pris dans les listes JLPT N5/N4 (course/vocab_n5n4.tsv) ;
//  - les phrases n'utilisent que des mots déjà vus (ou des noms : レオ, ユキ) ;
//  - tout en kana, avec des espaces entre les mots, comme dans les manuels
//    pour débutants ;
//  - personnages : レオ (élève français qui arrive au Japon), ユキ (sa
//    camarade), たなかせんせい (leur professeur).
//
// Textes écrits pour Yonde (aucun texte copié d'un manuel).

import 'grammar.dart';

const paliers = <Palier>[
  Palier(1, 'Se présenter', 'A1', palier1, storyId: 'palier1'),
  Palier(2, 'La journée', 'A1', palier2, storyId: 'palier2'),
  Palier(3, 'Décrire et comparer', 'A1', palier3, storyId: 'palier3'),
  Palier(4, 'Forme neutre et forme en て', 'A2', palier4, storyId: 'palier4'),
  Palier(5, 'Raconter et donner son avis', 'A2', palier5, storyId: 'palier5'),
  Palier(6, 'Échanger, et la langue des mangas', 'A2', palier6, storyId: 'palier6'),
];

const palier1 = <GrammarUnit>[
  // ------------------------------------------------------------------ 1
  GrammarUnit(
    number: 1,
    title: 'わたしは レオです',
    point: 'A は B です',
    canDo: 'Je peux me présenter.',
    words: [
      UnitWord('わたし', 'je, moi'),
      UnitWord('がくせい', 'élève, étudiant(e)'),
      UnitWord('せんせい', 'professeur'),
      UnitWord('にほんじん', 'Japonais(e)'),
      UnitWord('フランスじん', 'Français(e)'),
      UnitWord('はじめまして', 'enchanté(e) (première rencontre)'),
      UnitWord('よろしく おねがいします', 'ravi(e) de te connaître'),
      UnitWord('〜さん', 'M. / Mme (après le nom des autres)'),
    ],
    scene: [
      SceneLine('レオ', 'はじめまして。わたしは レオです。', 'Enchanté. Je suis Léo.'),
      SceneLine('ユキ', 'はじめまして。ユキです。', 'Enchantée. Je suis Yuki.'),
      SceneLine('レオ', 'わたしは フランスじんです。がくせいです。', 'Je suis français. Je suis élève.'),
      SceneLine('ユキ', 'よろしく おねがいします。', 'Ravie de te connaître.'),
    ],
    note:
        'は (qui se lit « wa ») annonce le thème : ce dont on parle.\n'
        'です termine la phrase poliment, comme « est » ou « suis ».\n'
        'A は B です veut dire « A, c’est B » : わたしは がくせいです = Je suis élève.',
    pitfall: 'Quand le thème est clair, on l’enlève : ユキです suffit. Répéter わたしは à chaque phrase sonne bizarre.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'わたしは がくせいです。',
        choices: ['Je suis élève.', 'Je suis professeur.', 'Je suis japonais.'],
        explanation: 'がくせい = élève. わたしは … です = je suis …',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Quelle particule annonce le thème ?',
        jp: 'レオ＿ フランスじんです。',
        choices: ['は', 'を', 'で'],
        explanation: 'は marque le thème : on parle de Léo.',
      ),
      OrderExercise(fr: 'Je suis japonaise.', tiles: ['わたし', 'は', 'にほんじん', 'です'], extra: ['せんせい'], explanation: 'Thème + は, puis ce qu’on en dit + です.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'たなかさんは せんせいです。',
        choices: ['M. Tanaka est professeur.', 'M. Tanaka est élève.', 'Je suis M. Tanaka.'],
        explanation: 'たなかさんは = quant à M. Tanaka ; せんせいです = (il) est professeur.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Que dit-on en rencontrant quelqu’un pour la première fois ?',
        choices: ['はじめまして', 'せんせいです', 'わたしは'],
        explanation: 'はじめまして = enchanté, seulement à la première rencontre.',
      ),
      OrderExercise(fr: 'Yuki est élève.', tiles: ['ユキさん', 'は', 'がくせい', 'です'], extra: ['わたし'], explanation: 'On parle de Yuki : ユキさんは, puis がくせいです.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Comment Yuki dit-elle son nom ?',
        choices: ['わたしは ユキです。', 'わたしは ユキさんです。', 'ユキさんは わたしです。'],
        explanation: 'On ne met jamais さん après son propre nom : c’est une marque de respect pour les autres.',
      ),
      WriteExercise(fr: 'Je suis français.', answers: ['わたしは フランスじんです', 'フランスじんです'], explanation: 'わたしは (thème) + フランスじん + です.'),
      WriteExercise(fr: 'Enchanté. Je suis Léo.', answers: ['はじめまして わたしは レオです', 'はじめまして レオです'], explanation: 'はじめまして, puis わたしは レオです (ou juste レオです).'),
    ],
  ),

  // ------------------------------------------------------------------ 2
  GrammarUnit(
    number: 2,
    title: 'がくせいですか',
    point: 'じゃないです, か',
    canDo: 'Je peux poser une question oui/non et répondre.',
    words: [
      UnitWord('はい', 'oui'),
      UnitWord('いいえ', 'non'),
      UnitWord('そうです', 'c’est ça'),
      UnitWord('ともだち', 'ami(e)'),
      UnitWord('いしゃ', 'médecin'),
      UnitWord('かいしゃいん', 'employé(e) de bureau'),
      UnitWord('アメリカじん', 'Américain(e)'),
      UnitWord('〜じゃないです', 'ne… pas (après un nom)'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんは アメリカじんですか。', 'Léo, tu es américain ?'),
      SceneLine('レオ', 'いいえ、アメリカじんじゃないです。フランスじんです。', 'Non, je ne suis pas américain. Je suis français.'),
      SceneLine('レオ', 'ユキさんは がくせいですか。', 'Yuki, tu es élève ?'),
      SceneLine('ユキ', 'はい、そうです。', 'Oui, c’est ça.'),
    ],
    note:
        'Pour poser une question, on ajoute か à la fin. L’ordre des mots ne change pas : '
        'がくせいです → がくせいですか.\n'
        'Pour dire « ne pas être », on remplace です par じゃないです : いしゃじゃないです = je ne suis pas médecin.',
    pitfall: 'En japonais, la question finit souvent par 。 et non par ? : le か suffit.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'レオさんは いしゃですか。',
        choices: ['Léo est-il médecin ?', 'Léo est médecin.', 'Léo n’est pas médecin.'],
        explanation: 'か à la fin = question.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Réponds « non » à : せんせいですか。',
        choices: ['いいえ、せんせいじゃないです。', 'はい、せんせいです。', 'いいえ、せんせいです。'],
        explanation: 'いいえ (non) + せんせいじゃないです (je ne suis pas professeur).',
      ),
      OrderExercise(
        fr: 'Yuki, tu es japonaise ?',
        tiles: ['ユキさん', 'は', 'にほんじん', 'です', 'か'],
        extra: ['じゃない'],
        explanation: 'Même ordre qu’une affirmation, avec か à la fin.',
      ),
      OrderExercise(
        fr: 'Je ne suis pas employé de bureau.',
        tiles: ['わたし', 'は', 'かいしゃいん', 'じゃないです'],
        extra: ['か'],
        explanation: 'じゃないです remplace です pour dire « ne pas être ».',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ともだちじゃないです。',
        choices: ['Ce n’est pas un ami.', 'C’est un ami.', 'C’est un ami ?'],
        explanation: 'じゃないです = ne… pas.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Que mettre à la fin pour poser la question ?',
        jp: 'がくせいです＿。',
        choices: ['か', 'は', 'じゃない'],
        explanation: 'か transforme la phrase en question.',
      ),
      WriteExercise(fr: 'Oui, c’est ça.', answers: ['はい そうです'], explanation: 'はい (oui) + そうです (c’est ça).'),
      WriteExercise(fr: 'Je ne suis pas américain.', answers: ['アメリカじんじゃないです', 'わたしは アメリカじんじゃないです'], explanation: 'アメリカじん + じゃないです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que fait Yuki ?',
        jp: 'ユキさんは にほんじんです。いしゃじゃないです。がくせいです。',
        choices: ['Elle est élève.', 'Elle est médecin.', 'Elle est employée de bureau.'],
        explanation: 'いしゃじゃないです = elle n’est pas médecin ; がくせいです = elle est élève.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 3
  GrammarUnit(
    number: 3,
    title: 'わたしの まんが',
    point: 'の, これ / それ / あれ',
    canDo: 'Je peux dire à qui est un objet.',
    words: [
      UnitWord('これ', 'ceci (près de moi)'),
      UnitWord('それ', 'cela (près de toi)'),
      UnitWord('あれ', 'cela, là-bas (loin de nous deux)'),
      UnitWord('なん', 'quoi ? (devant です)'),
      UnitWord('だれ', 'qui ?'),
      UnitWord('まんが', 'manga, bande dessinée'),
      UnitWord('ほん', 'livre'),
      UnitWord('かばん', 'sac'),
    ],
    scene: [
      SceneLine('レオ', 'これは なんですか。', 'Qu’est-ce que c’est ?'),
      SceneLine('ユキ', 'それは まんがです。', 'Ça, c’est un manga.'),
      SceneLine('レオ', 'だれの まんがですか。', 'C’est le manga de qui ?'),
      SceneLine('ユキ', 'わたしの まんがです。', 'C’est mon manga.'),
    ],
    note:
        'A の B = « le B de A ». L’ordre est l’inverse du français : わたしの ほん = mon livre (mot à mot « de moi, livre »).\n'
        'これ = près de moi, それ = près de toi, あれ = loin de nous deux.\n'
        'Devant un nom, on dit この, その, あの : この ほん = ce livre-ci.',
    pitfall: 'なに (quoi) devient なん devant です : なんですか.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'これは ほんです。',
        choices: ['Ceci est un livre.', 'Cela est un sac.', 'C’est mon livre.'],
        explanation: 'これ = ceci ; ほん = livre.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le sac du professeur :', jp: 'せんせい＿ かばん', choices: ['の', 'は', 'か'], explanation: 'A の B = le B de A.'),
      OrderExercise(fr: 'C’est mon manga.', tiles: ['わたし', 'の', 'まんが', 'です'], extra: ['は'], explanation: 'わたしの まんが = mon manga (« de moi, manga »).'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Léo tient un objet dans sa main. Il demande :',
        choices: ['これは なんですか。', 'あれは なんですか。', 'それは なんですか。'],
        explanation: 'Près de soi : これ.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'だれの かばんですか。',
        choices: ['À qui est ce sac ?', 'Qu’est-ce que c’est ?', 'C’est mon sac.'],
        explanation: 'だれの = de qui.',
      ),
      OrderExercise(fr: 'Qu’est-ce que c’est, là-bas ?', tiles: ['あれ', 'は', 'なん', 'です', 'か'], extra: ['これ'], explanation: 'Loin de nous deux : あれ.'),
      WriteExercise(
        fr: 'C’est le livre de Yuki.',
        answers: ['ユキさんの ほんです', 'それは ユキさんの ほんです', 'これは ユキさんの ほんです', 'あれは ユキさんの ほんです'],
        explanation: 'ユキさんの ほん = le livre de Yuki.',
      ),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : à qui est le sac là-bas ?',
        jp: 'これは レオさんの かばんです。あれは せんせいの かばんです。',
        choices: ['Au professeur.', 'À Léo.', 'À Yuki.'],
        explanation: 'あれ = là-bas ; せんせいの かばん = le sac du professeur.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 4
  GrammarUnit(
    number: 4,
    title: 'わたしも じゅうろくさいです',
    point: 'も, les nombres',
    canDo: 'Je peux dire mon âge.',
    words: [
      UnitWord('に', 'deux'),
      UnitWord('さん', 'trois'),
      UnitWord('よん', 'quatre'),
      UnitWord('ご', 'cinq'),
      UnitWord('ろく', 'six'),
      UnitWord('じゅう', 'dix'),
      UnitWord('〜さい', '… ans'),
      UnitWord('なんさい', 'quel âge ?'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんは なんさいですか。', 'Léo, tu as quel âge ?'),
      SceneLine('レオ', 'じゅうろくさいです。ユキさんは？', 'J’ai 16 ans. Et toi, Yuki ?'),
      SceneLine('ユキ', 'わたしも じゅうろくさいです。', 'Moi aussi, j’ai 16 ans.'),
    ],
    note:
        'も = « aussi ». Il prend la place de は : わたしも がくせいです = moi aussi, je suis élève.\n'
        'De 1 à 10 : いち, に, さん, よん, ご, ろく, なな, はち, きゅう, じゅう.\n'
        'Les nombres s’assemblent comme un calcul : じゅうろく = 10 + 6 = 16 ; にじゅう = 2 × 10 = 20 ; にじゅうご = 25.',
    pitfall: 'On ne dit jamais わたしはも : も remplace は.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Quel âge ?',
        jp: 'にじゅうごさいです。',
        choices: ['25 ans', '52 ans', '15 ans'],
        explanation: 'に × じゅう + ご = 2 × 10 + 5 = 25.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Comment dit-on 16 ?',
        choices: ['じゅうろく', 'ろくじゅう', 'じゅうご'],
        explanation: 'じゅう (10) + ろく (6). ろくじゅう = 6 × 10 = 60.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Moi aussi, je suis français :',
        jp: 'わたし＿ フランスじんです。',
        choices: ['も', 'は', 'の'],
        explanation: 'も = aussi, à la place de は.',
      ),
      OrderExercise(fr: 'Moi aussi, j’ai 15 ans.', tiles: ['わたし', 'も', 'じゅうご', 'さい', 'です'], extra: ['は'], explanation: 'わたしも remplace わたしは.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Quel âge a le professeur ?',
        jp: 'せんせいは さんじゅうよんさいです。',
        choices: ['34 ans', '43 ans', '14 ans'],
        explanation: 'さん × じゅう + よん = 3 × 10 + 4 = 34.',
      ),
      WriteExercise(fr: 'Yuki, tu as quel âge ?', answers: ['ユキさんは なんさいですか', 'なんさいですか'], explanation: 'ユキさんは + なんさい + ですか.'),
      WriteExercise(fr: 'J’ai 22 ans.', answers: ['にじゅうにさいです', 'わたしは にじゅうにさいです'], explanation: 'にじゅうに (2 × 10 + 2) + さい + です.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui a 16 ans ?',
        jp: 'レオさんは じゅうろくさいです。ユキさんも じゅうろくさいです。',
        choices: ['Léo et Yuki.', 'Seulement Léo.', 'Seulement Yuki.'],
        explanation: 'ユキさんも = Yuki aussi.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 5
  GrammarUnit(
    number: 5,
    title: 'トイレは どこですか',
    point: 'どこ, ここ / そこ / あそこ',
    canDo: 'Je peux demander où se trouve un lieu.',
    words: [
      UnitWord('どこ', 'où ?'),
      UnitWord('ここ', 'ici'),
      UnitWord('そこ', 'là (près de toi)'),
      UnitWord('あそこ', 'là-bas'),
      UnitWord('すみません', 'excusez-moi, pardon'),
      UnitWord('トイレ', 'toilettes'),
      UnitWord('きょうしつ', 'salle de classe'),
      UnitWord('としょかん', 'bibliothèque'),
    ],
    scene: [
      SceneLine('レオ', 'すみません。トイレは どこですか。', 'Excuse-moi. Où sont les toilettes ?'),
      SceneLine('ユキ', 'あそこです。', 'Là-bas.'),
      SceneLine('レオ', 'としょかんは？', 'Et la bibliothèque ?'),
      SceneLine('ユキ', 'としょかんは ここです。', 'La bibliothèque, c’est ici.'),
    ],
    note:
        'X は どこですか = « Où est X ? ». On répond : X は ここ / そこ / あそこ です.\n'
        'C’est la même famille que これ / それ / あれ : こ = près de moi, そ = près de toi, あ = loin des deux, ど = la question.',
    pitfall: '« X は？ » tout seul veut dire « Et X ? », comme dans la scène.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'きょうしつは どこですか。',
        choices: ['Où est la salle de classe ?', 'C’est la salle de classe ?', 'La salle de classe est ici.'],
        explanation: 'どこですか = où est-ce ?',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'La bibliothèque est loin de vous deux. Yuki dit :',
        jp: 'としょかんは ＿です。',
        choices: ['あそこ', 'ここ', 'そこ'],
        explanation: 'Loin des deux : あそこ.',
      ),
      OrderExercise(
        fr: 'Excuse-moi, où sont les toilettes ?',
        tiles: ['すみません', 'トイレ', 'は', 'どこ', 'です', 'か'],
        extra: ['なん'],
        explanation: 'Le lieu + は + どこですか.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Lequel de ces mots pose une question ?',
        choices: ['どこ', 'ここ', 'あそこ'],
        explanation: 'Les mots en ど posent la question : どこ (où), どれ (lequel).',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'わたしの かばんは そこです。',
        choices: ['Mon sac est là, près de toi.', 'Mon sac est ici.', 'Où est mon sac ?'],
        explanation: 'そこ = là, près de la personne à qui on parle.',
      ),
      WriteExercise(fr: 'La salle de classe, c’est ici.', answers: ['きょうしつは ここです'], explanation: 'きょうしつは + ここです.'),
      WriteExercise(fr: 'Où est la bibliothèque ?', answers: ['としょかんは どこですか'], explanation: 'としょかんは + どこですか.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : où est la bibliothèque ?',
        jp: 'トイレは あそこです。としょかんは ここです。',
        choices: ['Ici.', 'Là-bas.', 'Près de toi.'],
        explanation: 'としょかんは ここです = la bibliothèque est ici.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 6
  GrammarUnit(
    number: 6,
    title: 'ねこが います',
    point: 'あります / います, に',
    canDo: 'Je peux dire ce qu’il y a dans un lieu.',
    words: [
      UnitWord('あります', 'il y a (objet, plante)'),
      UnitWord('います', 'il y a (personne, animal)'),
      UnitWord('ねこ', 'chat'),
      UnitWord('いぬ', 'chien'),
      UnitWord('へや', 'chambre, pièce'),
      UnitWord('つくえ', 'bureau (meuble)'),
      UnitWord('いす', 'chaise'),
      UnitWord('なに', 'quoi ?'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんの へやに なにが ありますか。', 'Qu’est-ce qu’il y a dans ta chambre, Léo ?'),
      SceneLine('レオ', 'つくえが あります。いすも あります。', 'Il y a un bureau. Il y a aussi une chaise.'),
      SceneLine('ユキ', 'ねこは いますか。', 'Il y a un chat ?'),
      SceneLine('レオ', 'いいえ、いません。いぬが います！', 'Non. Il y a un chien !'),
    ],
    note:
        'あります = il y a, pour les objets et les plantes. います = il y a, pour les personnes et les animaux.\n'
        'Lieu + に, puis la chose + が + あります : へやに つくえが あります = dans la chambre, il y a un bureau.\n'
        'Négation : ありません, いません.',
    pitfall: 'Ce qui existe prend が, pas は. On verra が en détail au palier 3.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'へやに いぬが います。',
        choices: ['Il y a un chien dans la chambre.', 'Il y a un chat dans la chambre.', 'Le chien est en classe.'],
        explanation: 'へやに = dans la chambre ; いぬが います = il y a un chien.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Il y a un chat :', jp: 'ねこが ＿。', choices: ['います', 'あります', 'です'], explanation: 'Un chat est vivant : います.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Il y a un bureau :',
        jp: 'つくえが ＿。',
        choices: ['あります', 'います', 'です'],
        explanation: 'Un bureau est un objet : あります.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Dans la classe, il y a le professeur :',
        jp: 'きょうしつ＿ せんせいが います。',
        choices: ['に', 'の', 'も'],
        explanation: 'Le lieu où l’on se trouve prend に.',
      ),
      OrderExercise(
        fr: 'Il y a une chaise dans la chambre.',
        tiles: ['へや', 'に', 'いす', 'が', 'あります'],
        extra: ['います'],
        explanation: 'Lieu + に, chose + が + あります (une chaise est un objet).',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ねこは いません。',
        choices: ['Il n’y a pas de chat.', 'Il y a un chat.', 'Ce n’est pas un chat.'],
        explanation: 'いません = il n’y a pas (être vivant).',
      ),
      WriteExercise(fr: 'Il y a un chien.', answers: ['いぬが います'], explanation: 'いぬ + が + います (un chien est vivant).'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’est-ce qu’il n’y a pas ?',
        jp: 'へやに つくえが あります。ねこも います。いぬは いません。',
        choices: ['Un chien.', 'Un chat.', 'Un bureau.'],
        explanation: 'いぬは いません = il n’y a pas de chien.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 7
  GrammarUnit(
    number: 7,
    title: 'とても おいしいです',
    point: 'Adjectifs en い',
    canDo: 'Je peux décrire une chose.',
    words: [
      UnitWord('おおきい', 'grand, gros'),
      UnitWord('ちいさい', 'petit'),
      UnitWord('おいしい', 'bon (à manger)'),
      UnitWord('たかい', 'cher ; haut'),
      UnitWord('やすい', 'bon marché'),
      UnitWord('あたらしい', 'neuf, nouveau'),
      UnitWord('おもしろい', 'intéressant, drôle'),
      UnitWord('とても', 'très'),
    ],
    scene: [
      SceneLine('ユキ', 'ラーメンは おいしいですか。', 'Les ramens, c’est bon ?'),
      SceneLine('レオ', 'はい、とても おいしいです！', 'Oui, très bon !'),
      SceneLine('ユキ', 'たかいですか。', 'C’est cher ?'),
      SceneLine('レオ', 'いいえ、たかくないです。やすいです。', 'Non, ce n’est pas cher. C’est bon marché.'),
    ],
    note:
        'Les adjectifs en い finissent par い : おおきい, たかい. On ajoute です : たかいです = c’est cher.\n'
        'Négation : le い final devient くないです : たかい → たかくないです.\n'
        'Devant un nom, rien ne change : あたらしい ほん = un livre neuf.',
    pitfall: 'いい (bien, bon) est irrégulier : よくないです = ce n’est pas bien.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'この ほんは おもしろいです。',
        choices: ['Ce livre est intéressant.', 'Ce livre est neuf.', 'Ce livre n’est pas intéressant.'],
        explanation: 'おもしろい = intéressant.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Négation de ちいさいです :', choices: ['ちいさくないです', 'ちいさいじゃないです', 'ちいさくです'], explanation: 'い → くないです.'),
      OrderExercise(
        fr: 'Ce sac est très grand.',
        tiles: ['この', 'かばん', 'は', 'とても', 'おおきい', 'です'],
        extra: ['ちいさい'],
        explanation: 'とても se place juste avant l’adjectif.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le contraire de たかい (cher) :', choices: ['やすい', 'おおきい', 'あたらしい'], explanation: 'やすい = bon marché.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あたらしくないです。',
        choices: ['Ce n’est pas neuf.', 'C’est neuf.', 'C’est très neuf.'],
        explanation: 'あたらしい → あたらしくない : pas neuf.',
      ),
      WriteExercise(fr: 'C’est bon marché.', answers: ['やすいです'], explanation: 'やすい + です.'),
      WriteExercise(fr: 'Ce n’est pas bon (à manger).', answers: ['おいしくないです'], explanation: 'おいしい → おいしくないです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : comment est la chambre de Léo ?',
        jp: 'レオさんの へやは ちいさいです。つくえは あたらしいです。',
        choices: ['Petite.', 'Grande.', 'Neuve.'],
        explanation: 'へやは ちいさいです = la chambre est petite (c’est le bureau qui est neuf).',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 8
  GrammarUnit(
    number: 8,
    title: 'まんがが すきです',
    point: 'Adjectifs en な, すき / きらい',
    canDo: 'Je peux dire ce que j’aime.',
    words: [
      UnitWord('すき', 'aimé (j’aime)'),
      UnitWord('きらい', 'détesté (je n’aime pas)'),
      UnitWord('だいすき', 'adoré (j’adore)'),
      UnitWord('しずか', 'calme'),
      UnitWord('にぎやか', 'animé, vivant'),
      UnitWord('きれい', 'joli ; propre'),
      UnitWord('げんき', 'en forme'),
      UnitWord('すし', 'sushi'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんは まんがが すきですか。', 'Léo, tu aimes les mangas ?'),
      SceneLine('レオ', 'はい、だいすきです！ユキさんは？', 'Oui, j’adore ! Et toi ?'),
      SceneLine('ユキ', 'わたしも すきです。すしも すきです。', 'Moi aussi. J’aime aussi les sushis.'),
      SceneLine('レオ', 'わたしは すしが きらいです……', 'Moi, je n’aime pas les sushis…'),
    ],
    note:
        'Certains adjectifs se comportent comme des noms : les adjectifs en な. しずかです = c’est calme ; '
        'négation : しずかじゃないです, comme pour un nom.\n'
        'Devant un nom, ils prennent な : しずかな へや = une pièce calme.\n'
        'すき et きらい sont des adjectifs en な. Ce qu’on aime prend が : まんがが すきです = j’aime les mangas.',
    pitfall: 'きれい finit par い, mais c’est un adjectif en な : きれいじゃないです, jamais きれくないです.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'すしが すきです。',
        choices: ['J’aime les sushis.', 'Je n’aime pas les sushis.', 'Les sushis sont jolis.'],
        explanation: 'すき = aimé : j’aime.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'J’adore les mangas :',
        jp: 'まんが＿ だいすきです。',
        choices: ['が', 'を', 'の'],
        explanation: 'Avec すき / きらい / だいすき, ce qu’on aime prend が.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Négation de しずかです :',
        choices: ['しずかじゃないです', 'しずかくないです', 'しずくないです'],
        explanation: 'Adjectif en な : じゃないです, comme un nom.',
      ),
      OrderExercise(
        fr: 'Yuki n’aime pas les chiens.',
        tiles: ['ユキさん', 'は', 'いぬ', 'が', 'きらい', 'です'],
        extra: ['を'],
        explanation: 'Personne + は, chose + が + きらいです.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Une salle de classe calme :',
        choices: ['しずかな きょうしつ', 'しずか きょうしつ', 'しずかの きょうしつ'],
        explanation: 'Devant un nom, un adjectif en な prend な.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'せんせいは げんきです。',
        choices: ['Le professeur est en forme.', 'Le professeur est calme.', 'Le professeur n’est pas là.'],
        explanation: 'げんき = en forme.',
      ),
      WriteExercise(fr: 'J’adore les mangas.', answers: ['まんがが だいすきです', 'わたしは まんがが だいすきです'], explanation: 'まんが + が + だいすきです.'),
      WriteExercise(fr: 'Ce n’est pas propre.', answers: ['きれいじゃないです'], explanation: 'きれい est un adjectif en な : きれいじゃないです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’est-ce que Léo n’aime pas ?',
        jp: 'レオさんは まんがが すきです。すしは きらいです。',
        choices: ['Les sushis.', 'Les mangas.', 'Les chiens.'],
        explanation: 'すしは きらいです = il n’aime pas les sushis.',
      ),
    ],
  ),
];

const palier2 = <GrammarUnit>[
  // ------------------------------------------------------------------ 9
  GrammarUnit(
    number: 9,
    title: 'パンを たべます',
    point: 'Verbes en ます, を',
    canDo: 'Je peux dire ce que je fais.',
    words: [
      UnitWord('たべます', 'manger'),
      UnitWord('のみます', 'boire'),
      UnitWord('みます', 'regarder, voir'),
      UnitWord('よみます', 'lire'),
      UnitWord('ききます', 'écouter ; demander'),
      UnitWord('します', 'faire'),
      UnitWord('パン', 'pain'),
      UnitWord('みず', 'eau'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさん、なにを たべますか。', 'Léo, qu’est-ce que tu manges ?'),
      SceneLine('レオ', 'パンを たべます。', 'Je mange du pain.'),
      SceneLine('ユキ', 'なにを のみますか。', 'Qu’est-ce que tu bois ?'),
      SceneLine('レオ', 'みずを のみます。', 'Je bois de l’eau.'),
    ],
    note:
        'Les verbes polis finissent par ます : たべます = je mange, ou je vais manger (présent et futur à la fois).\n'
        'Ce sur quoi porte l’action prend を (qui se lit « o ») : パンを たべます = je mange du pain.\n'
        'Le verbe va toujours à la fin de la phrase.',
    pitfall: 'Pas besoin de sujet : たべます tout seul veut dire « je mange », « il mange »… selon la situation.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'まんがを よみます。',
        choices: ['Je lis un manga.', 'Je regarde un film.', 'J’écoute un manga.'],
        explanation: 'よみます = lire ; まんがを = (ce qu’on lit :) un manga.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je bois de l’eau :', jp: 'みず＿ のみます。', choices: ['を', 'は', 'の'], explanation: 'Ce qu’on boit prend を.'),
      OrderExercise(fr: 'Je lis un livre.', tiles: ['ほん', 'を', 'よみます'], extra: ['みます'], explanation: 'Livre + を, puis le verbe à la fin.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Où se place le verbe en japonais ?',
        choices: ['À la fin de la phrase.', 'Au début de la phrase.', 'Juste après le sujet.'],
        explanation: 'Le verbe ferme toujours la phrase : パンを たべます.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'なにを ききますか。',
        choices: ['Qu’est-ce que tu écoutes ?', 'Qu’est-ce que tu lis ?', 'Qu’est-ce que tu manges ?'],
        explanation: 'ききます = écouter.',
      ),
      OrderExercise(fr: 'Yuki boit de l’eau.', tiles: ['ユキさん', 'は', 'みず', 'を', 'のみます'], extra: ['が'], explanation: 'Thème + は, ce qu’on boit + を, verbe.'),
      WriteExercise(fr: 'Je mange du pain.', answers: ['パンを たべます', 'わたしは パンを たべます'], explanation: 'パン + を + たべます.'),
      WriteExercise(fr: 'Qu’est-ce que tu regardes ?', answers: ['なにを みますか'], explanation: 'なにを (quoi) + みます + か.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que lit Yuki ?',
        jp: 'レオさんは まんがを よみます。ユキさんは ほんを よみます。',
        choices: ['Un livre.', 'Un manga.', 'Rien.'],
        explanation: 'ユキさんは ほんを よみます = Yuki lit un livre.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 10
  GrammarUnit(
    number: 10,
    title: 'しちじに おきます',
    point: 'ません, に (l’heure)',
    canDo: 'Je peux dire à quelle heure je fais quelque chose.',
    words: [
      UnitWord('おきます', 'se lever'),
      UnitWord('ねます', 'se coucher, dormir'),
      UnitWord('いま', 'maintenant'),
      UnitWord('〜じ', '… heure(s)'),
      UnitWord('〜はん', 'et demie'),
      UnitWord('なんじ', 'quelle heure ?'),
      UnitWord('まいにち', 'tous les jours'),
      UnitWord('あさ', 'matin'),
    ],
    scene: [
      SceneLine('ユキ', 'まいにち なんじに おきますか。', 'Tu te lèves à quelle heure, chaque jour ?'),
      SceneLine('レオ', 'しちじに おきます。', 'Je me lève à 7 h.'),
      SceneLine('ユキ', 'わたしは ろくじはんに おきます。', 'Moi, je me lève à 6 h 30.'),
      SceneLine('レオ', 'わたしは あさ、パンを たべません。', 'Moi, le matin, je ne mange pas de pain.'),
    ],
    note:
        'Négation polie : ます devient ません. たべます → たべません = je ne mange pas.\n'
        'L’heure : nombre + じ, et に pour dire « à » : しちじに おきます = je me lève à 7 h. La demie : はん, ろくじはん = 6 h 30.\n'
        'Pas de に avec いま, まいにち ou あさ : ce ne sont pas des heures précises.',
    pitfall: '4 h, 7 h et 9 h se lisent よじ, しちじ et くじ (pas よんじ, ななじ, きゅうじ).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ろくじはんに おきます。',
        choices: ['Je me lève à 6 h 30.', 'Je me couche à 6 h 30.', 'Je me lève à 6 h.'],
        explanation: 'ろくじはん = 6 h 30 ; おきます = se lever.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Négation de ねます :', choices: ['ねません', 'ねないです', 'ねまません'], explanation: 'ます → ません.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je me couche à 10 h :', jp: 'じゅうじ＿ ねます。', choices: ['に', 'を', 'は'], explanation: 'Heure précise + に.'),
      OrderExercise(fr: 'Je me couche à 11 h.', tiles: ['じゅういちじ', 'に', 'ねます'], extra: ['を'], explanation: 'Heure + に + verbe.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Comment demander l’heure ?',
        choices: ['いま なんじですか。', 'いま なんさいですか。', 'いま どこですか。'],
        explanation: 'なんじ = quelle heure.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'まいにち まんがを よみます。',
        choices: ['Je lis des mangas tous les jours.', 'Je lis des mangas le matin.', 'Je ne lis pas de mangas.'],
        explanation: 'まいにち = tous les jours.',
      ),
      WriteExercise(fr: 'Je ne bois pas d’eau.', answers: ['みずを のみません'], explanation: 'のみます → のみません.'),
      WriteExercise(fr: 'Je me lève à 7 h.', answers: ['しちじに おきます', 'わたしは しちじに おきます'], explanation: '7 h = しちじ (lecture spéciale), + に + おきます.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : à quelle heure Léo se couche-t-il ?',
        jp: 'レオさんは まいにち しちじに おきます。じゅうじに ねます。',
        choices: ['À 10 h.', 'À 7 h.', 'À 11 h.'],
        explanation: 'じゅうじに ねます = il se couche à 10 h.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 11
  GrammarUnit(
    number: 11,
    title: 'がっこうへ いきます',
    point: 'で (lieu de l’action), へ / に (direction)',
    canDo: 'Je peux dire où je vais et où je fais quelque chose.',
    words: [
      UnitWord('いきます', 'aller'),
      UnitWord('きます', 'venir'),
      UnitWord('かえります', 'rentrer'),
      UnitWord('がっこう', 'école'),
      UnitWord('うち', 'maison, chez soi'),
      UnitWord('えき', 'gare'),
      UnitWord('べんきょうします', 'étudier'),
      UnitWord('あした', 'demain'),
    ],
    scene: [
      SceneLine('ユキ', 'あした どこへ いきますか。', 'Où vas-tu demain ?'),
      SceneLine('レオ', 'としょかんへ いきます。としょかんで べんきょうします。', 'Je vais à la bibliothèque. J’étudie à la bibliothèque.'),
      SceneLine('ユキ', 'わたしも いきます！', 'J’y vais aussi !'),
      SceneLine('レオ', 'よじに うちへ かえります。', 'Je rentre à la maison à 4 h.'),
    ],
    note:
        'へ (qui se lit « e ») ou に après un lieu = la direction : がっこうへ いきます = je vais à l’école.\n'
        'で après un lieu = l’endroit où l’action se passe : としょかんで べんきょうします = j’étudie à la bibliothèque.\n'
        'Rappel : avec あります / います, に dit où l’on se trouve.',
    pitfall: 'としょかんに います = je suis à la bibliothèque ; としょかんで よみます = je lis à la bibliothèque. Être quelque part : に ; y faire quelque chose : で.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'えきへ いきます。',
        choices: ['Je vais à la gare.', 'Je rentre de la gare.', 'Je suis à la gare.'],
        explanation: 'Lieu + へ + いきます = aller à.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je lis un livre en classe :',
        jp: 'きょうしつ＿ ほんを よみます。',
        choices: ['で', 'へ', 'を'],
        explanation: 'Le lieu où se passe l’action prend で.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je vais à l’école :',
        jp: 'がっこう＿ いきます。',
        choices: ['へ', 'で', 'を'],
        explanation: 'La direction prend へ (ou に).',
      ),
      OrderExercise(fr: 'J’étudie à la maison.', tiles: ['うち', 'で', 'べんきょうします'], extra: ['へ'], explanation: 'On étudie (action) à la maison : で.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あした がっこうへ きますか。',
        choices: ['Tu viens à l’école demain ?', 'Tu vas à la gare demain ?', 'Tu étudies demain ?'],
        explanation: 'きます = venir.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je suis à la bibliothèque :',
        choices: ['としょかんに います。', 'としょかんで います。', 'としょかんへ います。'],
        explanation: 'Être quelque part : に + います.',
      ),
      WriteExercise(fr: 'Je rentre à la maison.', answers: ['うちへ かえります', 'うちに かえります'], explanation: 'うち + へ (ou に) + かえります.'),
      WriteExercise(fr: 'Où vas-tu ?', answers: ['どこへ いきますか', 'どこに いきますか'], explanation: 'どこへ + いきます + か.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : où Yuki étudie-t-elle ?',
        jp: 'ユキさんは としょかんで べんきょうします。レオさんは うちへ かえります。',
        choices: ['À la bibliothèque.', 'À la maison.', 'À la gare.'],
        explanation: 'としょかんで べんきょうします = elle étudie à la bibliothèque.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 12
  GrammarUnit(
    number: 12,
    title: 'きのう えいがを みました',
    point: 'ました / ませんでした',
    canDo: 'Je peux dire ce que j’ai fait.',
    words: [
      UnitWord('きのう', 'hier'),
      UnitWord('きょう', 'aujourd’hui'),
      UnitWord('えいが', 'film'),
      UnitWord('テレビ', 'télévision'),
      UnitWord('ゲーム', 'jeu vidéo'),
      UnitWord('かいます', 'acheter'),
      UnitWord('あいます', 'rencontrer, voir (quelqu’un)'),
      UnitWord('なにも', 'rien (avec une négation)'),
    ],
    scene: [
      SceneLine('ユキ', 'きのう なにを しましたか。', 'Qu’est-ce que tu as fait hier ?'),
      SceneLine('レオ', 'ともだちに あいました。えいがを みました。', 'J’ai vu un ami. On a regardé un film.'),
      SceneLine('レオ', 'ユキさんは？', 'Et toi, Yuki ?'),
      SceneLine('ユキ', 'ゲームを しました。ほんは よみませんでした。', 'J’ai joué aux jeux vidéo. Je n’ai pas lu.'),
    ],
    note:
        'Passé poli : ます devient ました. たべました = j’ai mangé.\n'
        'Passé négatif : ません devient ませんでした. たべませんでした = je n’ai pas mangé.\n'
        'あいます (rencontrer) se construit avec に : ともだちに あいます = je vois un ami.\n'
        'なにも + négation = rien : なにも かいませんでした = je n’ai rien acheté.',
    pitfall: 'きのう, きょう, あした ne prennent jamais に : きのう みました (pas きのうに).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'きのう パンを かいました。',
        choices: ['Hier, j’ai acheté du pain.', 'Hier, j’ai mangé du pain.', 'Aujourd’hui, j’achète du pain.'],
        explanation: 'かいました = j’ai acheté ; きのう = hier.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Passé de のみます :', choices: ['のみました', 'のみませんでした', 'のみます'], explanation: 'ます → ました.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je n’ai pas regardé la télé :',
        choices: ['テレビを みませんでした。', 'テレビを みません。', 'テレビを みました。'],
        explanation: 'Passé négatif : ませんでした.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'J’ai vu un ami :', jp: 'ともだち＿ あいました。', choices: ['に', 'を', 'で'], explanation: 'あいます se construit avec に.'),
      OrderExercise(fr: 'Hier, j’ai regardé un film.', tiles: ['きのう', 'えいが', 'を', 'みました'], extra: ['に'], explanation: 'きのう sans に, puis えいがを みました.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'なにも たべませんでした。',
        choices: ['Je n’ai rien mangé.', 'J’ai tout mangé.', 'Je ne mange rien.'],
        explanation: 'なにも + ませんでした = je n’ai rien…',
      ),
      WriteExercise(fr: 'J’ai joué aux jeux vidéo.', answers: ['ゲームを しました'], explanation: 'ゲームを します = jouer aux jeux vidéo ; passé : しました.'),
      WriteExercise(fr: 'Je n’ai rien acheté.', answers: ['なにも かいませんでした'], explanation: 'なにも + かいませんでした.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’a fait Léo hier ?',
        jp: 'きのう レオさんは えいがを みました。きょうは がっこうへ いきます。',
        choices: ['Il a regardé un film.', 'Il est allé à l’école.', 'Il a joué aux jeux vidéo.'],
        explanation: 'きのう … えいがを みました = hier, il a regardé un film.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 13
  GrammarUnit(
    number: 13,
    title: 'くじから ごじまで',
    point: 'から 〜 まで, les jours',
    canDo: 'Je peux dire quand une activité commence et finit.',
    words: [
      UnitWord('〜から', 'depuis, à partir de'),
      UnitWord('〜まで', 'jusqu’à'),
      UnitWord('はたらきます', 'travailler'),
      UnitWord('やすみ', 'repos, congé'),
      UnitWord('げつようび', 'lundi'),
      UnitWord('きんようび', 'vendredi'),
      UnitWord('どようび', 'samedi'),
      UnitWord('にちようび', 'dimanche'),
    ],
    scene: [
      SceneLine('レオ', 'がっこうは なんじから なんじまでですか。', 'L’école, c’est de quelle heure à quelle heure ?'),
      SceneLine('ユキ', 'はちじはんから さんじまでです。', 'De 8 h 30 à 15 h.'),
      SceneLine('レオ', 'どようびも がっこうへ いきますか。', 'Tu vas aussi à l’école le samedi ?'),
      SceneLine('ユキ', 'いいえ。どようびは やすみです。にちようびも やすみです。', 'Non. Le samedi, c’est congé. Le dimanche aussi.'),
    ],
    note:
        'A から B まで = de A à B : くじから ごじまで = de 9 h à 5 h (17 h).\n'
        'Chacun s’emploie seul : げつようびから = à partir de lundi ; きんようびまで = jusqu’à vendredi.\n'
        'Les jours finissent par ようび : げつ (lune), か (feu), すい (eau), もく (bois), きん (or), ど (terre), にち (soleil).',
    pitfall: 'Avec から ou まで, pas de に en plus : くじから はたらきます.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'げつようびから きんようびまで はたらきます。',
        choices: ['Je travaille du lundi au vendredi.', 'Je me repose du lundi au vendredi.', 'Je travaille le lundi et le vendredi.'],
        explanation: 'から = depuis, まで = jusqu’à.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Dimanche :', choices: ['にちようび', 'げつようび', 'どようび'], explanation: 'にち = soleil : にちようび = dimanche.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'De 9 h à 17 h :', jp: 'くじ＿ ごじまで はたらきます。', choices: ['から', 'まで', 'に'], explanation: 'Le début prend から.'),
      OrderExercise(fr: 'Le samedi, c’est congé.', tiles: ['どようび', 'は', 'やすみ', 'です'], extra: ['から'], explanation: 'どようびは (thème) + やすみです.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'なんじまで べんきょうしますか。',
        choices: ['Jusqu’à quelle heure tu étudies ?', 'À partir de quelle heure tu étudies ?', 'Où étudies-tu ?'],
        explanation: 'なんじまで = jusqu’à quelle heure.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'De 8 h à midi : はちじから …', choices: ['じゅうにじまで', 'じゅうにじから', 'じゅうにじに'], explanation: 'La fin prend まで.'),
      WriteExercise(fr: 'Du lundi au vendredi.', answers: ['げつようびから きんようびまで'], explanation: 'げつようびから + きんようびまで.'),
      WriteExercise(fr: 'Le dimanche, c’est congé.', answers: ['にちようびは やすみです'], explanation: 'にちようびは + やすみです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : quand l’école de Léo finit-elle ?',
        jp: 'レオさんの がっこうは はちじはんから さんじまでです。どようびは やすみです。',
        choices: ['À 15 h.', 'À 8 h 30.', 'Le samedi.'],
        explanation: 'さんじまで = jusqu’à 3 h (15 h).',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 14
  GrammarUnit(
    number: 14,
    title: 'いっしょに たべませんか',
    point: 'ませんか / ましょう',
    canDo: 'Je peux inviter quelqu’un, accepter ou refuser.',
    words: [
      UnitWord('いっしょに', 'ensemble'),
      UnitWord('いいですね', 'bonne idée'),
      UnitWord('ちょっと', 'un peu (pour refuser poliment)'),
      UnitWord('ひるごはん', 'déjeuner'),
      UnitWord('こんど', 'la prochaine fois'),
      UnitWord('カラオケ', 'karaoké'),
      UnitWord('うたいます', 'chanter'),
      UnitWord('あそびます', 's’amuser, jouer'),
    ],
    scene: [
      SceneLine('レオ', 'ユキさん、いっしょに ひるごはんを たべませんか。', 'Yuki, on déjeune ensemble ?'),
      SceneLine('ユキ', 'いいですね。たべましょう！', 'Bonne idée. Mangeons !'),
      SceneLine('レオ', 'きょう、カラオケへ いきませんか。', 'Et si on allait au karaoké aujourd’hui ?'),
      SceneLine('ユキ', 'きょうは ちょっと……。こんど いきましょう。', 'Aujourd’hui, c’est un peu… Allons-y la prochaine fois.'),
    ],
    note:
        'Inviter : verbe en ませんか (« et si on… ? ») : いっしょに いきませんか = tu viens avec moi ?\n'
        'Proposer ou accepter : verbe en ましょう (« allons…, faisons… ») : いきましょう = allons-y !\n'
        'Refuser poliment : 〜は ちょっと…… (« c’est un peu… »), sans finir la phrase.',
    pitfall: 'ませんか ressemble à une négation, mais c’est une invitation : いきませんか ne veut pas dire « tu n’y vas pas ? ».',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'いっしょに あそびませんか。',
        choices: ['On s’amuse ensemble ?', 'Tu ne joues pas avec nous ?', 'On s’est amusés ensemble.'],
        explanation: 'ませんか = invitation.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Accepter une invitation à chanter :',
        choices: ['いいですね。うたいましょう！', 'うたいませんでした。', 'ちょっと……。'],
        explanation: 'いいですね + ましょう = bonne idée, chantons !',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Refuser poliment :',
        choices: ['きょうは ちょっと……。', 'いいですね。', 'いきましょう！'],
        explanation: '〜は ちょっと…… = refus poli, sans dire non.',
      ),
      OrderExercise(fr: 'On déjeune ensemble ?', tiles: ['いっしょに', 'ひるごはん', 'を', 'たべませんか'], extra: ['たべましょう'], explanation: 'Invitation : verbe en ませんか.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'こんど カラオケへ いきましょう。',
        choices: ['Allons au karaoké la prochaine fois.', 'Je suis allé au karaoké.', 'Tu ne vas pas au karaoké ?'],
        explanation: 'こんど = la prochaine fois ; ましょう = allons.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Allons-y !', choices: ['いきましょう！', 'いきませんか。', 'いきません。'], explanation: 'ましょう = allons…'),
      WriteExercise(fr: 'Bonne idée !', answers: ['いいですね'], explanation: 'いいですね.'),
      WriteExercise(fr: 'On chante ensemble ?', answers: ['いっしょに うたいませんか'], explanation: 'いっしょに + うたいませんか.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : Yuki accepte-t-elle ?',
        jp: 'レオ：どようび、えいがを みませんか。ユキ：どようびは ちょっと……。',
        choices: ['Non, pas samedi.', 'Oui, samedi.', 'Oui, la prochaine fois.'],
        explanation: 'どようびは ちょっと…… = samedi, ce n’est pas possible.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 15
  GrammarUnit(
    number: 15,
    title: 'にほんへ いきたいです',
    point: '〜たいです, ほしいです',
    canDo: 'Je peux dire ce dont j’ai envie.',
    words: [
      UnitWord('にほん', 'Japon'),
      UnitWord('りょこう', 'voyage'),
      UnitWord('ほしい', 'vouloir (une chose)'),
      UnitWord('くるま', 'voiture'),
      UnitWord('おかね', 'argent'),
      UnitWord('いつか', 'un jour'),
      UnitWord('やま', 'montagne'),
      UnitWord('のぼります', 'monter, escalader'),
    ],
    scene: [
      SceneLine('ユキ', 'やすみに なにを したいですか。', 'Qu’est-ce que tu as envie de faire pendant les vacances ?'),
      SceneLine('レオ', 'にほんを りょこうしたいです！やまに のぼりたいです。', 'J’ai envie de voyager au Japon ! De gravir une montagne.'),
      SceneLine('ユキ', 'いいですね。わたしは くるまが ほしいです。', 'Bonne idée. Moi, je veux une voiture.'),
      SceneLine('レオ', 'わたしは おかねが ほしいです……', 'Moi, je veux de l’argent…'),
    ],
    note:
        'Envie de faire : ます devient たいです. たべます → たべたいです = j’ai envie de manger.\n'
        'Négation : たくないです (たい se conjugue comme un adjectif en い).\n'
        'Vouloir une chose : ほしいです, avec が : くるまが ほしいです = je veux une voiture.',
    pitfall: 'たい et ほしい parlent de soi. Pour l’envie de quelqu’un d’autre, on dit autrement (plus tard).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'にほんへ いきたいです。',
        choices: ['J’ai envie d’aller au Japon.', 'Je suis allé au Japon.', 'Je vais au Japon.'],
        explanation: 'いきます → いきたいです = j’ai envie d’aller.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'J’ai envie de lire (よみます) :', choices: ['よみたいです', 'よみほしいです', 'よみましたい'], explanation: 'ます → たいです.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je veux de l’argent :',
        choices: ['おかねが ほしいです。', 'おかねを ほしいです。', 'おかねが たいです。'],
        explanation: 'Une chose qu’on veut : が + ほしいです.',
      ),
      OrderExercise(
        fr: 'J’ai envie de gravir une montagne.',
        tiles: ['やま', 'に', 'のぼりたいです'],
        extra: ['ほしい'],
        explanation: 'のぼります se construit avec に (on monte « sur » la montagne).',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'なにも したくないです。',
        choices: ['Je n’ai envie de rien faire.', 'Je n’ai rien fait.', 'J’ai envie de tout faire.'],
        explanation: 'したくない = pas envie de faire ; なにも = rien.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Négation de たべたいです :',
        choices: ['たべたくないです', 'たべたいじゃないです', 'たべないたいです'],
        explanation: 'たい se comporte comme un adjectif en い : たくないです.',
      ),
      WriteExercise(fr: 'Je veux une voiture.', answers: ['くるまが ほしいです'], explanation: 'くるま + が + ほしいです.'),
      WriteExercise(fr: 'Un jour, j’ai envie d’aller au Japon.', answers: ['いつか にほんへ いきたいです', 'いつか にほんに いきたいです'], explanation: 'いつか + にほんへ + いきたいです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : où Yuki a-t-elle envie d’aller ?',
        jp: 'レオさんは いつか にほんの やまに のぼりたいです。ユキさんは フランスへ いきたいです。',
        choices: ['En France.', 'Au Japon.', 'À la montagne.'],
        explanation: 'ユキさんは フランスへ いきたいです.',
      ),
    ],
  ),

  // ------------------------------------------------------------------ 16
  GrammarUnit(
    number: 16,
    title: 'でんしゃで きます',
    point: 'で (moyen), と (avec)',
    canDo: 'Je peux dire comment et avec qui je me déplace.',
    words: [
      UnitWord('バス', 'bus'),
      UnitWord('でんしゃ', 'train'),
      UnitWord('じてんしゃ', 'vélo'),
      UnitWord('あるいて', 'à pied'),
      UnitWord('ひとりで', 'seul(e)'),
      UnitWord('かぞく', 'famille'),
      UnitWord('〜と', 'avec ; et'),
      UnitWord('なんで', 'comment, avec quel moyen ?'),
    ],
    scene: [
      SceneLine('ユキ', 'なんで がっこうへ きますか。', 'Tu viens à l’école comment ?'),
      SceneLine('レオ', 'じてんしゃで きます。ユキさんは？', 'En vélo. Et toi ?'),
      SceneLine('ユキ', 'でんしゃで きます。ともだちと いっしょに きます。', 'En train. Je viens avec une amie.'),
      SceneLine('レオ', 'わたしは ひとりで きます。', 'Moi, je viens seul.'),
    ],
    note:
        'で après un moyen = avec quoi : バスで いきます = je vais en bus. (Après un lieu, で dit où l’action se passe.)\n'
        'と après une personne = avec qui : ともだちと いきます. On ajoute souvent いっしょに (ensemble).\n'
        'À pied : あるいて いきます, sans で. Seul : ひとりで.',
    pitfall: 'と relie aussi deux noms : パンと みず = du pain et de l’eau.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'でんしゃで かえります。',
        choices: ['Je rentre en train.', 'Je rentre à pied.', 'Je rentre avec un ami.'],
        explanation: 'でんしゃで = en train.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je vais en bus :', jp: 'バス＿ いきます。', choices: ['で', 'と', 'を'], explanation: 'Le moyen prend で.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je voyage en famille :', jp: 'かぞく＿ りょこうします。', choices: ['と', 'で', 'を'], explanation: 'Avec qui : と.'),
      OrderExercise(fr: 'Je vais à l’école à vélo.', tiles: ['じてんしゃ', 'で', 'がっこう', 'へ', 'いきます'], extra: ['と'], explanation: 'Moyen + で, lieu + へ, verbe.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'J’y vais à pied :',
        choices: ['あるいて いきます。', 'あるいてで いきます。', 'あるいてと いきます。'],
        explanation: 'あるいて se suffit : pas de で.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ひとりで えいがを みました。',
        choices: ['J’ai regardé un film seul.', 'J’ai regardé un film avec un ami.', 'J’ai regardé un film en famille.'],
        explanation: 'ひとりで = seul.',
      ),
      WriteExercise(fr: 'Je viens en bus.', answers: ['バスで きます'], explanation: 'バス + で + きます.'),
      WriteExercise(fr: 'Je mange avec un ami.', answers: ['ともだちと たべます', 'ともだちと いっしょに たべます'], explanation: 'ともだち + と + たべます.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : avec qui Yuki a-t-elle voyagé ?',
        jp: 'ユキさんは かぞくと でんしゃで りょこうしました。',
        choices: ['En famille.', 'Avec Léo.', 'Seule.'],
        explanation: 'かぞくと = avec sa famille.',
      ),
    ],
  ),
];

// ---------------------------------------------------------------- mini-cours

const palier3 = <GrammarUnit>[
  // ------------------------------------------------------------------ 17
  GrammarUnit(
    number: 17,
    title: 'たのしかったです',
    point: 'Le passé des adjectifs',
    canDo: 'Je peux dire comment c’était.',
    words: [
      UnitWord('たのしい', 'amusant, agréable'),
      UnitWord('むずかしい', 'difficile'),
      UnitWord('やさしい', 'facile ; gentil'),
      UnitWord('さむい', 'froid (temps)'),
      UnitWord('あつい', 'chaud (temps)'),
      UnitWord('てんき', 'le temps (qu’il fait)'),
      UnitWord('しけん', 'examen'),
      UnitWord('パーティー', 'fête'),
    ],
    scene: [
      SceneLine('レオ', 'きのうの パーティーは たのしかったです。', 'La fête d’hier était sympa.'),
      SceneLine('ユキ', 'しけんは むずかしかったですか。', 'Et l’examen, il était difficile ?'),
      SceneLine('レオ', 'いいえ、むずかしくなかったです。やさしかったです。', 'Non, il n’était pas difficile. Il était facile.'),
      SceneLine('ユキ', 'よかったです！', 'Tant mieux !'),
    ],
    note:
        'Adjectif en い au passé : い devient かったです. たのしい → たのしかったです (c’était amusant).\n'
        'Au passé négatif : くなかったです. むずかしい → むずかしくなかったです (ce n’était pas difficile).\n'
        'Adjectif en な : でした et じゃなかったです. しずか → しずかでした (c’était calme).',
    pitfall: 'いい est irrégulier : c’était bien = よかったです, jamais « いかったです ».',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'きのうは さむかったです。',
        choices: ['Hier, il faisait froid.', 'Aujourd’hui, il fait froid.', 'Hier, il faisait chaud.'],
        explanation: 'さむかった = passé de さむい ; きのう = hier.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'たのしい au passé :', choices: ['たのしかったです', 'たのしいでした', 'たのしでした'], explanation: 'Adjectif en い : い → かったです.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'しずか au passé :', choices: ['しずかでした', 'しずかかったです', 'しずかったです'], explanation: 'Adjectif en な : でした.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'C’était bien (いい) :', choices: ['よかったです', 'いかったです', 'いいでした'], explanation: 'いい est irrégulier : よかったです.'),
      OrderExercise(fr: 'L’examen était difficile.', tiles: ['しけん', 'は', 'むずかしかったです'], extra: ['むずかしいでした'], explanation: 'Adjectif en い : むずかしい → むずかしかったです.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'パーティーは たのしくなかったです。',
        choices: ['La fête n’était pas amusante.', 'La fête était amusante.', 'La fête n’est pas amusante.'],
        explanation: 'くなかったです = passé négatif.',
      ),
      WriteExercise(fr: 'Il faisait chaud.', answers: ['あつかったです'], explanation: 'あつい → あつかったです.'),
      WriteExercise(fr: 'Le film était intéressant.', answers: ['えいがは おもしろかったです'], explanation: 'えいが + は + おもしろかったです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : comment était la fête ?',
        jp: 'きのうは さむかったです。パーティーは たのしかったです。',
        choices: ['Amusante.', 'Froide.', 'Difficile.'],
        explanation: 'パーティーは たのしかったです = la fête était amusante.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 18
  GrammarUnit(
    number: 18,
    title: 'だれが きましたか',
    point: 'が après だれ, なに : qui a fait ?',
    canDo: 'Je peux demander qui a fait quelque chose, et répondre.',
    words: [
      UnitWord('つくります', 'faire, fabriquer, cuisiner'),
      UnitWord('ケーキ', 'gâteau'),
      UnitWord('おとうと', 'mon petit frère'),
      UnitWord('いもうと', 'ma petite sœur'),
      UnitWord('あに', 'mon grand frère'),
      UnitWord('あね', 'ma grande sœur'),
      UnitWord('まど', 'fenêtre'),
      UnitWord('あけます', 'ouvrir'),
    ],
    scene: [
      SceneLine('せんせい', 'まどを だれが あけましたか。', 'Qui a ouvert la fenêtre ?'),
      SceneLine('レオ', 'わたしが あけました。', 'C’est moi.'),
      SceneLine('ユキ', 'この ケーキは だれが つくりましたか。', 'Et ce gâteau, qui l’a fait ?'),
      SceneLine('レオ', 'いもうとが つくりました。', 'C’est ma petite sœur.'),
    ],
    note:
        'Quand le sujet est un mot de question (だれ, なに), il prend が, jamais は : だれが きましたか = qui est venu ?\n'
        'La réponse garde が : たなかさんが きました = c’est M. Tanaka qui est venu.\n'
        'が met en avant QUI fait l’action ; は annonce seulement de quoi on parle.',
    pitfall: '« だれは きましたか » est faux : un mot de question ne peut pas être le thème (は).',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Qui est venu ?', jp: 'だれ＿ きましたか。', choices: ['が', 'は', 'を'], explanation: 'Mot de question sujet : が.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あねが ケーキを つくりました。',
        choices: ['Ma grande sœur a fait un gâteau.', 'Ma petite sœur a fait un gâteau.', 'Ma grande sœur a mangé un gâteau.'],
        explanation: 'あね = grande sœur ; つくりました = a fait.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'C’est mon petit frère qui est venu :',
        jp: 'おとうと＿ きました。',
        choices: ['が', 'は', 'の'],
        explanation: 'Réponse à « qui ? » : が.',
      ),
      OrderExercise(
        fr: 'Qui a ouvert la fenêtre ?',
        tiles: ['まど', 'を', 'だれ', 'が', 'あけましたか'],
        extra: ['は'],
        explanation: 'だれ + が ; la fenêtre (ce qu’on ouvre) + を.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'だれが ケーキを たべましたか。',
        choices: ['Qui a mangé le gâteau ?', 'Qui a fait le gâteau ?', 'Qu’est-ce qu’il a mangé ?'],
        explanation: 'だれが = qui ; たべました = a mangé.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'あに, c’est :',
        choices: ['mon grand frère', 'mon petit frère', 'ma grande sœur'],
        explanation: 'あに = grand frère ; おとうと = petit frère ; あね = grande sœur.',
      ),
      WriteExercise(fr: 'Qui est venu ?', answers: ['だれが きましたか'], explanation: 'だれ + が + きましたか.'),
      WriteExercise(fr: 'C’est ma petite sœur qui l’a fait.', answers: ['いもうとが つくりました'], explanation: 'いもうと + が + つくりました.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui a fait le gâteau ?',
        jp: 'ユキさんが まどを あけました。レオさんが ケーキを つくりました。',
        choices: ['Léo.', 'Yuki.', 'Le professeur.'],
        explanation: 'レオさんが ケーキを つくりました.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 19
  GrammarUnit(
    number: 19,
    title: 'にほんごが できます',
    point: 'じょうず / へた, できます, わかります',
    canDo: 'Je peux dire ce que je sais faire.',
    words: [
      UnitWord('じょうず', 'doué, bon en'),
      UnitWord('へた', 'pas doué, nul en'),
      UnitWord('できます', 'savoir faire, pouvoir'),
      UnitWord('わかります', 'comprendre'),
      UnitWord('にほんご', 'le japonais (langue)'),
      UnitWord('えいご', 'l’anglais'),
      UnitWord('りょうり', 'cuisine (plats)'),
      UnitWord('うた', 'chanson, chant'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんは にほんごが できますか。', 'Léo, tu parles japonais ?'),
      SceneLine('レオ', 'はい、ちょっと できます。', 'Oui, un peu.'),
      SceneLine('ユキ', 'にほんごが じょうずです！', 'Tu parles bien japonais !'),
      SceneLine('レオ', 'いいえ、へたです。えいごは わかりません。', 'Mais non, je suis nul. Et l’anglais, je ne le comprends pas.'),
    ],
    note:
        'Avec すき (unité 8), じょうず, へた, できます et わかります, la chose prend が, pas を : にほんごが できます.\n'
        'じょうず et へた sont des adjectifs en な : りょうりが じょうずです = il cuisine bien.\n'
        'できます = savoir faire ; わかります = comprendre.',
    pitfall: 'On ne dit pas じょうず de soi-même : ça sonne vantard. Quand on te dit じょうずですね, réponds modestement : いいえ.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je parle japonais :',
        jp: 'にほんご＿ できます。',
        choices: ['が', 'を', 'で'],
        explanation: 'Avec できます, la chose prend が.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ユキさんは うたが じょうずです。',
        choices: ['Yuki chante bien.', 'Yuki aime chanter.', 'Yuki chante mal.'],
        explanation: 'うたが じょうず = bon en chant.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le contraire de じょうず :', choices: ['へた', 'きらい', 'しずか'], explanation: 'じょうず = doué ; へた = pas doué.'),
      OrderExercise(fr: 'Je comprends l’anglais.', tiles: ['えいご', 'が', 'わかります'], extra: ['を'], explanation: 'Avec わかります : が.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'レオさんは りょうりが へたです。',
        choices: ['Léo cuisine mal.', 'Léo cuisine bien.', 'Léo n’aime pas cuisiner.'],
        explanation: 'へた = pas doué.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Que veut dire わかりません ?',
        choices: ['Je ne comprends pas.', 'Je ne sais pas faire.', 'Je n’aime pas.'],
        explanation: 'わかります = comprendre.',
      ),
      WriteExercise(fr: 'Tu parles anglais ?', answers: ['えいごが できますか'], explanation: 'えいご + が + できますか.'),
      WriteExercise(fr: 'Léo cuisine bien.', answers: ['レオさんは りょうりが じょうずです', 'りょうりが じょうずです'], explanation: 'Thème + は, りょうり + が + じょうずです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : quelle langue Léo parle-t-il bien ?',
        jp: 'レオさんは えいごが できます。にほんごは ちょっと できます。',
        choices: ['L’anglais.', 'Le japonais.', 'Les deux, pareil.'],
        explanation: 'えいごが できます ; le japonais, seulement ちょっと (un peu).',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 20
  GrammarUnit(
    number: 20,
    title: 'ねこは いぬより ちいさいです',
    point: 'Comparer : より, ほうが, いちばん',
    canDo: 'Je peux comparer deux choses et dire ce que je préfère.',
    words: [
      UnitWord('〜より', 'que (pour comparer)'),
      UnitWord('〜ほう', 'le côté (A の ほうが = c’est A qui… )'),
      UnitWord('どちら', 'lequel des deux'),
      UnitWord('いちばん', 'le plus'),
      UnitWord('なか', 'dedans ; parmi'),
      UnitWord('ながい', 'long'),
      UnitWord('みじかい', 'court'),
      UnitWord('はやい', 'rapide ; tôt'),
    ],
    scene: [
      SceneLine('レオ', 'ねこと いぬと、どちらが すきですか。', 'Tu préfères les chats ou les chiens ?'),
      SceneLine('ユキ', 'ねこの ほうが すきです。いぬより しずかです。', 'Je préfère les chats. Ils sont plus calmes que les chiens.'),
      SceneLine('レオ', 'わたしは いぬの ほうが すきです。', 'Moi, je préfère les chiens.'),
      SceneLine('ユキ', 'まんがの なかで なにが いちばん すきですか。', 'Et parmi les mangas, lequel tu préfères ?'),
    ],
    note:
        'A は B より + adjectif : A est plus … que B. ねこは いぬより ちいさいです = le chat est plus petit que le chien.\n'
        'Entre deux : A と B と、どちらが … ですか. Réponse : A の ほうが … です.\n'
        'Parmi plusieurs : … の なかで なにが いちばん … ですか → … が いちばん … です.',
    pitfall: 'より se place APRÈS ce à quoi on compare : いぬより = « que le chien ». L’adjectif ne change pas.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le chat est plus petit que le chien :',
        jp: 'ねこは いぬ＿ ちいさいです。',
        choices: ['より', 'の', 'が'],
        explanation: 'より = que (comparaison).',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'バスより でんしゃの ほうが はやいです。',
        choices: ['Le train est plus rapide que le bus.', 'Le bus est plus rapide que le train.', 'Le train est aussi rapide que le bus.'],
        explanation: 'バスより = que le bus ; でんしゃの ほうが = c’est le train qui.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Que veut dire いちばん ?', choices: ['le plus', 'plus que', 'très'], explanation: 'いちばん = le plus, numéro un.'),
      OrderExercise(fr: 'Le chat est plus petit que le chien.', tiles: ['ねこ', 'は', 'いぬ', 'より', 'ちいさいです'], extra: ['が'], explanation: 'A は B より + adjectif.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'すしと パンと、どちらが すきですか。',
        choices: ['Tu préfères les sushis ou le pain ?', 'Tu aimes les sushis et le pain ?', 'Où sont les sushis et le pain ?'],
        explanation: 'どちら = lequel des deux.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je préfère les mangas :',
        jp: 'まんがの ＿ すきです。',
        choices: ['ほうが', 'よりが', 'いちばん'],
        explanation: 'Réponse à どちら : … の ほうが.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Parmi les mangas, lequel est le plus intéressant ?',
        jp: 'まんがの ＿ なにが いちばん おもしろいですか。',
        choices: ['なかで', 'より', 'ほうが'],
        explanation: 'Parmi plusieurs : の なかで.',
      ),
      WriteExercise(fr: 'Le chien est plus grand que le chat.', answers: ['いぬは ねこより おおきいです'], explanation: 'いぬ + は + ねこ + より + おおきいです.'),
      WriteExercise(fr: 'Je préfère les chiens.', answers: ['いぬの ほうが すきです', 'わたしは いぬの ほうが すきです'], explanation: 'いぬ + の ほうが + すきです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui est le plus rapide ?',
        jp: 'レオさんは ユキさんより おおきいです。ユキさんは レオさんより はやいです。',
        choices: ['Yuki.', 'Léo.', 'Ils sont pareils.'],
        explanation: 'ユキさんは レオさんより はやいです.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 21
  GrammarUnit(
    number: 21,
    title: 'りんごを みっつ ください',
    point: 'Acheter : ください, compter avec つ',
    canDo: 'Je peux acheter quelque chose et demander le prix.',
    words: [
      UnitWord('ください', 's’il vous plaît (donnez-moi)'),
      UnitWord('りんご', 'pomme'),
      UnitWord('ひとつ', 'un (objet)'),
      UnitWord('ふたつ', 'deux (objets)'),
      UnitWord('みっつ', 'trois (objets)'),
      UnitWord('いくつ', 'combien (d’objets)'),
      UnitWord('いくら', 'combien (prix)'),
      UnitWord('〜えん', 'yen'),
    ],
    scene: [
      SceneLine('レオ', 'すみません、この りんごは いくらですか。', 'Excusez-moi, combien coûtent ces pommes ?'),
      SceneLine('てんいん', 'ひとつ ひゃくえんです。', 'Cent yens pièce.'),
      SceneLine('レオ', 'みっつ ください。', 'Trois, s’il vous plaît.'),
      SceneLine('てんいん', 'さんびゃくえんです。', 'Ça fait trois cents yens.'),
    ],
    note:
        'Pour demander : chose + を + nombre + ください. りんごを みっつ ください = trois pommes, s’il vous plaît.\n'
        'Avec つ on compte presque tout jusqu’à 10 : ひとつ, ふたつ, みっつ, よっつ, いつつ… Combien ? = いくつ.\n'
        'Prix : いくらですか ; ひゃく = 100, せん = 1 000, えん = yen. Pour les autres compteurs (animaux, livres…), vois le mini-cours « Les compteurs ».',
    pitfall: 'Le son change : 300 = さんびゃく, 600 = ろっぴゃく, 800 = はっぴゃく.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'りんごを ふたつ ください。',
        choices: ['Deux pommes, s’il vous plaît.', 'Trois pommes, s’il vous plaît.', 'Il y a deux pommes.'],
        explanation: 'ふたつ = deux ; ください = s’il vous plaît.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Pour demander le prix :',
        choices: ['いくらですか', 'いくつですか', 'なんさいですか'],
        explanation: 'いくら = combien (prix) ; いくつ = combien (d’objets).',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Trois (avec つ) :', choices: ['みっつ', 'さんつ', 'みつ'], explanation: 'ひとつ, ふたつ, みっつ.'),
      OrderExercise(fr: 'Une pomme, s’il vous plaît.', tiles: ['りんご', 'を', 'ひとつ', 'ください'], extra: ['いくら'], explanation: 'Chose + を + nombre + ください.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'この ほんは ひゃくえんです。',
        choices: ['Ce livre coûte cent yens.', 'Ce livre coûte mille yens.', 'Ce livre coûte dix yens.'],
        explanation: 'ひゃく = 100.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pour demander combien il y en a :', choices: ['いくつ', 'いくら', 'どこ'], explanation: 'いくつ = combien (d’objets).'),
      WriteExercise(fr: 'Deux, s’il vous plaît.', answers: ['ふたつ ください'], explanation: 'ふたつ + ください.'),
      WriteExercise(fr: 'C’est combien ?', answers: ['いくらですか'], explanation: 'いくら + ですか.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : combien Léo a-t-il payé ?',
        jp: 'りんごは ひとつ ひゃくえんです。レオさんは みっつ かいました。',
        choices: ['300 yens.', '100 yens.', '3 yens.'],
        explanation: 'Trois pommes à 100 yens : さんびゃくえん.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 22
  GrammarUnit(
    number: 22,
    title: 'いい てんきですね',
    point: 'ね et よ en fin de phrase',
    canDo: 'Je peux partager un avis ou prévenir quelqu’un.',
    words: [
      UnitWord('〜ね', 'hein ? n’est-ce pas ? (on partage)'),
      UnitWord('〜よ', 'tu sais ! (on informe)'),
      UnitWord('あめ', 'pluie'),
      UnitWord('かさ', 'parapluie'),
      UnitWord('ほんとう', 'vrai'),
      UnitWord('だいじょうぶ', 'ça va, pas de problème'),
      UnitWord('もう', 'déjà'),
      UnitWord('そう', 'ainsi, comme ça'),
    ],
    scene: [
      SceneLine('レオ', 'きょうは さむいですね。', 'Il fait froid aujourd’hui, hein.'),
      SceneLine('ユキ', 'そうですね。あしたは あめですよ。', 'C’est vrai. Et demain, il pleut, tu sais.'),
      SceneLine('レオ', 'ほんとうですか。かさが ありません。', 'C’est vrai ? Je n’ai pas de parapluie.'),
      SceneLine('ユキ', 'だいじょうぶですよ。わたしの かさが あります。', 'Pas de souci, j’ai un parapluie.'),
    ],
    note:
        'ね en fin de phrase : on cherche l’accord, comme « hein ? ». さむいですね = il fait froid, hein.\n'
        'よ en fin de phrase : on apprend quelque chose à l’autre, « tu sais ! ». あめですよ = il pleut, je te le dis.\n'
        'Réponse habituelle à ね : そうですね (oui, c’est vrai).',
    pitfall: 'Trop de よ sonne insistant, presque comme un reproche. Avec un professeur, utilise-le peu.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Il fait beau, hein ? (on partage)',
        jp: 'いい てんきです＿。',
        choices: ['ね', 'よ', 'か'],
        explanation: 'On cherche l’accord : ね.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Il y a un examen demain, tu sais !',
        jp: 'あした しけんが あります＿。',
        choices: ['よ', 'ね', 'の'],
        explanation: 'On informe : よ.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あめですよ。かさが ありますか。',
        choices: ['Il pleut, tu sais. Tu as un parapluie ?', 'Il fait beau. Tu as un parapluie ?', 'Il pleut, hein. Où est le parapluie ?'],
        explanation: 'あめですよ = il pleut, je te préviens.',
      ),
      OrderExercise(
        fr: 'Ce manga est intéressant, hein.',
        tiles: ['この', 'まんが', 'は', 'おもしろいです', 'ね'],
        extra: ['よ'],
        explanation: 'On partage un avis : ね à la fin.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'だいじょうぶですか。',
        choices: ['Ça va ?', 'C’est vrai ?', 'C’est déjà fini ?'],
        explanation: 'だいじょうぶ = ça va, pas de problème.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Que veut dire ほんとうですか ?',
        choices: ['C’est vrai ?', 'Ça va ?', 'C’est déjà l’heure ?'],
        explanation: 'ほんとう = vrai.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Ton amie dit : さむいですね。 Tu réponds :',
        choices: ['そうですね。', 'そうですよ。', 'さむいですか。'],
        explanation: 'Pour être d’accord avec un ね : そうですね.',
      ),
      WriteExercise(fr: 'Il fait chaud, hein.', answers: ['あついですね'], explanation: 'あついです + ね.'),
      WriteExercise(fr: 'Ça va, tu sais !', answers: ['だいじょうぶですよ'], explanation: 'だいじょうぶです + よ.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que dit Yuki ?',
        jp: 'レオさん、もう じゅうじですよ！',
        choices: ['Il est déjà 10 h, Léo !', 'Il est 10 h, hein ?', 'Il sera bientôt 10 h.'],
        explanation: 'もう = déjà ; よ = je te préviens.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 23
  GrammarUnit(
    number: 23,
    title: 'さむいから、いきません',
    point: 'から (parce que), けど (mais)',
    canDo: 'Je peux donner une raison et refuser poliment.',
    words: [
      UnitWord('〜から', 'parce que'),
      UnitWord('〜けど', 'mais'),
      UnitWord('いそがしい', 'occupé'),
      UnitWord('ひま', 'libre, disponible'),
      UnitWord('ねむい', 'avoir sommeil'),
      UnitWord('つかれます', 'se fatiguer (つかれました = je suis fatigué)'),
      UnitWord('おなか', 'ventre'),
      UnitWord('すきます', 'se vider (おなかが すきました = j’ai faim)'),
    ],
    scene: [
      SceneLine('ユキ', 'あした いっしょに やまへ いきませんか。', 'Tu viens à la montagne avec moi demain ?'),
      SceneLine('レオ', 'あしたは いそがしいですから、ちょっと…', 'Demain je suis occupé, alors…'),
      SceneLine('ユキ', 'どようびは ひまですか。', 'Et samedi, tu es libre ?'),
      SceneLine('レオ', 'ひまですけど、おかねが ありません。', 'Je suis libre, mais je n’ai pas d’argent.'),
      SceneLine('ユキ', 'だいじょうぶですよ。あるいて いきましょう！', 'Pas de problème. On ira à pied !'),
    ],
    note:
        'Phrase 1 + から, phrase 2 : parce que phrase 1, phrase 2. さむいですから、いきません = il fait froid, donc je n’y vais pas. La raison vient d’abord.\n'
        'Phrase 1 + けど, phrase 2 : phrase 1, mais phrase 2. いきたいですけど、いそがしいです.\n'
        'On peut s’arrêter sur から ou けど pour refuser poliment : いそがしいですから、ちょっと…',
    pitfall:
        'Ce から vient après une phrase ; celui de l’unité 13 (くじから = à partir de 9 h) vient après un nom. '
        'Et おなかが すきました (j’ai faim) n’a rien à voir avec すき (aimer).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Il fait froid, donc je n’y vais pas :',
        jp: 'さむいです＿、いきません。',
        choices: ['から', 'けど', 'まで'],
        explanation: 'Raison + から.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je veux y aller, mais je suis occupé :',
        jp: 'いきたいです＿、いそがしいです。',
        choices: ['けど', 'から', 'と'],
        explanation: 'Opposition : けど.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ねむいですから、もう ねます。',
        choices: ['J’ai sommeil, donc je vais me coucher.', 'Je n’ai pas sommeil, mais je me couche.', 'J’ai faim, donc je mange.'],
        explanation: 'ねむい = avoir sommeil ; から = donc.',
      ),
      OrderExercise(fr: 'J’ai faim.', tiles: ['おなか', 'が', 'すきました'], extra: ['すき'], explanation: 'おなかが すきました, mot à mot « le ventre s’est vidé ».'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ひまですけど、おかねが ありません。',
        choices: ['Je suis libre, mais je n’ai pas d’argent.', 'Je suis occupé, et je n’ai pas d’argent.', 'Je suis libre, donc j’ai de l’argent.'],
        explanation: 'ひま = libre ; けど = mais.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Que veut dire つかれました ?',
        choices: ['Je suis fatigué.', 'J’ai sommeil.', 'J’ai faim.'],
        explanation: 'つかれます = se fatiguer.',
      ),
      WriteExercise(fr: 'Je suis occupé, donc je n’y vais pas.', answers: ['いそがしいですから、いきません', 'いそがしいから、いきません'], explanation: 'Raison + から, puis la suite.'),
      WriteExercise(fr: 'C’est bon, mais c’est cher.', answers: ['おいしいですけど、たかいです', 'おいしいけど、たかいです'], explanation: 'おいしいです + けど + たかいです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : pourquoi Léo n’est-il pas allé au karaoké ?',
        jp: 'レオさんは つかれましたから、カラオケへ いきませんでした。',
        choices: ['Il était fatigué.', 'Il était occupé.', 'Il n’avait pas d’argent.'],
        explanation: 'つかれましたから = parce qu’il était fatigué.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 24
  GrammarUnit(
    number: 24,
    title: 'ぼくは ラーメンが すきです',
    point: 'は et が : le thème et le sujet',
    canDo: 'Je peux dire ce que j’aime, et opposer deux choses.',
    words: [
      UnitWord('ぼく', 'moi (garçon)'),
      UnitWord('ラーメン', 'ramen (nouilles)'),
      UnitWord('ごはん', 'riz cuit ; repas'),
      UnitWord('さかな', 'poisson'),
      UnitWord('にく', 'viande'),
      UnitWord('やさい', 'légumes'),
      UnitWord('あまい', 'sucré'),
      UnitWord('からい', 'épicé, piquant'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんは なにが すきですか。', 'Léo, qu’est-ce que tu aimes ?'),
      SceneLine('レオ', 'ぼくは ラーメンが すきです。にくも すきです。', 'Moi, j’aime les ramen. La viande aussi.'),
      SceneLine('ユキ', 'やさいは すきですか。', 'Et les légumes, tu aimes ?'),
      SceneLine('レオ', 'やさいは ちょっと…', 'Les légumes, bof…'),
      SceneLine('ユキ', 'わたしは さかなが いちばん すきです。', 'Moi, c’est le poisson que je préfère.'),
    ],
    note:
        'は annonce le thème, ce dont on parle ; が marque qui ou quoi, à l’intérieur de la phrase.\n'
        'ぼくは ラーメンが すきです = moi (thème), ce que j’aime, c’est les ramen. Même modèle : ユキさんは うたが じょうずです.\n'
        'は sert aussi à opposer : にくは たべますけど、さかなは たべません = la viande, j’en mange, mais le poisson, non.',
    pitfall: 'ぼく = « moi » pour un garçon, très fréquent dans les mangas ; わたし convient à tout le monde.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Moi, j’aime les ramen :',
        jp: 'ぼくは ラーメン＿ すきです。',
        choices: ['が', 'は', 'を'],
        explanation: 'Ce qu’on aime prend が.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le plus naturel pour « Yuki chante bien » :',
        jp: 'ユキさん＿ うたが じょうずです。',
        choices: ['は', 'を', 'で'],
        explanation: 'Thème (Yuki) + は ; ce qu’elle fait bien + が.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'わたしは やさいが きらいです。',
        choices: ['Je n’aime pas les légumes.', 'J’aime les légumes.', 'Je n’aime pas la viande.'],
        explanation: 'やさい = légumes ; きらい = ne pas aimer.',
      ),
      OrderExercise(fr: 'Moi, j’aime le poisson.', tiles: ['ぼく', 'は', 'さかな', 'が', 'すきです'], extra: ['を'], explanation: 'Thème + は, ce qu’on aime + が.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'にくは たべますけど、さかなは たべません。',
        choices: ['Je mange de la viande, mais pas de poisson.', 'Je mange du poisson, mais pas de viande.', 'Je ne mange ni viande ni poisson.'],
        explanation: 'は oppose les deux : にくは… さかなは….',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Que veut dire からい ?', choices: ['épicé', 'sucré', 'cher'], explanation: 'からい = épicé ; あまい = sucré.'),
      WriteExercise(fr: 'Qu’est-ce que tu aimes ?', answers: ['なにが すきですか'], explanation: 'なに + が + すきですか.'),
      WriteExercise(fr: 'Moi, j’aime les légumes.', answers: ['わたしは やさいが すきです', 'ぼくは やさいが すきです', 'やさいが すきです'], explanation: 'わたし (ou ぼく) + は, やさい + が + すきです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’aime Yuki ?',
        jp: 'レオさんは からい ラーメンが すきです。ユキさんは あまい ケーキが すきです。',
        choices: ['Les gâteaux sucrés.', 'Les ramen épicés.', 'Le poisson.'],
        explanation: 'ユキさんは あまい ケーキが すきです.',
      ),
    ],
  ),
];

const palier4 = <GrammarUnit>[
  // ------------------------------------------------------------------ 25
  GrammarUnit(
    number: 25,
    title: 'たべる、のむ、する',
    point: 'Les 3 groupes de verbes, forme du dictionnaire',
    canDo: 'Je peux trouver la forme courte d’un verbe.',
    words: [
      UnitWord('たべる', 'manger (forme courte de たべます)'),
      UnitWord('のむ', 'boire (forme courte de のみます)'),
      UnitWord('いく', 'aller'),
      UnitWord('くる', 'venir'),
      UnitWord('する', 'faire'),
      UnitWord('かく', 'écrire'),
      UnitWord('はなす', 'parler'),
      UnitWord('まつ', 'attendre'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、あした なにを する？', 'Léo, tu fais quoi demain ?'),
      SceneLine('レオ', 'としょかんで まんがを よむ。', 'Je lis des mangas à la bibliothèque.'),
      SceneLine('ユキ', 'わたしも いく！', 'Je viens aussi !'),
      SceneLine('レオ', 'くじに えきで まつ。', 'Je t’attends à la gare à 9 h.'),
    ],
    note:
        'Chaque verbe a une forme courte, celle du dictionnaire. Entre amis, on l’utilise à la place de ます : いきます → いく.\n'
        'Groupe 2 : ます devient る : たべます → たべる, みます → みる.\n'
        'Groupe 1 : le son avant ます passe de i à u : のみます → のむ, かきます → かく, まちます → まつ.\n'
        'Groupe 3, deux verbes seulement : します → する, きます → くる.',
    pitfall:
        'Avec え avant ます (たべます), c’est toujours le groupe 2. Avec い, il faut l’apprendre : '
        'みます → みる (groupe 2), mais のみます → のむ (groupe 1).',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Forme courte de たべます :', choices: ['たべる', 'たべう', 'たぶ'], explanation: 'Groupe 2 : ます → る.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Forme courte de のみます :', choices: ['のむ', 'のみる', 'のる'], explanation: 'Groupe 1 : み → む.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Forme courte de きます (venir) :', choices: ['くる', 'きる', 'こる'], explanation: 'Groupe 3 : きます → くる, à retenir.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'まいにち にほんごを はなす。',
        choices: ['Je parle japonais tous les jours.', 'Je parlais japonais tous les jours.', 'Je lis du japonais tous les jours.'],
        explanation: 'はなす = parler (forme courte de はなします).',
      ),
      OrderExercise(fr: 'Demain, je vais à l’école. (forme courte)', tiles: ['あした', 'がっこう', 'へ', 'いく'], extra: ['いきます'], explanation: 'Forme courte : いく.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Forme courte de まちます :', choices: ['まつ', 'まちる', 'まう'], explanation: 'Groupe 1 : ち → つ.'),
      WriteExercise(fr: 'Faire (forme courte).', answers: ['する'], explanation: 'Groupe 3 : します → する.'),
      WriteExercise(fr: 'Je lis un manga. (forme courte)', answers: ['まんがを よむ'], explanation: 'よみます → よむ.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que fera Léo demain ?',
        jp: 'あした、レオは としょかんで ほんを よむ。ユキも いく。',
        choices: ['Lire un livre à la bibliothèque.', 'Écrire à la bibliothèque.', 'Attendre à la gare.'],
        explanation: 'としょかんで ほんを よむ.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 26
  GrammarUnit(
    number: 26,
    title: 'きょうは でかけない',
    point: 'La forme en ない (négatif court)',
    canDo: 'Je peux dire ce que je ne fais pas, entre amis.',
    words: [
      UnitWord('〜ない', 'ne… pas (forme courte)'),
      UnitWord('でかける', 'sortir'),
      UnitWord('わすれる', 'oublier'),
      UnitWord('おぼえる', 'retenir, apprendre par cœur'),
      UnitWord('しゅくだい', 'devoirs'),
      UnitWord('いう', 'dire'),
      UnitWord('もつ', 'tenir, avoir sur soi'),
      UnitWord('ある', 'il y a, avoir (forme courte de あります)'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、きょう でかける？', 'Léo, tu sors aujourd’hui ?'),
      SceneLine('レオ', 'でかけない。しゅくだいが ある。', 'Non. J’ai des devoirs.'),
      SceneLine('ユキ', 'わたしは しゅくだいを しない！', 'Moi, je ne fais pas mes devoirs !'),
      SceneLine('レオ', 'せんせいに いうよ。', 'Je vais le dire au prof.'),
    ],
    note:
        'Groupe 2 : る → ない : たべる → たべない.\n'
        'Groupe 1 : le son en u passe en a, + ない : のむ → のまない, いく → いかない, まつ → またない. Mais う → わ : いう → いわない.\n'
        'Groupe 3 : する → しない, くる → こない. Et ある → ない tout court.',
    pitfall: 'う devient わ, pas あ : かう → かわない, いう → いわない. Et jamais « あらない » : おかねが ない.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'たべる → forme en ない :', choices: ['たべない', 'たべらない', 'たばない'], explanation: 'Groupe 2 : る → ない.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'いく → forme en ない :', choices: ['いかない', 'いきない', 'いくない'], explanation: 'Groupe 1 : く → か + ない.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'する → forme en ない :', choices: ['しない', 'すない', 'さない'], explanation: 'Groupe 3 : しない.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'ある (il y a) → forme en ない :', choices: ['ない', 'あらない', 'あない'], explanation: 'ある → ない.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'きょうは でかけない。',
        choices: ['Je ne sors pas aujourd’hui.', 'Je sors aujourd’hui.', 'Je ne suis pas sorti aujourd’hui.'],
        explanation: 'でかけない = ne sort pas.',
      ),
      OrderExercise(fr: 'Je ne bois pas d’eau. (forme courte)', tiles: ['みず', 'を', 'のまない'], extra: ['のみない'], explanation: 'のむ → のまない.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'しゅくだいを わすれない。',
        choices: ['Je n’oublie pas les devoirs.', 'J’oublie les devoirs.', 'Je ne fais pas les devoirs.'],
        explanation: 'わすれる → わすれない.',
      ),
      WriteExercise(fr: 'Je ne viens pas. (forme courte)', answers: ['こない'], explanation: 'くる → こない, à retenir.'),
      WriteExercise(fr: 'Je n’ai pas d’argent. (forme courte)', answers: ['おかねが ない'], explanation: 'ある → ない.'),
    ],
  ),
  // ------------------------------------------------------------------ 27
  GrammarUnit(
    number: 27,
    title: 'もう たべた？',
    point: 'La forme en た (passé court)',
    canDo: 'Je peux raconter ce que j’ai fait, entre amis.',
    words: [
      UnitWord('〜た', 'passé (forme courte)'),
      UnitWord('まだ', 'pas encore ; encore'),
      UnitWord('ぜんぶ', 'tout'),
      UnitWord('せんしゅう', 'la semaine dernière'),
      UnitWord('はじめて', 'pour la première fois'),
      UnitWord('つく', 'arriver'),
      UnitWord('おわる', 'finir'),
      UnitWord('かう', 'acheter'),
    ],
    scene: [
      SceneLine('レオ', 'ユキ、もう ひるごはんを たべた？', 'Yuki, tu as déjà déjeuné ?'),
      SceneLine('ユキ', 'たべた。レオは？', 'Oui. Et toi ?'),
      SceneLine('レオ', 'まだ。しゅくだいが おわらない。', 'Pas encore. Je n’arrive pas à finir mes devoirs.'),
      SceneLine('ユキ', 'わたしは きのう ぜんぶ した。', 'Moi, j’ai tout fait hier.'),
    ],
    note:
        'Forme en た = passé court. Groupe 2 : る → た : たべる → たべた.\n'
        'Groupe 1, selon le son final : う, つ, る → った (かう → かった) ; む, ぶ, ぬ → んだ (のむ → のんだ) ; く → いた (かく → かいた) ; ぐ → いだ ; す → した (はなす → はなした).\n'
        'Groupe 3 : した, きた. Exception : いく → いった. Passé négatif : ない → なかった (たべなかった).',
    pitfall: 'もう たべた？ (tu as déjà mangé ?) : si ce n’est pas fait, on répond まだ (pas encore), pas « たべなかった ».',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'たべる → passé court :', choices: ['たべた', 'たべった', 'たべいた'], explanation: 'Groupe 2 : る → た.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'のむ → passé court :', choices: ['のんだ', 'のみた', 'のった'], explanation: 'む → んだ.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'いく → passé court :', choices: ['いった', 'いいた', 'いきた'], explanation: 'Exception : いく → いった.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'かく → passé court :', choices: ['かいた', 'かった', 'かきた'], explanation: 'く → いた.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'せんしゅう はじめて すしを たべた。',
        choices: [
          'La semaine dernière, j’ai mangé des sushis pour la première fois.',
          'Cette semaine, je mange des sushis pour la première fois.',
          'La semaine dernière, je n’ai pas mangé de sushis.',
        ],
        explanation: 'せんしゅう = la semaine dernière ; はじめて = pour la première fois.',
      ),
      OrderExercise(fr: 'J’ai déjà déjeuné. (forme courte)', tiles: ['もう', 'ひるごはん', 'を', 'たべた'], extra: ['まだ'], explanation: 'もう + … + たべた.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'もう たべた？ Non, pas encore :', choices: ['まだ。', 'もう。', 'ぜんぶ。'], explanation: 'まだ = pas encore.'),
      WriteExercise(fr: 'Je suis allé à la gare. (forme courte)', answers: ['えきへ いった', 'えきに いった'], explanation: 'いく → いった.'),
      WriteExercise(fr: 'J’ai fini. (forme courte)', answers: ['おわった'], explanation: 'おわる → おわった.'),
    ],
  ),
  // ------------------------------------------------------------------ 28
  GrammarUnit(
    number: 28,
    title: 'これ、なに？',
    point: 'Parler entre amis : だ, questions sans か',
    canDo: 'Je peux parler comme dans les mangas.',
    words: [
      UnitWord('〜だ', 'est (forme courte de です)'),
      UnitWord('〜だった', 'était (forme courte de でした)'),
      UnitWord('うん', 'oui (familier)'),
      UnitWord('ううん', 'non (familier)'),
      UnitWord('ねえ', 'dis ! hé !'),
      UnitWord('おれ', 'moi (garçon, familier)'),
      UnitWord('きみ', 'toi'),
      UnitWord('すごい', 'génial, incroyable'),
    ],
    scene: [
      SceneLine('ユキ', 'ねえ、これ、なに？', 'Dis, c’est quoi, ça ?'),
      SceneLine('レオ', 'まんがだよ。きのう かった。', 'C’est un manga. Je l’ai acheté hier.'),
      SceneLine('ユキ', 'おもしろい？', 'Il est bien ?'),
      SceneLine('レオ', 'うん、すごい まんがだ！', 'Oui, c’est un manga génial !'),
    ],
    note:
        'Entre amis, et dans les mangas, です devient だ : ほんだ = c’est un livre. でした devient だった.\n'
        'Les adjectifs en い perdent simplement です : おもしろい！ Au passé : おもしろかった.\n'
        'La question se fait sans か, en montant la voix : これ、なに？ Oui / non = うん / ううん. Les particules は et を tombent souvent.',
    pitfall: 'Pas de だ après un adjectif en い (« おもしろいだ » est faux), ni dans une question : げんき？, pas « げんきだ？ ».',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'C’est un livre. (forme courte)', choices: ['ほんだ', 'ほんです', 'ほんだです'], explanation: 'です → だ.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'C’était amusant. (forme courte)',
        choices: ['たのしかった', 'たのしいだった', 'たのしかっただ'],
        explanation: 'Adjectif en い : かった, sans だ.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Oui (familier) :', choices: ['うん', 'ううん', 'ねえ'], explanation: 'うん = oui ; ううん = non.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'これ、なに？',
        choices: ['C’est quoi, ça ?', 'C’est qui ?', 'C’est à toi ?'],
        explanation: 'これは なんですか, en version courte.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'おれは がくせいだ。',
        choices: ['Je suis étudiant.', 'Tu es étudiant.', 'J’étais étudiant.'],
        explanation: 'おれ = moi (garçon) ; だ = est.',
      ),
      OrderExercise(fr: 'C’était un bon film. (forme courte)', tiles: ['いい', 'えいが', 'だった'], extra: ['でした'], explanation: 'でした → だった.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Entre amis, « tu vas bien ? » :',
        choices: ['げんき？', 'げんきだ？', 'げんきだか？'],
        explanation: 'Pas de だ dans une question.',
      ),
      WriteExercise(fr: 'C’est génial ! (forme courte)', answers: ['すごい'], explanation: 'Adjectif en い, sans です.'),
      WriteExercise(fr: 'Non. (familier)', answers: ['ううん'], explanation: 'ううん = non.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : Yuki est-elle étudiante ?',
        jp: 'レオ「きみは がくせい？」ユキ「うん、がくせいだよ。」',
        choices: ['Oui.', 'Non.', 'On ne sait pas.'],
        explanation: 'うん = oui.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 29
  GrammarUnit(
    number: 29,
    title: 'おきて、たべて、でかける',
    point: 'La forme en て : enchaîner les actions',
    canDo: 'Je peux raconter ma matinée.',
    words: [
      UnitWord('〜て', 'et (puis)'),
      UnitWord('あさごはん', 'petit-déjeuner'),
      UnitWord('シャワー', 'douche'),
      UnitWord('あびる', 'prendre (une douche)'),
      UnitWord('かお', 'visage'),
      UnitWord('あらう', 'laver'),
      UnitWord('ふく', 'vêtements'),
      UnitWord('きる', 'mettre (un vêtement)'),
    ],
    scene: [
      SceneLine('ユキ', 'レオは あさ なにを する？', 'Léo, tu fais quoi le matin ?'),
      SceneLine('レオ', 'しちじに おきて、シャワーを あびる。', 'Je me lève à 7 h et je prends une douche.'),
      SceneLine('レオ', 'ふくを きて、あさごはんを たべて、でかける。', 'Je m’habille, je prends le petit-déjeuner et je sors.'),
      SceneLine('ユキ', 'わたしは あさごはんを たべない…', 'Moi, je ne prends pas de petit-déjeuner…'),
    ],
    note:
        'La forme en て relie des actions dans l’ordre : おきて、たべて、でかける = je me lève, je mange, puis je sors.\n'
        'Elle se fait comme le passé court, avec て au lieu de た : たべた → たべて ; のんだ → のんで ; いった → いって.\n'
        'Le temps se met seulement sur le dernier verbe : おきて、でかけました = je me suis levé, puis je suis sorti.',
    pitfall: 'Si tu connais le passé court, tu connais la forme en て : た → て, だ → で. Même exception : いく → いって.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'たべる → forme en て :', choices: ['たべて', 'たべって', 'たべいて'], explanation: 'たべた → たべて.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'のむ → forme en て :', choices: ['のんで', 'のみて', 'のって'], explanation: 'のんだ → のんで.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'いく → forme en て :', choices: ['いって', 'いいて', 'いきて'], explanation: 'Exception : いって.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'おきて、かおを あらう。',
        choices: ['Je me lève et je me lave le visage.', 'Je me lave le visage, puis je me lève.', 'Je ne me lave pas le visage.'],
        explanation: 'Les actions suivent l’ordre de la phrase.',
      ),
      OrderExercise(
        fr: 'Je prends le petit-déjeuner, puis je sors.',
        tiles: ['あさごはん', 'を', 'たべて', 'でかける'],
        extra: ['たべた'],
        explanation: 'Premier verbe en て, dernier verbe normal.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'シャワーを あびて、ねた。',
        choices: ['J’ai pris une douche, puis je me suis couché.', 'Je prends une douche, puis je me couche.', 'Je me suis couché sans douche.'],
        explanation: 'Le dernier verbe (ねた) donne le passé à toute la phrase.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le passé se met :',
        choices: ['sur le dernier verbe', 'sur le premier verbe', 'sur tous les verbes'],
        explanation: 'Les autres restent en て.',
      ),
      WriteExercise(fr: 'Je me lève, puis je mange. (forme courte)', answers: ['おきて、たべる'], explanation: 'おきる → おきて.'),
      WriteExercise(
        fr: 'Je suis rentré, puis j’ai dormi. (forme courte)',
        answers: ['かえって、ねた', 'うちへ かえって、ねた', 'うちに かえって、ねた'],
        explanation: 'かえる → かえって (groupe 1).',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 30
  GrammarUnit(
    number: 30,
    title: 'ちょっと まってください',
    point: '〜てください (demander)',
    canDo: 'Je peux demander à quelqu’un de faire quelque chose.',
    words: [
      UnitWord('〜てください', 'faites…, s’il vous plaît'),
      UnitWord('すわる', 's’asseoir'),
      UnitWord('たつ', 'se lever (debout)'),
      UnitWord('はいる', 'entrer'),
      UnitWord('みせる', 'montrer'),
      UnitWord('おしえる', 'apprendre (à quelqu’un), indiquer'),
      UnitWord('もういちど', 'encore une fois'),
      UnitWord('ゆっくり', 'lentement'),
    ],
    scene: [
      SceneLine('せんせい', 'レオさん、はいってください。ここに すわってください。', 'Léo, entrez. Asseyez-vous ici.'),
      SceneLine('レオ', 'すみません、もういちど いってください。', 'Pardon, vous pouvez répéter ?'),
      SceneLine('せんせい', 'ここに…すわって…ください。', 'Ici… asseyez-vous… s’il vous plaît.'),
      SceneLine('レオ', 'はい！', 'D’accord !'),
    ],
    note:
        'Forme en て + ください = faites…, s’il vous plaît : まってください = attendez, s’il vous plaît.\n'
        'Entre amis, la forme en て seule suffit : まって！ = attends !\n'
        'Pour demander de ne pas faire : ないで + ください : たべないでください = ne mangez pas, s’il vous plaît.',
    pitfall: 'ください seul = « donnez-moi » (りんごを ください). Après la forme en て, il veut dire « faites, s’il vous plaît ».',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Attendez, s’il vous plaît :', choices: ['まってください', 'まつください', 'まちください'], explanation: 'まつ → まって + ください.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ゆっくり いってください。',
        choices: ['Parlez lentement, s’il vous plaît.', 'Répétez, s’il vous plaît.', 'Venez lentement, s’il vous plaît.'],
        explanation: 'ゆっくり = lentement ; いって = dites.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Ne mangez pas, s’il vous plaît :',
        choices: ['たべないでください', 'たべてないください', 'たべなくてください'],
        explanation: 'ないで + ください.',
      ),
      OrderExercise(fr: 'Montrez-moi un peu, s’il vous plaît.', tiles: ['ちょっと', 'みせて', 'ください'], extra: ['みて'], explanation: 'みせる (montrer) → みせて.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'もういちど いってください。',
        choices: ['Redites-le, s’il vous plaît.', 'Dites-le lentement, s’il vous plaît.', 'Ne le dites pas, s’il vous plaît.'],
        explanation: 'もういちど = encore une fois.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Entre amis, « attends ! » :', choices: ['まって！', 'まってください。', 'まちます。'], explanation: 'La forme en て seule.'),
      WriteExercise(fr: 'Asseyez-vous, s’il vous plaît.', answers: ['すわってください'], explanation: 'すわる → すわって.'),
      WriteExercise(fr: 'Apprenez-moi le japonais, s’il vous plaît.', answers: ['にほんごを おしえてください'], explanation: 'おしえる → おしえて.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que dit le panneau ?',
        jp: 'ここは としょかんです。たべないでください。',
        choices: ['Ne mangez pas ici.', 'Mangez ici.', 'La bibliothèque est fermée.'],
        explanation: 'たべないでください = ne mangez pas.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 31
  GrammarUnit(
    number: 31,
    title: 'いま べんきょうしている',
    point: '〜ている (en train de, état)',
    canDo: 'Je peux dire ce que je suis en train de faire.',
    words: [
      UnitWord('〜ている', 'être en train de ; état'),
      UnitWord('すむ', 'habiter'),
      UnitWord('しる', 'savoir, connaître'),
      UnitWord('けっこん', 'mariage'),
      UnitWord('ふる', 'tomber (pluie, neige)'),
      UnitWord('でんわ', 'téléphone'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、いま なにを している？', 'Léo, tu fais quoi, là ?'),
      SceneLine('レオ', 'べんきょうしている。ユキは？', 'Je travaille. Et toi ?'),
      SceneLine('ユキ', 'テレビを みている。あめが ふっているよ。', 'Je regarde la télé. Il pleut, tu sais.'),
      SceneLine('レオ', 'しっている。かさが ない…', 'Je sais. Je n’ai pas de parapluie…'),
    ],
    note:
        'Forme en て + いる : 1) une action en cours : たべている = je suis en train de manger ; '
        '2) un état qui dure : にほんに すんでいる = j’habite au Japon ; けっこんしている = je suis marié.\n'
        'Poli : 〜ています. Entre amis, le い tombe souvent : たべてる.\n'
        'しる s’emploie ainsi : しっています = je sais. Mais « je ne sais pas » = しりません.',
    pitfall: 'けっこんしている = je suis marié (état), pas « je suis en train de me marier ». Et すむ prend に : にほんに すんでいる.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je suis en train de manger :', choices: ['たべている', 'たべるいる', 'たべいる'], explanation: 'Forme en て + いる.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'いま あめが ふっている。',
        choices: ['Il pleut en ce moment.', 'Il va pleuvoir.', 'Il a plu.'],
        explanation: 'ふっている = est en train de tomber.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je suis marié (état) :', choices: ['けっこんしている', 'けっこんする', 'けっこんしない'], explanation: 'État qui dure : 〜ている.'),
      OrderExercise(fr: 'J’habite au Japon.', tiles: ['にほん', 'に', 'すんでいる'], extra: ['で'], explanation: 'すむ prend に.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ユキさんを しっていますか。',
        choices: ['Tu connais Yuki ?', 'Tu attends Yuki ?', 'Tu as vu Yuki ?'],
        explanation: 'しっています = connaître, savoir.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je ne sais pas (poli) :', choices: ['しりません', 'しっていません', 'しるません'], explanation: 'Au négatif : しりません.'),
      WriteExercise(fr: 'Je suis en train de lire. (forme courte)', answers: ['よんでいる', 'よんでる'], explanation: 'よむ → よんで + いる.'),
      WriteExercise(fr: 'Tu fais quoi ? (forme courte)', answers: ['なにを している', 'なに している', 'なにを してる', 'なに してる'], explanation: 'する → して + いる.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que fait Léo ?',
        jp: 'ユキさんは いま でんわを しています。レオさんは まんがを よんでいます。',
        choices: ['Il lit un manga.', 'Il téléphone.', 'Il dort.'],
        explanation: 'レオさんは まんがを よんでいます.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 32
  GrammarUnit(
    number: 32,
    title: 'しゃしんを とっても いいですか',
    point: '〜てもいい / 〜てはいけない',
    canDo: 'Je peux demander la permission.',
    words: [
      UnitWord('〜ても いい', 'on peut, j’ai le droit de'),
      UnitWord('〜ては いけない', 'il ne faut pas'),
      UnitWord('しゃしん', 'photo'),
      UnitWord('とる', 'prendre (une photo)'),
      UnitWord('たばこ', 'cigarette'),
      UnitWord('すう', 'fumer, aspirer'),
      UnitWord('つかう', 'utiliser'),
    ],
    scene: [
      SceneLine('レオ', 'せんせい、ここで しゃしんを とっても いいですか。', 'Monsieur, je peux prendre une photo ici ?'),
      SceneLine('せんせい', 'はい、いいですよ。', 'Oui, bien sûr.'),
      SceneLine('レオ', 'ここで パンを たべても いいですか。', 'Et je peux manger du pain ici ?'),
      SceneLine('せんせい', 'いいえ、きょうしつで たべては いけません。', 'Non, on ne mange pas en classe.'),
    ],
    note:
        'Forme en て + も いいですか = je peux… ? しゃしんを とっても いいですか = je peux prendre une photo ?\n'
        'Oui : はい、いいですよ. Interdit : forme en て + は いけません : ここで たばこを すっては いけません.\n'
        'Entre amis : 〜ても いい？ Dans les mangas, on entend aussi 〜ちゃ だめ (= 〜ては いけない).',
    pitfall: 'いけません est très fort. Pour refuser poliment, すみません、ちょっと… suffit.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je peux entrer ?',
        choices: ['はいっても いいですか', 'はいっては いいですか', 'はいるも いいですか'],
        explanation: 'Forme en て + も いいですか.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ここで しゃしんを とっては いけません。',
        choices: ['On ne doit pas prendre de photos ici.', 'On peut prendre des photos ici.', 'Prenez une photo ici, s’il vous plaît.'],
        explanation: '〜ては いけません = c’est interdit.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je peux l’utiliser ?', jp: 'つかっても ＿？', choices: ['いいですか', 'いけませんか', 'くださいか'], explanation: '〜ても いいですか.'),
      OrderExercise(fr: 'Je peux manger ici ?', tiles: ['ここで', 'たべても', 'いいですか'], extra: ['たべては'], explanation: 'Permission : 〜ても.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'まどを あけても いいですか。',
        choices: ['Je peux ouvrir la fenêtre ?', 'Ouvrez la fenêtre, s’il vous plaît.', 'Il ne faut pas ouvrir la fenêtre.'],
        explanation: 'あけても いいですか = je peux ouvrir ?',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pour dire oui à « 〜ても いいですか » :', choices: ['はい、いいですよ。', 'はい、いけません。', 'いいえ、いいです。'], explanation: 'はい、いいですよ.'),
      WriteExercise(fr: 'Je peux prendre une photo ?', answers: ['しゃしんを とっても いいですか'], explanation: 'とる → とって + も いいですか.'),
      WriteExercise(fr: 'Il ne faut pas fumer ici.', answers: ['ここで たばこを すっては いけません'], explanation: 'すう → すって + は いけません.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’est-ce qui est interdit à la bibliothèque ?',
        jp: 'としょかんで ほんを よんでも いいですけど、たべては いけません。',
        choices: ['Manger.', 'Lire.', 'Entrer.'],
        explanation: 'たべては いけません.',
      ),
    ],
  ),
];

const palier5 = <GrammarUnit>[
  // ------------------------------------------------------------------ 33
  GrammarUnit(
    number: 33,
    title: 'きのう みた えいが',
    point: 'Une phrase qui décrit un nom',
    canDo: 'Je peux préciser de quelle chose ou de quelle personne je parle.',
    words: [
      UnitWord('ひと', 'personne'),
      UnitWord('ところ', 'endroit'),
      UnitWord('みせ', 'magasin'),
      UnitWord('うる', 'vendre'),
      UnitWord('めがね', 'lunettes'),
      UnitWord('かける', 'mettre (des lunettes)'),
      UnitWord('ぼうし', 'chapeau, casquette'),
      UnitWord('かぶる', 'mettre (sur la tête)'),
    ],
    scene: [
      SceneLine('ユキ', 'きのう みた えいが、おもしろかった？', 'Le film que tu as vu hier, il était bien ?'),
      SceneLine('レオ', 'うん。ユキが すきな えいがだよ。', 'Oui. C’est un film que tu aimes.'),
      SceneLine('ユキ', 'めがねを かけている ひとは だれ？', 'C’est qui, la personne qui porte des lunettes ?'),
      SceneLine('レオ', 'まんがを うっている みせの ひとだよ。', 'C’est le monsieur du magasin qui vend des mangas.'),
    ],
    note:
        'Ce qui décrit un nom se met AVANT lui, comme un adjectif : きのう みた えいが = le film que j’ai vu hier.\n'
        'La phrase qui décrit est à la forme courte : みた, よむ, しない… (pas みました).\n'
        'Son sujet prend が (ou の), jamais は : レオが かった ほん = le livre que Léo a acheté.',
    pitfall: 'Pas de mot pour « que » ou « qui » : on colle la phrase devant le nom. めがねを かけている ひと = la personne qui porte des lunettes.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le film que j’ai vu hier :',
        choices: ['きのう みた えいが', 'えいが きのう みた', 'きのう みました えいが'],
        explanation: 'La description, à la forme courte, avant le nom.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'これは レオが かった ほんです。',
        choices: ['C’est le livre que Léo a acheté.', 'Léo a acheté ce livre hier.', 'C’est le livre que Léo va acheter.'],
        explanation: 'レオが かった = que Léo a acheté → ほん.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'La personne qui porte des lunettes :',
        choices: ['めがねを かけている ひと', 'ひと めがねを かけている', 'めがねを かけています ひと'],
        explanation: 'Forme courte + nom.',
      ),
      OrderExercise(fr: 'Le magasin qui vend des mangas.', tiles: ['まんが', 'を', 'うっている', 'みせ'], extra: ['うっています'], explanation: 'まんがを うっている → みせ.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ぼうしを かぶっている ひとは だれですか。',
        choices: ['Qui est la personne au chapeau ?', 'À qui est ce chapeau ?', 'Qui a acheté un chapeau ?'],
        explanation: 'ぼうしを かぶっている ひと = la personne qui porte un chapeau.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le livre que Léo a acheté :',
        jp: 'レオ＿ かった ほん',
        choices: ['が', 'は', 'を'],
        explanation: 'Dans la description, が (ou の), pas は.',
      ),
      WriteExercise(fr: 'Le livre que j’ai lu.', answers: ['よんだ ほん'], explanation: 'よんだ + ほん.'),
      WriteExercise(fr: 'Une personne que je connais.', answers: ['しっている ひと'], explanation: 'しっている + ひと.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui porte un chapeau ?',
        jp: 'めがねを かけている ひとは せんせいです。ぼうしを かぶっている ひとは ユキさんです。',
        choices: ['Yuki.', 'Le professeur.', 'Léo.'],
        explanation: 'ぼうしを かぶっている ひとは ユキさん.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 34
  GrammarUnit(
    number: 34,
    title: 'あしたは あめだと おもう',
    point: '〜と おもう (je pense que)',
    canDo: 'Je peux donner mon avis.',
    words: [
      UnitWord('おもう', 'penser'),
      UnitWord('たぶん', 'sans doute, peut-être'),
      UnitWord('きっと', 'sûrement'),
      UnitWord('ちがう', 'être différent ; c’est faux'),
      UnitWord('おなじ', 'pareil, même'),
      UnitWord('つまらない', 'ennuyeux'),
    ],
    scene: [
      SceneLine('ユキ', 'この まんが、おもしろいと おもう？', 'Tu trouves ce manga intéressant ?'),
      SceneLine('レオ', 'ちょっと つまらないと おもう。', 'Je le trouve un peu ennuyeux.'),
      SceneLine('ユキ', 'ちがうよ！ たぶん レオは まだ ぜんぶ よんでいない。', 'Mais non ! Tu ne l’as sans doute pas encore lu en entier.'),
      SceneLine('レオ', 'そうだね…', 'C’est vrai…'),
    ],
    note:
        'Forme courte + と おもいます = je pense que… : あした あめが ふると おもいます.\n'
        'Avec un nom ou un adjectif en な, on ajoute だ : あめだと おもう ; しずかだと おもう. Pas de だ après un adjectif en い : おもしろいと おもう.\n'
        'たぶん (sans doute) et きっと (sûrement) vont bien avec と おもう.',
    pitfall: 'Pour « je ne pense pas que… », le négatif va dans la phrase : こないと おもう (je pense qu’il ne viendra pas).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je pense qu’il pleuvra demain :',
        choices: ['あした あめが ふると おもう', 'あした あめが ふるを おもう', 'あした あめが ふるの おもう'],
        explanation: 'Forme courte + と おもう.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je pense que c’est calme :',
        jp: 'しずか＿ おもう。',
        choices: ['だと', 'と', 'だを'],
        explanation: 'Adjectif en な : だ + と.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'たぶん ユキさんは こないと おもう。',
        choices: ['Je pense que Yuki ne viendra sans doute pas.', 'Je pense que Yuki viendra sûrement.', 'Yuki pense qu’elle ne viendra pas.'],
        explanation: 'こない = ne vient pas ; たぶん = sans doute.',
      ),
      OrderExercise(
        fr: 'Je pense que ce manga est intéressant.',
        tiles: ['この', 'まんがは', 'おもしろいと', 'おもう'],
        extra: ['おもしろいだと'],
        explanation: 'Adjectif en い : pas de だ.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'それは ちがうと おもいます。',
        choices: ['Je pense que ce n’est pas ça.', 'Je pense que c’est pareil.', 'Je pense que c’est ennuyeux.'],
        explanation: 'ちがう = c’est différent, c’est faux.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Que veut dire おなじ ?', choices: ['pareil, même', 'différent', 'peut-être'], explanation: 'おなじ = pareil.'),
      WriteExercise(fr: 'Je pense que c’est ennuyeux.', answers: ['つまらないと おもう', 'つまらないと おもいます'], explanation: 'つまらない + と おもう.'),
      WriteExercise(fr: 'Je pense que c’est pareil.', answers: ['おなじだと おもう', 'おなじだと おもいます'], explanation: 'おなじ + だ + と おもう.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui aime le film ?',
        jp: 'レオは この えいがが つまらないと おもいます。ユキは おもしろいと おもいます。',
        choices: ['Yuki.', 'Léo.', 'Personne.'],
        explanation: 'ユキは おもしろいと おもいます.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 35
  GrammarUnit(
    number: 35,
    title: 'にほんへ いった ことが ある',
    point: '〜た ことが ある (déjà fait)',
    canDo: 'Je peux parler de ce que j’ai déjà fait dans ma vie.',
    words: [
      UnitWord('こと', 'chose, fait (〜た ことが ある = avoir déjà…)'),
      UnitWord('いちど', 'une fois'),
      UnitWord('ひこうき', 'avion'),
      UnitWord('のる', 'monter (dans un transport)'),
      UnitWord('うみ', 'mer'),
      UnitWord('およぐ', 'nager'),
    ],
    scene: [
      SceneLine('ユキ', 'レオは ひこうきに のった ことが ある？', 'Léo, tu as déjà pris l’avion ?'),
      SceneLine('レオ', 'うん。フランスから にほんへ ひこうきで きた。', 'Oui. Je suis venu de France au Japon en avion.'),
      SceneLine('ユキ', 'そうだね！ うみで およいだ ことは？', 'C’est vrai ! Et tu as déjà nagé dans la mer ?'),
      SceneLine('レオ', 'まだ ない。いつか およぎたい！', 'Pas encore. J’aimerais bien un jour !'),
    ],
    note:
        'Passé court + ことが あります = avoir déjà fait, au moins une fois dans sa vie : にほんへ いった ことが あります.\n'
        'Négatif : 〜た ことが ありません = je n’ai jamais… : すしを たべた ことが ありません.\n'
        'Question : 〜た ことが ありますか. Réponse : はい、いちど あります.',
    pitfall: 'Pour un fait précis et récent (hier, ce matin), on garde le passé simple : きのう すしを たべました. ことが ある parle d’expérience.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je suis déjà allé au Japon :',
        choices: ['にほんへ いった ことが あります', 'にほんへ いく ことが あります', 'にほんへ いきました ことが あります'],
        explanation: 'Passé court + ことが あります.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'すしを たべた ことが ありますか。',
        choices: ['Tu as déjà mangé des sushis ?', 'Tu manges des sushis ?', 'Tu veux manger des sushis ?'],
        explanation: 'たべた ことが ある = avoir déjà mangé.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je n’ai jamais nagé dans la mer :',
        choices: ['うみで およいだ ことが ありません', 'うみで およぐ ことが ありません', 'うみで およいで いません'],
        explanation: 'Jamais = 〜た ことが ありません.',
      ),
      OrderExercise(fr: 'J’ai déjà pris l’avion.', tiles: ['ひこうきに', 'のった', 'ことが', 'あります'], extra: ['のる'], explanation: 'のる → のった + ことが あります.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'いちど やまに のぼった ことが あります。',
        choices: ['Je suis déjà monté une fois sur une montagne.', 'Je veux monter une fois sur une montagne.', 'Je ne suis jamais monté sur une montagne.'],
        explanation: 'いちど = une fois.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Prendre le train :', jp: 'でんしゃ＿ のる', choices: ['に', 'を', 'で'], explanation: 'On monte « dans » : に.'),
      WriteExercise(
        fr: 'Je suis déjà allé au Japon.',
        answers: ['にほんへ いった ことが あります', 'にほんに いった ことが あります', 'にほんへ いった ことが ある', 'にほんに いった ことが ある'],
        explanation: 'いった + ことが あります.',
      ),
      WriteExercise(fr: 'Je n’ai jamais lu ce manga.', answers: ['この まんがを よんだ ことが ありません', 'この まんがを よんだ ことが ない'], explanation: 'よんだ + ことが ありません.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’est-ce que Léo n’a jamais fait ?',
        jp: 'レオさんは ひこうきに のった ことが あります。うみで およいだ ことは ありません。',
        choices: ['Nager dans la mer.', 'Prendre l’avion.', 'Venir au Japon.'],
        explanation: 'およいだ ことは ありません = n’a jamais nagé.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 36
  GrammarUnit(
    number: 36,
    title: 'よんだり ねたり した',
    point: '〜たり 〜たり する (des choses comme…)',
    canDo: 'Je peux raconter mon week-end.',
    words: [
      UnitWord('〜たり', '(citer des actions parmi d’autres)'),
      UnitWord('そうじ', 'ménage'),
      UnitWord('せんたく', 'lessive'),
      UnitWord('さんぽ', 'promenade'),
      UnitWord('おんがく', 'musique'),
      UnitWord('ギター', 'guitare'),
      UnitWord('ひく', 'jouer (d’un instrument)'),
    ],
    scene: [
      SceneLine('ユキ', 'やすみに なにを した？', 'Tu as fait quoi pendant les vacances ?'),
      SceneLine('レオ', 'そうじしたり、せんたくしたり した。', 'Du ménage, de la lessive…'),
      SceneLine('ユキ', 'たのしくないね…', 'Pas très drôle…'),
      SceneLine('レオ', 'ギターを ひいたり、さんぽしたりも したよ！', 'J’ai aussi joué de la guitare et je me suis promené !'),
    ],
    note:
        'Pour citer quelques actions parmi d’autres : passé court + り, puis する à la fin : よんだり ねたり します = je lis, je dors, ce genre de choses.\n'
        'Le temps se met sur する : よんだり ねたり しました.\n'
        'Une seule action marche aussi : さんぽしたり します = je fais, par exemple, des promenades.',
    pitfall: 'N’oublie pas する à la fin : « よんだり ねたり » tout seul est incomplet.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je lis, je dors, ce genre de choses :',
        choices: ['よんだり ねたり します', 'よむたり ねるたり します', 'よんで ねて たり します'],
        explanation: 'Passé court + り.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'おんがくを きいたり、ギターを ひいたり します。',
        choices: [
          'J’écoute de la musique, je joue de la guitare, ce genre de choses.',
          'J’écoute de la musique en jouant de la guitare.',
          'Je n’écoute pas de musique.',
        ],
        explanation: 'たり… たり = des choses comme.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le passé se met :',
        choices: ['sur する, à la fin', 'sur le premier verbe', 'nulle part'],
        explanation: 'よんだり ねたり しました.',
      ),
      OrderExercise(fr: 'J’ai fait le ménage, la lessive…', tiles: ['そうじしたり', 'せんたくしたり', 'しました'], extra: ['そうじして'], explanation: 'たり, たり, puis しました.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'にちようびは さんぽしたり、えいがを みたり します。',
        choices: ['Le dimanche, je me promène, je regarde des films…', 'Le dimanche, je me promène après le film.', 'Le dimanche, je ne fais rien.'],
        explanation: 'Deux exemples d’activités du dimanche.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'ひく s’emploie pour :',
        choices: ['jouer de la guitare', 'écouter de la musique', 'chanter'],
        explanation: 'ギターを ひく.',
      ),
      WriteExercise(fr: 'J’ai lu, j’ai dormi… (forme courte)', answers: ['よんだり ねたり した'], explanation: 'よんだり + ねたり + した.'),
      WriteExercise(fr: 'Je joue de la guitare.', answers: ['ギターを ひきます', 'ギターを ひく'], explanation: 'ギター + を + ひきます.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’a fait Léo samedi ?',
        jp: 'どようびに レオは そうじしたり、ギターを ひいたり しました。',
        choices: ['Le ménage et de la guitare.', 'La lessive et une promenade.', 'Rien.'],
        explanation: 'そうじしたり、ギターを ひいたり.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 37
  GrammarUnit(
    number: 37,
    title: 'ねる まえに',
    point: 'とき, まえに, あとで',
    canDo: 'Je peux dire quand ou dans quel ordre les choses se passent.',
    words: [
      UnitWord('〜とき', 'quand, au moment où'),
      UnitWord('〜まえに', 'avant (de)'),
      UnitWord('〜あとで', 'après'),
      UnitWord('こども', 'enfant'),
      UnitWord('わかい', 'jeune'),
      UnitWord('おじいさん', 'grand-père ; vieux monsieur'),
      UnitWord('おばあさん', 'grand-mère ; vieille dame'),
      UnitWord('けす', 'éteindre'),
    ],
    scene: [
      SceneLine('レオ', 'おじいさんは こどもの とき、なにを していましたか。', 'Grand-père, que faisais-tu quand tu étais enfant ?'),
      SceneLine('おじいさん', 'まいにち うみで およいでいたよ。', 'Je nageais dans la mer tous les jours.'),
      SceneLine('おじいさん', 'がっこうの あとで、ともだちと あそんでいた。', 'Après l’école, je jouais avec mes amis.'),
      SceneLine('レオ', 'いいですね！', 'Génial !'),
    ],
    note:
        'Forme du dictionnaire + まえに = avant de : ねる まえに、テレビを けす.\n'
        'Passé court + あとで = après avoir : たべた あとで、さんぽする. Avec un nom : の まえに, の あとで (しけんの あとで).\n'
        'とき = quand : こどもの とき (quand j’étais enfant), わかい とき, ひまな とき.',
    pitfall: 'まえに prend toujours la forme du dictionnaire, même au passé : ねる まえに (jamais « ねた まえに »). あとで prend toujours le passé.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Avant de dormir :', choices: ['ねる まえに', 'ねた まえに', 'ねて まえに'], explanation: 'Forme du dictionnaire + まえに.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Après avoir mangé :', choices: ['たべた あとで', 'たべる あとで', 'たべて あとで'], explanation: 'Passé court + あとで.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'こどもの とき、いぬが いました。',
        choices: ['Quand j’étais enfant, j’avais un chien.', 'Les enfants ont un chien.', 'Avant d’avoir des enfants, j’avais un chien.'],
        explanation: 'こどもの とき = quand j’étais enfant.',
      ),
      OrderExercise(fr: 'Avant de dormir, j’éteins la télé.', tiles: ['ねる', 'まえに', 'テレビを', 'けす'], extra: ['ねた'], explanation: 'ねる まえに + la suite.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'しけんの あとで、カラオケへ いきましょう。',
        choices: ['Allons au karaoké après l’examen.', 'Allons au karaoké avant l’examen.', 'Il y a un examen au karaoké.'],
        explanation: 'しけんの あとで = après l’examen.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Quand j’étais jeune :', choices: ['わかい とき', 'わかいの とき', 'わかい まえに'], explanation: 'Adjectif en い + とき.'),
      WriteExercise(fr: 'Avant de manger.', answers: ['たべる まえに'], explanation: 'たべる + まえに.'),
      WriteExercise(fr: 'Quand j’étais enfant.', answers: ['こどもの とき'], explanation: 'Nom + の + とき.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que faisait la grand-mère quand elle était jeune ?',
        jp: 'おばあさんは わかい とき、にほんごの せんせいでした。',
        choices: ['Professeur de japonais.', 'Étudiante en japonais.', 'Rien.'],
        explanation: 'にほんごの せんせいでした.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 38
  GrammarUnit(
    number: 38,
    title: 'かぜなので、やすみます',
    point: 'ので, 〜んです (expliquer)',
    canDo: 'Je peux expliquer pourquoi, poliment.',
    words: [
      UnitWord('〜ので', 'comme, parce que (doux)'),
      UnitWord('〜んです', 'c’est que… (explication)'),
      UnitWord('どうして', 'pourquoi'),
      UnitWord('かぜ', 'rhume'),
      UnitWord('びょうき', 'maladie, malade'),
      UnitWord('あたま', 'tête'),
      UnitWord('いたい', 'avoir mal, douloureux'),
      UnitWord('ねつ', 'fièvre'),
    ],
    scene: [
      SceneLine('せんせい', 'レオさん、どうしたんですか。', 'Léo, qu’est-ce qui se passe ?'),
      SceneLine('レオ', 'あたまが いたいんです。', 'C’est que j’ai mal à la tête.'),
      SceneLine('せんせい', 'ねつが ありますか。', 'Tu as de la fièvre ?'),
      SceneLine('レオ', 'はい。かぜなので、きょうは かえります。', 'Oui. Comme j’ai un rhume, je rentre aujourd’hui.'),
    ],
    note:
        'ので = comme, parce que. Comme から, mais plus doux et plus poli : つかれたので、かえります.\n'
        '〜んです explique, ou demande une explication : どうして たべないんですか (pourquoi tu ne manges pas ?) → あたまが いたいんです (c’est que j’ai mal à la tête). Entre amis : 〜んだ, ou 〜の ? pour une question.\n'
        'On les colle à la forme courte : いたいので, いくんです.',
    pitfall: 'Après un nom ou un adjectif en な : なので et なんです (かぜなので, びょうきなんです), jamais « かぜので ».',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Comme j’ai un rhume :', choices: ['かぜなので', 'かぜので', 'かぜだので'], explanation: 'Nom + なので.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あたまが いたいんです。',
        choices: ['C’est que j’ai mal à la tête.', 'Ma tête est grosse.', 'Tu as mal à la tête ?'],
        explanation: 'いたい + んです = explication.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pourquoi ?', choices: ['どうして', 'どこで', 'だれが'], explanation: 'どうして = pourquoi.'),
      OrderExercise(
        fr: 'Comme je suis fatigué aujourd’hui, je rentre.',
        tiles: ['きょうは', 'つかれたので', 'うちへ', 'かえります'],
        extra: ['つかれるので'],
        explanation: 'つかれた (passé) + ので.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'どうして こないんですか。',
        choices: ['Pourquoi tu ne viens pas ?', 'Quand est-ce que tu viens ?', 'Pourquoi tu viens ?'],
        explanation: 'こない + んですか = pourquoi… ?',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'J’ai de la fièvre :', choices: ['ねつが あります', 'ねつが います', 'ねつを します'], explanation: 'ねつが ある.'),
      WriteExercise(fr: 'C’est que je suis malade.', answers: ['びょうきなんです'], explanation: 'Nom + なんです.'),
      WriteExercise(fr: 'J’ai mal à la tête.', answers: ['あたまが いたいです', 'あたまが いたいんです'], explanation: 'あたま + が + いたいです.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : pourquoi Yuki n’est-elle pas venue ?',
        jp: 'ユキさんは かぜなので、きょう がっこうへ きませんでした。',
        choices: ['Elle a un rhume.', 'Elle était fatiguée.', 'Elle était au karaoké.'],
        explanation: 'かぜなので = comme elle a un rhume.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 39
  GrammarUnit(
    number: 39,
    title: 'しなければ ならない',
    point: '〜なければ ならない / 〜なくても いい',
    canDo: 'Je peux dire ce que je dois faire, ou pas.',
    words: [
      UnitWord('〜なければ ならない', 'il faut, je dois'),
      UnitWord('〜なくても いい', 'pas besoin de'),
      UnitWord('くすり', 'médicament'),
      UnitWord('びょういん', 'hôpital'),
      UnitWord('はらう', 'payer'),
      UnitWord('じかん', 'temps, heure'),
      UnitWord('いそぐ', 'se dépêcher'),
      UnitWord('はやく', 'tôt, vite'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、あそばない？', 'Léo, on va jouer ?'),
      SceneLine('レオ', 'しゅくだいを しなければ ならないんだ。', 'C’est que je dois faire mes devoirs.'),
      SceneLine('ユキ', 'あしたまで？', 'Pour demain ?'),
      SceneLine('レオ', 'ううん、きんようびまで。', 'Non, pour vendredi.'),
      SceneLine('ユキ', 'きょうは しなくても いいよ！', 'Alors pas besoin de les faire aujourd’hui !'),
    ],
    note:
        'Forme en ない : ない → なければ ならない = il faut : いかなければ なりません = je dois y aller.\n'
        'ない → なくても いい = pas besoin de : いかなくても いいです.\n'
        'Dans les mangas, on raccourcit : いかなきゃ！ (il faut que j’y aille !).',
    pitfall: 'Mot à mot : « si je n’y vais pas, ça ne va pas ». C’est long, d’où なきゃ à l’oral.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Je dois y aller :', choices: ['いかなければ なりません', 'いかなくても いいです', 'いきなければ なりません'], explanation: 'いかない → いかなければ.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'くすりを のまなければ なりません。',
        choices: ['Je dois prendre un médicament.', 'Je n’ai pas besoin de prendre de médicament.', 'Je ne prends pas de médicament.'],
        explanation: 'Un médicament se « boit » : くすりを のむ.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Pas besoin de payer :',
        choices: ['はらわなくても いいです', 'はらわなければ なりません', 'はらっても いいです'],
        explanation: 'はらわない → はらわなくても いい.',
      ),
      OrderExercise(fr: 'Je dois rentrer tôt.', tiles: ['はやく', 'かえらなければ', 'なりません'], extra: ['かえっても'], explanation: 'かえらない → かえらなければ なりません.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'じかんが ありますから、いそがなくても いいですよ。',
        choices: ['On a le temps, pas besoin de se dépêcher.', 'On n’a pas le temps, dépêche-toi.', 'On a le temps, mais dépêche-toi.'],
        explanation: 'いそがなくても いい = pas besoin de se dépêcher.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Dans les mangas, いかなければ devient :', choices: ['いかなきゃ', 'いかなくて', 'いかないで'], explanation: 'なければ → なきゃ.'),
      WriteExercise(
        fr: 'Je dois aller à l’hôpital.',
        answers: ['びょういんへ いかなければ なりません', 'びょういんに いかなければ なりません', 'びょういんへ いかなければ ならない', 'びょういんに いかなければ ならない'],
        explanation: 'いかなければ + なりません.',
      ),
      WriteExercise(fr: 'Pas besoin de venir.', answers: ['こなくても いいです', 'こなくても いい'], explanation: 'こない → こなくても いい.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : faut-il réviser ?',
        jp: 'あしたは しけんが ありませんから、べんきょうしなくても いいです。',
        choices: ['Non : pas d’examen demain.', 'Oui : il y a un examen.', 'Oui : tous les jours.'],
        explanation: 'べんきょうしなくても いい = pas besoin de réviser.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 40
  GrammarUnit(
    number: 40,
    title: 'おいしそう！',
    point: '〜そう (avoir l’air), 〜みたい (on dirait)',
    canDo: 'Je peux dire l’impression que donne une chose.',
    words: [
      UnitWord('〜そう', 'avoir l’air'),
      UnitWord('〜みたい', 'on dirait'),
      UnitWord('こわい', 'qui fait peur ; avoir peur'),
      UnitWord('へん', 'bizarre'),
      UnitWord('おもい', 'lourd'),
      UnitWord('かるい', 'léger'),
      UnitWord('つよい', 'fort'),
      UnitWord('ゆうれい', 'fantôme'),
    ],
    scene: [
      SceneLine('ユキ', 'この ケーキ、おいしそう！', 'Ce gâteau a l’air bon !'),
      SceneLine('レオ', 'うん。…ねえ、あの へや、こわそうだね。', 'Oui. Dis, cette pièce, là-bas, elle fait peur.'),
      SceneLine('ユキ', 'ゆうれいが いるみたい…', 'On dirait qu’il y a un fantôme…'),
      SceneLine('レオ', 'へんだね… はやく かえりたい！', 'C’est bizarre… Je veux vite rentrer !'),
    ],
    note:
        'Adjectif sans い (ou en な) + そう = avoir l’air : おいしそう (ça a l’air bon), しずかそう. Exception : いい → よさそう.\n'
        'Verbe en ます sans ます + そう = on dirait que ça va… : あめが ふりそう = on dirait qu’il va pleuvoir.\n'
        'Forme courte ou nom + みたい = on dirait : ゆうれいみたい = on dirait un fantôme.',
    pitfall: 'そう juge sur ce qu’on voit ; みたい donne une impression. Devant un nom, そう prend な : やさしそうな ひと.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Ça a l’air bon !', choices: ['おいしそう！', 'おいしいそう！', 'おいしみたい！'], explanation: 'おいし(い) + そう.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Ça a l’air bien (いい) :', choices: ['よさそう', 'いいそう', 'いさそう'], explanation: 'Exception : よさそう.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あめが ふりそうです。',
        choices: ['On dirait qu’il va pleuvoir.', 'Il pleut.', 'Il a plu.'],
        explanation: 'ふり(ます) + そう.',
      ),
      OrderExercise(fr: 'Ce sac a l’air lourd.', tiles: ['この', 'かばんは', 'おもそうです'], extra: ['おもいそうです'], explanation: 'おも(い) + そう.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あの ひとは ゆうれいみたいです。',
        choices: ['Cette personne ressemble à un fantôme.', 'Cette personne a peur des fantômes.', 'Cette personne a vu un fantôme.'],
        explanation: 'Nom + みたい = on dirait.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le contraire de おもい :', choices: ['かるい', 'つよい', 'こわい'], explanation: 'おもい = lourd ; かるい = léger.'),
      WriteExercise(fr: 'Ça a l’air effrayant.', answers: ['こわそう', 'こわそうです'], explanation: 'こわ(い) + そう.'),
      WriteExercise(fr: 'On dirait un rhume.', answers: ['かぜみたい', 'かぜみたいです'], explanation: 'かぜ + みたい.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : de quoi Léo a-t-il peur ?',
        jp: 'レオさんは つよそうですけど、ほんとうは ゆうれいが こわいです。',
        choices: ['Des fantômes.', 'De Yuki.', 'Des chiens.'],
        explanation: 'ゆうれいが こわい = avoir peur des fantômes.',
      ),
    ],
  ),
];

const palier6 = <GrammarUnit>[
  // ------------------------------------------------------------------ 41
  GrammarUnit(
    number: 41,
    title: 'ともだちが ほんを くれた',
    point: 'あげる / もらう / くれる (donner, recevoir)',
    canDo: 'Je peux dire qui a donné quoi à qui.',
    words: [
      UnitWord('あげる', 'donner (moi → les autres)'),
      UnitWord('くれる', 'donner (les autres → moi)'),
      UnitWord('もらう', 'recevoir'),
      UnitWord('プレゼント', 'cadeau'),
      UnitWord('たんじょうび', 'anniversaire'),
      UnitWord('はな', 'fleur'),
      UnitWord('はは', 'ma mère'),
      UnitWord('ありがとう', 'merci'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、たんじょうびだね！ これ、プレゼント。', 'Léo, c’est ton anniversaire ! Tiens, un cadeau.'),
      SceneLine('レオ', 'ありがとう！ ははも きのう ケーキを くれたよ。', 'Merci ! Ma mère aussi m’a offert un gâteau hier.'),
      SceneLine('ユキ', 'いいね！', 'Super !'),
      SceneLine('レオ', 'ユキの たんじょうびには、はなを あげるね。', 'Pour ton anniversaire, je t’offrirai des fleurs.'),
    ],
    note:
        'あげる = donner, de moi vers les autres : ユキに はなを あげる.\n'
        'くれる = donner, des autres vers moi (ou les miens) : ユキが はなを くれた = Yuki m’a offert des fleurs.\n'
        'もらう = recevoir. De qui : に (ou から) : ユキに はなを もらった = j’ai reçu des fleurs de Yuki.',
    pitfall: 'Quand ça vient vers moi, c’est くれる : jamais « ユキが わたしに あげた ».',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'J’ai donné un livre à Yuki :',
        choices: ['ユキに ほんを あげた', 'ユキに ほんを くれた', 'ユキに ほんを もらった'],
        explanation: 'De moi vers les autres : あげる.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Yuki m’a donné un livre :',
        choices: ['ユキが ほんを くれた', 'ユキが ほんを あげた', 'ユキが ほんを もらった'],
        explanation: 'Vers moi : くれる.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ははに はなを もらいました。',
        choices: ['J’ai reçu des fleurs de ma mère.', 'J’ai donné des fleurs à ma mère.', 'Ma mère a acheté des fleurs.'],
        explanation: 'もらう = recevoir ; ははに = de ma mère.',
      ),
      OrderExercise(fr: 'Yuki m’a donné un cadeau.', tiles: ['ユキが', 'プレゼントを', 'くれた'], extra: ['あげた'], explanation: 'Vers moi : くれた.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'たんじょうびに なにを もらいましたか。',
        choices: ['Qu’est-ce que tu as reçu pour ton anniversaire ?', 'Qu’est-ce que tu as offert pour ton anniversaire ?', 'C’est quand, ton anniversaire ?'],
        explanation: 'もらいました = as reçu.',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'J’ai reçu de mon ami :',
        jp: 'ともだち＿ もらった',
        choices: ['に', 'を', 'が'],
        explanation: 'De qui on reçoit : に (ou から).',
      ),
      WriteExercise(fr: 'J’ai donné des fleurs à ma mère.', answers: ['ははに はなを あげた', 'ははに はなを あげました'], explanation: 'ははに + はなを + あげた.'),
      WriteExercise(fr: 'Merci ! (familier)', answers: ['ありがとう'], explanation: 'Plus poli : ありがとう ございます.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qu’a reçu Léo ?',
        jp: 'レオは ユキに ほんを あげました。ユキは レオに ケーキを くれました。',
        choices: ['Un gâteau.', 'Un livre.', 'Des fleurs.'],
        explanation: 'ユキは レオに ケーキを くれました.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 42
  GrammarUnit(
    number: 42,
    title: 'てつだって くれて ありがとう',
    point: '〜て あげる / 〜て もらう / 〜て くれる (rendre service)',
    canDo: 'Je peux demander un service et remercier.',
    words: [
      UnitWord('〜て あげる', 'faire pour quelqu’un'),
      UnitWord('〜て くれる', 'quelqu’un fait pour moi'),
      UnitWord('〜て もらう', 'se faire faire, obtenir de quelqu’un'),
      UnitWord('てつだう', 'aider'),
      UnitWord('かす', 'prêter'),
      UnitWord('かりる', 'emprunter'),
      UnitWord('なおす', 'réparer'),
      UnitWord('みち', 'chemin, rue'),
    ],
    scene: [
      SceneLine('レオ', 'ユキ、この しゅくだい、ちょっと てつだって くれる？', 'Yuki, tu peux m’aider un peu pour ces devoirs ?'),
      SceneLine('ユキ', 'いいよ。', 'D’accord.'),
      SceneLine('レオ', 'てつだって くれて ありがとう！', 'Merci de m’avoir aidé !'),
      SceneLine('ユキ', 'こんど、まんがを かして くれる？', 'La prochaine fois, tu me prêtes un manga ?'),
      SceneLine('レオ', 'うん、かして あげる！', 'Oui, je te le prête !'),
    ],
    note:
        'Les mêmes verbes, après la forme en て, disent qu’on rend un service.\n'
        'てつだって あげる = j’aide (pour l’autre) ; てつだって くれる = quelqu’un m’aide ; てつだって もらう = je me fais aider.\n'
        'Pour demander : 〜て くれる？ (entre amis) ; pour remercier : 〜て くれて ありがとう.',
    pitfall: '〜て あげる envers un supérieur sonne condescendant : au professeur, on ne dit pas « おしえて あげます ».',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Yuki m’a aidé :',
        choices: ['ユキが てつだって くれた', 'ユキが てつだって あげた', 'ユキが てつだって もらった'],
        explanation: 'Un service vers moi : くれる.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'てつだって くれて ありがとう。',
        choices: ['Merci de m’avoir aidé.', 'Je t’aide, merci.', 'Merci, je vais t’aider.'],
        explanation: '〜て くれて ありがとう = merci de…',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Tu me prêtes ton stylo ?',
        choices: ['ペンを かして くれる？', 'ペンを かりて くれる？', 'ペンを かして あげる？'],
        explanation: 'かす = prêter ; vers moi : くれる.',
      ),
      OrderExercise(
        fr: 'Léo m’a réparé mon vélo.',
        tiles: ['レオに', 'じてんしゃを', 'なおして', 'もらった'],
        extra: ['あげた'],
        explanation: 'Mot à mot : « j’ai obtenu de Léo qu’il répare ».',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'みちを おしえて もらいました。',
        choices: ['On m’a indiqué le chemin.', 'J’ai indiqué le chemin.', 'Je me suis perdu.'],
        explanation: 'おしえて もらう = se faire indiquer.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Emprunter :', choices: ['かりる', 'かす', 'かえる'], explanation: 'かりる = emprunter ; かす = prêter.'),
      WriteExercise(fr: 'Je t’apprends ! (je te rends service)', answers: ['おしえて あげる', 'おしえて あげます'], explanation: 'おしえて + あげる.'),
      WriteExercise(fr: 'Merci de m’avoir aidé.', answers: ['てつだって くれて ありがとう'], explanation: 'てつだって くれて + ありがとう.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : qui a aidé pour les devoirs ?',
        jp: 'ユキは レオに まんがを かして もらいました。レオは ユキに しゅくだいを てつだって もらいました。',
        choices: ['Yuki.', 'Léo.', 'Le professeur.'],
        explanation: 'レオは ユキに てつだって もらいました = Léo s’est fait aider par Yuki.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 43
  GrammarUnit(
    number: 43,
    title: 'かんじが よめる',
    point: 'Le potentiel (pouvoir, savoir faire)',
    canDo: 'Je peux dire ce que je sais faire et ce que je ne peux pas faire.',
    words: [
      UnitWord('〜られる', 'pouvoir (faire)'),
      UnitWord('かんじ', 'kanji'),
      UnitWord('うんてん', 'conduite (うんてんする = conduire)'),
      UnitWord('はしる', 'courir'),
      UnitWord('ピアノ', 'piano'),
      UnitWord('ぜんぜん', 'pas du tout (avec un négatif)'),
      UnitWord('すこし', 'un peu'),
      UnitWord('もっと', 'plus, davantage'),
    ],
    scene: [
      SceneLine('せんせい', 'レオさん、この かんじが よめますか。', 'Léo, tu sais lire ce kanji ?'),
      SceneLine('レオ', 'すこし よめますけど、かけません。', 'Je sais un peu le lire, mais pas l’écrire.'),
      SceneLine('ユキ', 'わたしは ピアノが ひけるよ！', 'Moi, je sais jouer du piano !'),
      SceneLine('レオ', 'すごい！ ぼくは ぜんぜん ひけない。', 'Génial ! Moi, je ne sais pas du tout.'),
    ],
    note:
        'Groupe 2 : る → られる : たべる → たべられる (je peux manger). Entre amis, souvent たべれる.\n'
        'Groupe 1 : le son en u passe en e, + る : よむ → よめる, はなす → はなせる, いく → いける.\n'
        'Groupe 3 : する → できる (unité 19), くる → こられる. Ce qu’on peut faire prend souvent が : かんじが よめる.',
    pitfall: 'ぜんぜん va avec un négatif : ぜんぜん よめない = je ne sais pas lire du tout.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pouvoir lire (よむ) :', choices: ['よめる', 'よまれる', 'よみる'], explanation: 'Groupe 1 : む → める.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pouvoir manger (たべる) :', choices: ['たべられる', 'たべらる', 'たべえる'], explanation: 'Groupe 2 : る → られる.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Savoir nager (およぐ) :', choices: ['およげる', 'およがれる', 'およぎる'], explanation: 'Groupe 1 : ぐ → げる.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'にほんごが すこし はなせます。',
        choices: ['Je parle un peu japonais.', 'Je ne parle pas du tout japonais.', 'Je veux parler japonais.'],
        explanation: 'はなせます = je peux parler ; すこし = un peu.',
      ),
      OrderExercise(fr: 'Je ne sais pas du tout lire les kanji.', tiles: ['かんじが', 'ぜんぜん', 'よめない'], extra: ['よまない'], explanation: 'ぜんぜん + potentiel négatif.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'もっと はやく はしれますか。',
        choices: ['Tu peux courir plus vite ?', 'Tu cours vite ?', 'Tu veux courir plus vite ?'],
        explanation: 'はしれる = pouvoir courir ; もっと = plus.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pouvoir faire (する) :', choices: ['できる', 'される', 'しれる'], explanation: 'する → できる.'),
      WriteExercise(fr: 'Je peux venir demain.', answers: ['あした こられます', 'あした こられる', 'あした これる'], explanation: 'くる → こられる.'),
      WriteExercise(fr: 'Je sais conduire.', answers: ['うんてんが できます', 'うんてんが できる'], explanation: 'うんてん + が + できます.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que sait faire Yuki ?',
        jp: 'レオさんは かんじが すこし よめます。ユキさんは ピアノが ひけます。',
        choices: ['Jouer du piano.', 'Lire les kanji.', 'Conduire.'],
        explanation: 'ピアノが ひけます.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 44
  GrammarUnit(
    number: 44,
    title: 'よし、いこう！',
    point: 'Le volitif (allons-y !, je vais)',
    canDo: 'Je peux proposer, et encourager comme dans les mangas.',
    words: [
      UnitWord('〜よう', 'allons…, je vais… (forme courte de ましょう)'),
      UnitWord('がんばる', 'faire de son mieux'),
      UnitWord('はじめる', 'commencer'),
      UnitWord('そろそろ', 'bientôt, il est temps'),
      UnitWord('よし', 'bon ! allez !'),
      UnitWord('みんな', 'tout le monde'),
    ],
    scene: [
      SceneLine('レオ', 'そろそろ かえろう。', 'Il est temps de rentrer.'),
      SceneLine('ユキ', 'まだ はやいよ。もう すこし あそぼう！', 'C’est encore tôt. Jouons encore un peu !'),
      SceneLine('レオ', 'あした しけんだよ。', 'Demain, il y a l’examen.'),
      SceneLine('ユキ', 'よし、いっしょに がんばろう！', 'Bon, on va tout donner ensemble !'),
    ],
    note:
        'C’est la forme courte de 〜ましょう : いきましょう → いこう (allons-y !).\n'
        'Groupe 2 : る → よう : たべる → たべよう. Groupe 1 : le son en u passe en o, + う : いく → いこう, かえる → かえろう. Groupe 3 : しよう, こよう.\n'
        'Avec と おもう, on dit ce qu’on a l’intention de faire : いこうと おもう = je pense y aller.',
    pitfall: 'Dans les mangas, on l’entend partout : がんばろう！ (on va tout donner !), よし、いこう！ (allez, on y va !).',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Allons-y ! (forme courte)', choices: ['いこう！', 'いくよう！', 'いきよう！'], explanation: 'Groupe 1 : く → こう.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Mangeons ! (forme courte)', choices: ['たべよう！', 'たべろう！', 'たべこう！'], explanation: 'Groupe 2 : る → よう.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Faisons-le ! (する)', choices: ['しよう！', 'すろう！', 'さよう！'], explanation: 'する → しよう.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'そろそろ はじめよう。',
        choices: ['Bon, on commence.', 'On a déjà commencé.', 'On ne commence pas.'],
        explanation: 'はじめよう = commençons.',
      ),
      OrderExercise(fr: 'Allez, on donne tout, tous ensemble !', tiles: ['よし', 'みんなで', 'がんばろう'], extra: ['がんばる'], explanation: 'がんばる → がんばろう.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'こんど うみへ いこうと おもう。',
        choices: ['Je pense aller à la mer la prochaine fois.', 'Je suis allé à la mer la dernière fois.', 'On va à la mer maintenant !'],
        explanation: 'いこうと おもう = j’ai l’intention d’y aller.',
      ),
      WriteExercise(fr: 'Rentrons ! (forme courte)', answers: ['かえろう'], explanation: 'かえる (groupe 1) → かえろう.'),
      WriteExercise(fr: 'Je pense commencer demain.', answers: ['あした はじめようと おもう', 'あした はじめようと おもいます'], explanation: 'はじめよう + と おもう.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que veut Yuki ?',
        jp: 'レオ「そろそろ かえろう。」ユキ「まだ あそぼう！」',
        choices: ['Jouer encore.', 'Rentrer.', 'Réviser.'],
        explanation: 'あそぼう = jouons.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 45
  GrammarUnit(
    number: 45,
    title: 'ついたら、メールして',
    point: '〜たら (si, quand)',
    canDo: 'Je peux poser une condition et imaginer.',
    words: [
      UnitWord('〜たら', 'si ; quand, une fois que'),
      UnitWord('もし', 'si jamais'),
      UnitWord('おかねもち', 'riche'),
      UnitWord('メール', 'message, e-mail'),
      UnitWord('れんらく', 'contact (れんらくする = donner des nouvelles)'),
    ],
    scene: [
      SceneLine('ユキ', 'うちに ついたら、メールして。', 'Envoie-moi un message quand tu arrives chez toi.'),
      SceneLine('レオ', 'うん、れんらくするよ。', 'Oui, je te tiens au courant.'),
      SceneLine('ユキ', 'もし おかねもちだったら、なにを したい？', 'Si tu étais riche, tu ferais quoi ?'),
      SceneLine('レオ', 'にほんの やまに ぜんぶ のぼりたい！', 'Je grimperais toutes les montagnes du Japon !'),
    ],
    note:
        'Passé court + ら = si, ou quand (une fois que) : ついたら、でんわして = quand tu arrives, appelle-moi.\n'
        'もし (si jamais) insiste sur l’hypothèse : もし おかねもちだったら… = si j’étais riche…\n'
        'Nom ou adjectif en な : だったら ; adjectif en い : かったら (さむかったら = s’il fait froid).',
    pitfall: 'La première partie se passe avant la seconde : うちに かえったら、ねる = une fois rentré, je dors.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Quand tu arrives (つく) :', choices: ['ついたら', 'つくたら', 'ついだら'], explanation: 'ついた + ら.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あめが ふったら、いきません。',
        choices: ['S’il pleut, je n’y vais pas.', 'Il a plu, alors je n’y suis pas allé.', 'Même s’il pleut, j’y vais.'],
        explanation: 'ふったら = s’il pleut.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Si j’étais riche :', choices: ['もし おかねもちだったら', 'もし おかねもちたら', 'もし おかねもちかったら'], explanation: 'Nom + だったら.'),
      OrderExercise(fr: 'Quand j’arrive à la gare, je t’appelle.', tiles: ['えきに', 'ついたら', 'でんわする'], extra: ['つくたら'], explanation: 'ついたら + la suite.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'さむかったら、ふくを きて ください。',
        choices: ['Si tu as froid, mets un vêtement.', 'Il faisait froid, alors j’ai mis un vêtement.', 'Ne mets pas de vêtement.'],
        explanation: 'さむかったら = s’il fait froid.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'もし veut dire :', choices: ['si jamais', 'pas encore', 'déjà'], explanation: 'もし renforce « si ».'),
      WriteExercise(fr: 'Quand tu as fini, donne-moi des nouvelles.', answers: ['おわったら、れんらくして', 'おわったら、れんらくしてください'], explanation: 'おわったら + れんらくして.'),
      WriteExercise(fr: 'S’il fait beau, allons-y.', answers: ['いい てんきだったら、いこう', 'いい てんきだったら、いきましょう'], explanation: 'Nom + だったら.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : que propose cette phrase ?',
        jp: 'もし ひまだったら、あした いっしょに えいがを みない？',
        choices: ['Voir un film demain, si on est libre.', 'Voir un film aujourd’hui.', 'Ne pas voir de film.'],
        explanation: 'みない？ = on regarde ? (invitation).',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 46
  GrammarUnit(
    number: 46,
    title: 'みぎに まがると、えきが あります',
    point: '〜と, 〜ば (conditions)',
    canDo: 'Je peux indiquer un chemin.',
    words: [
      UnitWord('〜ば', 'si (condition)'),
      UnitWord('おす', 'appuyer, pousser'),
      UnitWord('ボタン', 'bouton'),
      UnitWord('あく', 's’ouvrir'),
      UnitWord('まっすぐ', 'tout droit'),
      UnitWord('まがる', 'tourner'),
      UnitWord('みぎ', 'droite'),
      UnitWord('ひだり', 'gauche'),
    ],
    scene: [
      SceneLine('レオ', 'すみません、えきは どこですか。', 'Excusez-moi, où est la gare ?'),
      SceneLine('おばあさん', 'まっすぐ いって、ひだりに まがると、えきが ありますよ。', 'Allez tout droit, et en tournant à gauche, vous verrez la gare.'),
      SceneLine('レオ', 'わかりました！', 'Compris !'),
      SceneLine('おばあさん', 'はしれば、くじの でんしゃに のれますよ。', 'Si vous courez, vous aurez le train de 9 h.'),
    ],
    note:
        'Forme du dictionnaire + と = quand…, à chaque fois (résultat automatique) : ボタンを おすと、あく = quand on appuie, ça s’ouvre. Pratique pour les chemins.\n'
        '〜ば = si (condition) : le son en u passe en e, + ば : いく → いけば, たべる → たべれば. Adjectif en い : やすい → やすければ.\n'
        'はやく いけば、すわれる = si on y va tôt, on pourra s’asseoir.',
    pitfall: 'Après と, pas d’ordre ni d’invitation : pour « quand tu arrives, appelle-moi », c’est たら (ついたら、でんわして).',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Quand on appuie sur le bouton, ça s’ouvre :',
        choices: ['ボタンを おすと、あく', 'ボタンを おすば、あく', 'ボタンを おしたと、あく'],
        explanation: 'Forme du dictionnaire + と.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'みぎに まがると、えきが あります。',
        choices: ['En tournant à droite, il y a la gare.', 'Tournez à droite à la gare.', 'La gare est à gauche.'],
        explanation: 'まがると = quand on tourne.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'いく → forme en ば :', choices: ['いけば', 'いくば', 'いかば'], explanation: 'く → け + ば.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'やすい → forme en ば :', choices: ['やすければ', 'やすいば', 'やすくば'], explanation: 'Adjectif en い : い → ければ.'),
      OrderExercise(
        fr: 'Allez tout droit, puis tournez à gauche.',
        tiles: ['まっすぐ', 'いって', 'ひだりに', 'まがってください'],
        extra: ['いくと'],
        explanation: 'Un ordre : forme en て, pas と.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'べんきょうすれば、わかります。',
        choices: ['Si tu étudies, tu comprendras.', 'Tu as étudié, donc tu comprends.', 'Même si tu étudies, tu ne comprendras pas.'],
        explanation: 'する → すれば.',
      ),
      WriteExercise(fr: 'Tournez à droite, s’il vous plaît.', answers: ['みぎに まがってください'], explanation: 'みぎに + まがって + ください.'),
      WriteExercise(fr: 'Si on y va tôt, on pourra s’asseoir.', answers: ['はやく いけば、すわれる', 'はやく いけば、すわれます'], explanation: 'いけば + すわれる (potentiel).'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : où est l’école ?',
        jp: 'まっすぐ いくと、みぎに がっこうが あります。ひだりに びょういんが あります。',
        choices: ['Tout droit, à droite.', 'Tout droit, à gauche.', 'Derrière la gare.'],
        explanation: 'みぎに がっこうが あります.',
      ),
    ],
  ),
  // ------------------------------------------------------------------ 47
  GrammarUnit(
    number: 47,
    title: 'せんせいに しかられた',
    point: 'Le passif',
    canDo: 'Je peux raconter ce qu’on m’a fait.',
    words: [
      UnitWord('〜られる', '(passif) être …, se faire …'),
      UnitWord('しかる', 'gronder'),
      UnitWord('ほめる', 'complimenter'),
      UnitWord('ぬすむ', 'voler (dérober)'),
      UnitWord('さいふ', 'portefeuille'),
      UnitWord('どろぼう', 'voleur'),
      UnitWord('かむ', 'mordre'),
      UnitWord('ふむ', 'marcher sur'),
    ],
    scene: [
      SceneLine('ユキ', 'レオ、げんきが ないね。', 'Léo, tu n’as pas l’air en forme.'),
      SceneLine('レオ', 'せんせいに しかられた。しゅくだいを わすれたから。', 'Je me suis fait gronder par le prof. J’avais oublié mes devoirs.'),
      SceneLine('ユキ', 'わたしは ほめられたよ！', 'Moi, il m’a félicitée !'),
      SceneLine('レオ', 'きのうは いぬに かまれたし…', 'Et hier, je me suis fait mordre par un chien…'),
    ],
    note:
        'Passif : forme en ない sans ない, + れる (groupe 1) ou られる (groupe 2). しかる → しから(ない) → しかられる ; ほめる → ほめられる. する → される, くる → こられる.\n'
        'Celui qui fait l’action prend に : せんせいに しかられた = je me suis fait gronder par le prof.\n'
        'Le passif japonais dit souvent qu’on a subi quelque chose : どろぼうに さいふを ぬすまれた = un voleur m’a volé mon portefeuille.',
    pitfall: 'Groupe 2 : passif et potentiel ont la même forme : たべられる = « pouvoir manger » ou « être mangé ». Le contexte décide.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Je me suis fait gronder par le prof :',
        choices: ['せんせいに しかられた', 'せんせいが しかられた', 'せんせいを しかられた'],
        explanation: 'Celui qui agit : に.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'ほめる → passif :', choices: ['ほめられる', 'ほめれる', 'ほまれる'], explanation: 'Groupe 2 : る → られる.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'ぬすむ → passif :', choices: ['ぬすまれる', 'ぬすめる', 'ぬすみられる'], explanation: 'Groupe 1 : む → まれる.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'いぬに かまれました。',
        choices: ['Je me suis fait mordre par un chien.', 'J’ai mordu un chien.', 'Le chien a mangé.'],
        explanation: 'かむ → かまれる.',
      ),
      OrderExercise(
        fr: 'Un voleur m’a volé mon portefeuille.',
        tiles: ['どろぼうに', 'さいふを', 'ぬすまれた'],
        extra: ['ぬすんだ'],
        explanation: 'Celui qui agit + に, puis le passif.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'せんせいに ほめられました。',
        choices: ['Le prof m’a félicité.', 'J’ai félicité le prof.', 'Le prof m’a grondé.'],
        explanation: 'ほめられる = être complimenté.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Au passif, celui qui fait l’action prend :', choices: ['に', 'を', 'で'], explanation: 'せんせいに しかられた.'),
      WriteExercise(fr: 'On m’a marché sur le pied. (ふむ, passif)', answers: ['ふまれた', 'ふまれました'], explanation: 'ふむ → ふまれる.'),
      WriteExercise(fr: 'Je me suis fait gronder par ma mère.', answers: ['ははに しかられた', 'ははに しかられました'], explanation: 'ははに + しかられた.'),
    ],
  ),
  // ------------------------------------------------------------------ 48
  GrammarUnit(
    number: 48,
    title: 'もう たべちゃった！',
    point: 'La langue des mangas : ちゃう, てる, じゃん, って',
    canDo: 'Je comprends les répliques familières des mangas.',
    words: [
      UnitWord('〜ちゃう', 'finir par…, oups (= 〜て しまう)'),
      UnitWord('〜てる', 'en train de (= 〜ている)'),
      UnitWord('じゃん', 'non ? n’est-ce pas ? (= じゃない)'),
      UnitWord('〜って', '(citation ou thème, familier)'),
      UnitWord('やばい', 'grave ! (mauvais ou génial)'),
      UnitWord('まじ', 'sérieux ?'),
      UnitWord('うそ', 'mensonge ; non, c’est pas vrai !'),
      UnitWord('ほんと', 'vrai (= ほんとう)'),
    ],
    scene: [
      SceneLine('ユキ', 'ねえ、わたしの ケーキは？', 'Dis, il est où, mon gâteau ?'),
      SceneLine('レオ', 'もう たべちゃった…', 'Je l’ai déjà mangé…'),
      SceneLine('ユキ', 'うそ！ まじで？', 'Non ! Sérieux ?'),
      SceneLine('レオ', 'ほんと。おいしかったよ。', 'Vrai. Il était bon.'),
      SceneLine('ユキ', 'レオって、ほんとに…！', 'Toi alors, vraiment… !'),
    ],
    note:
        '〜て しまう (finir par, sans le vouloir) devient 〜ちゃう : たべちゃった = je l’ai mangé (oups). Avec で : のんじゃった.\n'
        '〜ている devient 〜てる : なに してる？ = tu fais quoi ?\n'
        'じゃん = じゃない (n’est-ce pas ?) : いいじゃん！ ; って remplace と ou は : ユキって だれ？ = c’est qui, Yuki ? ; あした くるって = il dit qu’il vient demain.',
    pitfall: 'Ces formes sont très familières : parfaites entre amis et dans les mangas, à éviter avec un professeur. やばい dépend du ton : « c’est grave » ou « c’est génial ».',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'J’ai tout mangé (oups) :',
        choices: ['ぜんぶ たべちゃった', 'ぜんぶ たべてる', 'ぜんぶ たべじゃん'],
        explanation: 'たべて しまった → たべちゃった.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'なに している？ en version manga :', choices: ['なに してる？', 'なに しちゃう？', 'なに しってる？'], explanation: 'ている → てる.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'それ、いいじゃん！',
        choices: ['C’est bien, non ?', 'Ce n’est pas bien.', 'C’est quoi, ça ?'],
        explanation: 'じゃん = n’est-ce pas ?',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ユキって だれ？',
        choices: ['C’est qui, Yuki ?', 'Yuki a dit qui ?', 'Où est Yuki ?'],
        explanation: 'って = は (thème), en familier.',
      ),
      OrderExercise(fr: 'Il dit qu’il vient demain. (familier)', tiles: ['あした', 'くる', 'って'], extra: ['ちゃう'], explanation: 'って = と いっている.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'うそ！ veut dire :',
        choices: ['Non, c’est pas vrai !', 'Oui, c’est vrai.', 'Pardon !'],
        explanation: 'Mot à mot « mensonge ! » : on n’y croit pas.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'のんで しまった en version manga :', choices: ['のんじゃった', 'のんちゃった', 'のみちゃった'], explanation: 'で しまう → じゃう.'),
      WriteExercise(fr: 'J’ai oublié ! (oups, familier)', answers: ['わすれちゃった'], explanation: 'わすれて しまった → わすれちゃった.'),
      WriteExercise(fr: 'Tu fais quoi ? (version manga)', answers: ['なに してる', 'なにを してる'], explanation: 'している → してる.'),
      ChoiceExercise(
        ChoiceMode.read,
        prompt: 'Lis, puis réponds : comment réagit Yuki ?',
        jp: 'レオ「ケーキ、たべちゃった。」ユキ「うそ！ まじで？」',
        choices: ['Elle n’y croit pas.', 'Elle est contente.', 'Elle s’en fiche.'],
        explanation: 'うそ！ まじで？ = non ! sérieux ?',
      ),
    ],
  ),
];

/// Les mini-cours : des points propres au japonais, hors du parcours, à
/// faire quand on veut (conseillés après le palier 1). Même écran qu'une
/// unité ; numéros à partir de 101.
const miniCourses = <GrammarUnit>[
  GrammarUnit(
    number: 101,
    title: 'ねこが にひき います',
    point: 'Les compteurs',
    canDo: 'Je peux compter des animaux, des objets et des personnes.',
    words: [
      UnitWord('〜ひき', 'petits animaux (chat, chien, poisson)'),
      UnitWord('〜ほん', 'objets longs (stylo, bouteille, parapluie)'),
      UnitWord('〜まい', 'objets plats (feuille, ticket, assiette)'),
      UnitWord('〜さつ', 'livres, cahiers'),
      UnitWord('〜だい', 'machines, véhicules'),
      UnitWord('〜こ', 'petits objets (pomme, œuf)'),
      UnitWord('〜にん', 'personnes (à partir de 3)'),
      UnitWord('〜つ', 'n’importe quoi, de 1 à 10'),
    ],
    scene: [
      SceneLine('ユキ', 'レオさんの うちに いぬが いますか。', 'Léo, il y a un chien chez toi ?'),
      SceneLine('レオ', 'はい、にひき います。ねこも いっぴき います。', 'Oui, deux. Il y a aussi un chat.'),
      SceneLine('ユキ', 'まんがは なんさつ ありますか。', 'Et des mangas, tu en as combien ?'),
      SceneLine('レオ', 'さんじゅっさつ あります！', 'J’en ai trente !'),
    ],
    note:
        'En japonais, on ne compte pas avec un nombre seul : on ajoute un compteur, choisi selon la forme de la chose. '
        'Chat : ひき ; stylo : ほん ; ticket : まい ; livre : さつ ; vélo : だい ; pomme : こ ; personne : にん.\n'
        'Personnes : 1 = ひとり, 2 = ふたり, puis さんにん, よにん, ごにん…\n'
        'つ marche pour presque tout jusqu’à 10 : ひとつ, ふたつ, みっつ, よっつ, いつつ, むっつ, ななつ, やっつ, ここのつ, とお.\n'
        'Place : chose + が / を, puis le nombre avec son compteur, puis le verbe : ねこが にひき います.',
    pitfall:
        'Le son change avec 1, 3, 6, 8 et 10 : いっぴき, さんびき, ろっぴき, はっぴき, じゅっぴき ; '
        'いっぽん, さんぼん ; いっさつ ; いっこ. Dans le doute, つ (jusqu’à 10) n’est jamais faux.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pour compter des chats :', choices: ['ひき', 'ほん', 'まい'], explanation: 'Petits animaux : ひき.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pour compter des livres :', choices: ['さつ', 'まい', 'だい'], explanation: 'Livres et cahiers : さつ.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Pour compter des tickets :', choices: ['まい', 'ほん', 'こ'], explanation: 'Objets plats : まい.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Un chat :', choices: ['いっぴき', 'いちひき', 'ひとひき'], explanation: '1 + ひき = いっぴき (le son change).'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Deux personnes :', choices: ['ふたり', 'ににん', 'ふたつ'], explanation: '1 et 2 personnes sont spéciales : ひとり, ふたり.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ペンが さんぼん あります。',
        choices: ['Il y a trois stylos.', 'Il y a trois livres.', 'Il y a trois chats.'],
        explanation: 'ほん (ici ぼん) compte les objets longs, comme les stylos (ペン).',
      ),
      OrderExercise(
        fr: 'Il y a deux chiens.',
        tiles: ['いぬ', 'が', 'にひき', 'います'],
        extra: ['にほん'],
        explanation: 'Chose + が, nombre + compteur, verbe. (にほん = deux objets longs.)',
      ),
      WriteExercise(fr: 'Trois personnes.', answers: ['さんにん'], explanation: 'さん + にん.'),
      WriteExercise(fr: 'Il y a cinq livres.', answers: ['ほんが ごさつ あります'], explanation: 'ほん + が + ごさつ + あります.'),
    ],
  ),
  GrammarUnit(
    number: 102,
    title: 'しがつ ふつか',
    point: 'L’heure et la date',
    canDo: 'Je peux dire l’heure exacte et une date.',
    words: [
      UnitWord('〜ふん', 'minute(s) (parfois 〜ぷん)'),
      UnitWord('〜がつ', 'mois : いちがつ = janvier'),
      UnitWord('〜にち', 'jour du mois'),
      UnitWord('ついたち', 'le 1er (du mois)'),
      UnitWord('ふつか', 'le 2'),
      UnitWord('みっか', 'le 3'),
      UnitWord('とおか', 'le 10'),
      UnitWord('はつか', 'le 20'),
    ],
    scene: [
      SceneLine('ユキ', 'いま なんじ？', 'Il est quelle heure ?'),
      SceneLine('レオ', 'さんじ にじゅっぷんだよ。', '3 h 20.'),
      SceneLine('ユキ', 'レオの たんじょうびは いつ？', 'Ton anniversaire, c’est quand ?'),
      SceneLine('レオ', 'しがつ ふつか。ユキは？', 'Le 2 avril. Et toi ?'),
      SceneLine('ユキ', 'じゅうがつ とおか！', 'Le 10 octobre !'),
    ],
    note:
        'Minutes : ふん ou ぷん selon le nombre : いっぷん, にふん, さんぷん, よんぷん, ごふん, ろっぷん, ななふん, はっぷん, きゅうふん, じゅっぷん.\n'
        'Mois : nombre + がつ. Attention : しがつ (avril), しちがつ (juillet), くがつ (septembre).\n'
        'Jours : du 1 au 10, des mots à part : ついたち, ふつか, みっか, よっか, いつか, むいか, なのか, ようか, ここのか, とおか. '
        'Ensuite nombre + にち (じゅういちにち), sauf はつか (20), じゅうよっか (14) et にじゅうよっか (24).\n'
        'Ordre : mois, puis jour, puis heure : ごがつ みっか じゅうじ.',
    pitfall: 'ふつか veut dire « le 2 », mais aussi « deux jours ». Et いつか (le 5) se prononce comme いつか (un jour).',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le 1er du mois :', choices: ['ついたち', 'いちにち', 'いっか'], explanation: 'Le 1er = ついたち ; いちにち = une journée.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Avril :', choices: ['しがつ', 'よんがつ', 'よがつ'], explanation: '4 se lit し pour les mois.'),
      ChoiceExercise(ChoiceMode.choose, prompt: '10 minutes :', choices: ['じゅっぷん', 'じゅうふん', 'じゅっふん'], explanation: '10 + ふん = じゅっぷん.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Quelle heure est-il ?',
        jp: 'いま くじ じゅうごふんです。',
        choices: ['9 h 15.', '9 h 50.', '7 h 15.'],
        explanation: 'くじ = 9 h ; じゅうごふん = 15 minutes.',
      ),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'たんじょうびは しちがつ はつかです。',
        choices: ['Mon anniversaire, c’est le 20 juillet.', 'Mon anniversaire, c’est le 2 juillet.', 'Mon anniversaire, c’est le 20 avril.'],
        explanation: 'しちがつ = juillet ; はつか = le 20.',
      ),
      OrderExercise(fr: 'Le 3 mai, à 10 h.', tiles: ['ごがつ', 'みっか', 'じゅうじ'], extra: ['さんにち'], explanation: 'Mois, jour, heure.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le 20 du mois :', choices: ['はつか', 'にじゅうにち', 'ふつか'], explanation: 'Le 20 = はつか, un mot à part.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Septembre :', choices: ['くがつ', 'きゅうがつ', 'くうがつ'], explanation: '9 se lit く pour les mois.'),
      WriteExercise(fr: 'Il est 2 h 30.', answers: ['にじはんです', 'にじはん', 'にじ さんじゅっぷんです', 'にじ さんじゅっぷん'], explanation: 'はん = et demie.'),
      WriteExercise(fr: 'Le 1er janvier.', answers: ['いちがつ ついたち'], explanation: 'いちがつ + ついたち.'),
    ],
  ),
  GrammarUnit(
    number: 103,
    title: 'わたしの かぞく',
    point: 'La famille',
    canDo: 'Je peux parler de ma famille et de celle des autres.',
    words: [
      UnitWord('かぞく', 'famille'),
      UnitWord('きょうだい', 'frères et sœurs'),
      UnitWord('ちち', 'mon père'),
      UnitWord('おとうさん', 'père (le tien, ou « papa »)'),
      UnitWord('はは', 'ma mère'),
      UnitWord('おかあさん', 'mère (la tienne, ou « maman »)'),
      UnitWord('おにいさん', 'grand frère (le tien)'),
      UnitWord('おねえさん', 'grande sœur (la tienne)'),
    ],
    scene: [
      SceneLine('ユキ', 'レオは きょうだいが いる？', 'Léo, tu as des frères et sœurs ?'),
      SceneLine('レオ', 'うん、あにと いもうとが いる。ユキは？', 'Oui, un grand frère et une petite sœur. Et toi ?'),
      SceneLine('ユキ', 'いない。でも、いぬが いるよ！', 'Non. Mais j’ai un chien !'),
      SceneLine('レオ', 'ユキの おとうさんは なにを している？', 'Et ton père, il fait quoi ?'),
      SceneLine('ユキ', 'せんせいだよ。', 'Il est prof.'),
    ],
    note:
        'Pour parler de MA famille à quelqu’un : des mots modestes. ちち (mon père), はは, あに, あね, おとうと, いもうと.\n'
        'Pour la famille des AUTRES : des mots polis. おとうさん, おかあさん, おにいさん, おねえさん, おとうとさん, いもうとさん.\n'
        'きょうだい = frères et sœurs : きょうだいが いますか.',
    pitfall: 'À la maison, on appelle sa mère おかあさん (maman), jamais はは : はは sert seulement à parler d’elle à quelqu’un d’autre.',
    exercises: [
      ChoiceExercise(ChoiceMode.choose, prompt: 'Mon père (en parlant à un ami) :', choices: ['ちち', 'おとうさん', 'ちちさん'], explanation: 'Ma famille : mot modeste.'),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Ta mère (poli) :', choices: ['おかあさん', 'はは', 'ははさん'], explanation: 'La famille des autres : mot poli.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あねが ふたり います。',
        choices: ['J’ai deux grandes sœurs.', 'J’ai deux petites sœurs.', 'J’ai deux grands frères.'],
        explanation: 'あね = ma grande sœur ; ふたり = deux personnes.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'À la maison, Léo appelle sa mère :', choices: ['おかあさん！', 'はは！', 'あね！'], explanation: 'Pour appeler : おかあさん.'),
      OrderExercise(fr: 'Yuki, tu as des frères et sœurs ?', tiles: ['ユキさんは', 'きょうだいが', 'いますか'], extra: ['ありますか'], explanation: 'Des personnes : います.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'ユキさんの おにいさんは いしゃです。',
        choices: ['Le grand frère de Yuki est médecin.', 'Le petit frère de Yuki est médecin.', 'Mon grand frère est médecin.'],
        explanation: 'おにいさん = le grand frère (de quelqu’un d’autre).',
      ),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le petit frère de Yuki (poli) :',
        choices: ['おとうとさん', 'おとうと', 'おにいさん'],
        explanation: 'Petit frère des autres : おとうとさん.',
      ),
      WriteExercise(fr: 'Ma mère (en parlant à un ami).', answers: ['はは'], explanation: 'Ma famille : はは.'),
      WriteExercise(fr: 'Ton grand frère (poli).', answers: ['おにいさん'], explanation: 'La famille des autres : おにいさん.'),
    ],
  ),
  GrammarUnit(
    number: 104,
    title: 'ドキドキする',
    point: 'Les onomatopées des mangas',
    canDo: 'Je reconnais les onomatopées les plus courantes des mangas.',
    words: [
      UnitWord('ドキドキ', 'cœur qui bat (peur, amour, trac)'),
      UnitWord('ワクワク', 'avoir hâte, être tout excité'),
      UnitWord('ニコニコ', 'sourire, l’air content'),
      UnitWord('イライラ', 'énervé, agacé'),
      UnitWord('ペラペラ', 'parler couramment'),
      UnitWord('ゴロゴロ', 'traîner, paresser ; tonnerre'),
      UnitWord('ザーザー', 'pluie battante'),
      UnitWord('シーン', 'silence total'),
    ],
    scene: [
      SceneLine('レオ', 'あしたは しけんだ… ドキドキする。', 'Demain, c’est l’examen… J’ai le trac.'),
      SceneLine('ユキ', 'わたしは ワクワクする！', 'Moi, j’ai hâte !'),
      SceneLine('レオ', 'あめも ザーザー ふっている…', 'Et en plus, il pleut à verse…'),
      SceneLine('ユキ', 'ニコニコして！ だいじょうぶだよ。', 'Souris ! Ça va bien se passer.'),
    ],
    note:
        'Le japonais a des milliers d’onomatopées ; les mangas en dessinent partout, souvent en katakana.\n'
        'Beaucoup se répètent (ドキドキ) et s’emploient avec する : ドキドキする = avoir le cœur qui bat ; ゴロゴロする = traîner.\n'
        'Certaines imitent un bruit (ザーザー, la pluie), d’autres un état (イライラ, l’agacement). にほんごが ペラペラです = il parle japonais couramment.',
    pitfall: 'シーン n’est pas un bruit : c’est le « son » du silence, quand plus personne ne parle.',
    exercises: [
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'Le cœur qui bat (peur, amour) :',
        choices: ['ドキドキ', 'ザーザー', 'ゴロゴロ'],
        explanation: 'ドキドキ = battements du cœur.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'La pluie battante :', choices: ['ザーザー', 'ニコニコ', 'ペラペラ'], explanation: 'ザーザー = la pluie qui tombe fort.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'レオは にほんごが ペラペラです。',
        choices: ['Léo parle japonais couramment.', 'Léo ne parle pas japonais.', 'Léo parle trop.'],
        explanation: 'ペラペラ = couramment.',
      ),
      ChoiceExercise(ChoiceMode.choose, prompt: 'Le silence dans un manga :', choices: ['シーン', 'ドキドキ', 'ワクワク'], explanation: 'シーン = silence total.'),
      ChoiceExercise(
        ChoiceMode.listen,
        prompt: 'Écoute. Que veut dire cette phrase ?',
        jp: 'あしたは りょこうだ！ ワクワクする！',
        choices: ['Demain, c’est le voyage ! J’ai hâte !', 'Demain, c’est le voyage. J’ai peur.', 'Demain, pas de voyage.'],
        explanation: 'ワクワクする = avoir hâte.',
      ),
      OrderExercise(fr: 'Je suis un peu énervé.', tiles: ['ちょっと', 'イライラ', 'する'], extra: ['ニコニコ'], explanation: 'イライラ + する.'),
      ChoiceExercise(
        ChoiceMode.choose,
        prompt: 'ゴロゴロする veut dire :',
        choices: ['traîner, paresser', 'courir', 'sourire'],
        explanation: 'On se roule sur le canapé.',
      ),
      WriteExercise(fr: 'Avoir le cœur qui bat.', answers: ['ドキドキする'], explanation: 'ドキドキ + する.'),
      WriteExercise(fr: 'Sourire (ニコニコ + する).', answers: ['ニコニコする'], explanation: 'ニコニコ + する.'),
    ],
  ),
];

/// Toutes les unités écrites, dans l'ordre.
List<GrammarUnit> get allUnits => [for (final p in paliers) ...p.units];

/// L'unité de numéro [n] (null si elle n'est pas encore écrite).
GrammarUnit? unitByNumber(int n) {
  for (final u in [...allUnits, ...miniCourses]) {
    if (u.number == n) return u;
  }
  return null;
}
