// Contenu du cours de grammaire. Palier 1 écrit (unités 1 à 8) ; les paliers
// 2 à 6 viendront dans les lots suivants.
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
  Palier(2, 'La journée', 'A1', []),
  Palier(3, 'Décrire et comparer', 'A1', []),
  Palier(4, 'Forme neutre et forme en て', 'A2', []),
  Palier(5, 'Raconter et donner son avis', 'A2', []),
  Palier(6, 'Échanger, et la langue des mangas', 'A2', []),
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
    note: 'は (qui se lit « wa ») annonce le thème : ce dont on parle.\n'
        'です termine la phrase poliment, comme « est » ou « suis ».\n'
        'A は B です veut dire « A, c’est B » : わたしは がくせいです = Je suis élève.',
    pitfall: 'Quand le thème est clair, on l’enlève : ユキです suffit. Répéter わたしは à chaque phrase sonne bizarre.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'わたしは がくせいです。',
          choices: ['Je suis élève.', 'Je suis professeur.', 'Je suis japonais.'],
          explanation: 'がくせい = élève. わたしは … です = je suis …'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Quelle particule annonce le thème ?',
          jp: 'レオ＿ フランスじんです。',
          choices: ['は', 'を', 'で'],
          explanation: 'は marque le thème : on parle de Léo.'),
      OrderExercise(
          fr: 'Je suis japonaise.',
          tiles: ['わたし', 'は', 'にほんじん', 'です'],
          extra: ['せんせい'],
          explanation: 'Thème + は, puis ce qu’on en dit + です.'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'たなかさんは せんせいです。',
          choices: ['M. Tanaka est professeur.', 'M. Tanaka est élève.', 'Je suis M. Tanaka.'],
          explanation: 'たなかさんは = quant à M. Tanaka ; せんせいです = (il) est professeur.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Que dit-on en rencontrant quelqu’un pour la première fois ?',
          choices: ['はじめまして', 'せんせいです', 'わたしは'],
          explanation: 'はじめまして = enchanté, seulement à la première rencontre.'),
      OrderExercise(
          fr: 'Yuki est élève.',
          tiles: ['ユキさん', 'は', 'がくせい', 'です'],
          extra: ['わたし'],
          explanation: 'On parle de Yuki : ユキさんは, puis がくせいです.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Comment Yuki dit-elle son nom ?',
          choices: ['わたしは ユキです。', 'わたしは ユキさんです。', 'ユキさんは わたしです。'],
          explanation: 'On ne met jamais さん après son propre nom : c’est une marque de respect pour les autres.'),
      WriteExercise(
          fr: 'Je suis français.',
          answers: ['わたしは フランスじんです', 'フランスじんです'],
          explanation: 'わたしは (thème) + フランスじん + です.'),
      WriteExercise(
          fr: 'Enchanté. Je suis Léo.',
          answers: ['はじめまして わたしは レオです', 'はじめまして レオです'],
          explanation: 'はじめまして, puis わたしは レオです (ou juste レオです).'),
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
    note: 'Pour poser une question, on ajoute か à la fin. L’ordre des mots ne change pas : '
        'がくせいです → がくせいですか.\n'
        'Pour dire « ne pas être », on remplace です par じゃないです : いしゃじゃないです = je ne suis pas médecin.',
    pitfall: 'En japonais, la question finit souvent par 。 et non par ? : le か suffit.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'レオさんは いしゃですか。',
          choices: ['Léo est-il médecin ?', 'Léo est médecin.', 'Léo n’est pas médecin.'],
          explanation: 'か à la fin = question.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Réponds « non » à : せんせいですか。',
          choices: ['いいえ、せんせいじゃないです。', 'はい、せんせいです。', 'いいえ、せんせいです。'],
          explanation: 'いいえ (non) + せんせいじゃないです (je ne suis pas professeur).'),
      OrderExercise(
          fr: 'Yuki, tu es japonaise ?',
          tiles: ['ユキさん', 'は', 'にほんじん', 'です', 'か'],
          extra: ['じゃない'],
          explanation: 'Même ordre qu’une affirmation, avec か à la fin.'),
      OrderExercise(
          fr: 'Je ne suis pas employé de bureau.',
          tiles: ['わたし', 'は', 'かいしゃいん', 'じゃないです'],
          extra: ['か'],
          explanation: 'じゃないです remplace です pour dire « ne pas être ».'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'ともだちじゃないです。',
          choices: ['Ce n’est pas un ami.', 'C’est un ami.', 'C’est un ami ?'],
          explanation: 'じゃないです = ne… pas.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Que mettre à la fin pour poser la question ?',
          jp: 'がくせいです＿。',
          choices: ['か', 'は', 'じゃない'],
          explanation: 'か transforme la phrase en question.'),
      WriteExercise(
          fr: 'Oui, c’est ça.',
          answers: ['はい そうです'],
          explanation: 'はい (oui) + そうです (c’est ça).'),
      WriteExercise(
          fr: 'Je ne suis pas américain.',
          answers: ['アメリカじんじゃないです', 'わたしは アメリカじんじゃないです'],
          explanation: 'アメリカじん + じゃないです.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : que fait Yuki ?',
          jp: 'ユキさんは にほんじんです。いしゃじゃないです。がくせいです。',
          choices: ['Elle est élève.', 'Elle est médecin.', 'Elle est employée de bureau.'],
          explanation: 'いしゃじゃないです = elle n’est pas médecin ; がくせいです = elle est élève.'),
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
    note: 'A の B = « le B de A ». L’ordre est l’inverse du français : わたしの ほん = mon livre (mot à mot « de moi, livre »).\n'
        'これ = près de moi, それ = près de toi, あれ = loin de nous deux.\n'
        'Devant un nom, on dit この, その, あの : この ほん = ce livre-ci.',
    pitfall: 'なに (quoi) devient なん devant です : なんですか.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'これは ほんです。',
          choices: ['Ceci est un livre.', 'Cela est un sac.', 'C’est mon livre.'],
          explanation: 'これ = ceci ; ほん = livre.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Le sac du professeur :',
          jp: 'せんせい＿ かばん',
          choices: ['の', 'は', 'か'],
          explanation: 'A の B = le B de A.'),
      OrderExercise(
          fr: 'C’est mon manga.',
          tiles: ['わたし', 'の', 'まんが', 'です'],
          extra: ['は'],
          explanation: 'わたしの まんが = mon manga (« de moi, manga »).'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Léo tient un objet dans sa main. Il demande :',
          choices: ['これは なんですか。', 'あれは なんですか。', 'それは なんですか。'],
          explanation: 'Près de soi : これ.'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'だれの かばんですか。',
          choices: ['À qui est ce sac ?', 'Qu’est-ce que c’est ?', 'C’est mon sac.'],
          explanation: 'だれの = de qui.'),
      OrderExercise(
          fr: 'Qu’est-ce que c’est, là-bas ?',
          tiles: ['あれ', 'は', 'なん', 'です', 'か'],
          extra: ['これ'],
          explanation: 'Loin de nous deux : あれ.'),
      WriteExercise(
          fr: 'C’est le livre de Yuki.',
          answers: ['ユキさんの ほんです', 'それは ユキさんの ほんです', 'これは ユキさんの ほんです', 'あれは ユキさんの ほんです'],
          explanation: 'ユキさんの ほん = le livre de Yuki.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : à qui est le sac là-bas ?',
          jp: 'これは レオさんの かばんです。あれは せんせいの かばんです。',
          choices: ['Au professeur.', 'À Léo.', 'À Yuki.'],
          explanation: 'あれ = là-bas ; せんせいの かばん = le sac du professeur.'),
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
    note: 'も = « aussi ». Il prend la place de は : わたしも がくせいです = moi aussi, je suis élève.\n'
        'Les nombres s’assemblent comme un calcul : じゅうろく = 10 + 6 = 16 ; にじゅう = 2 × 10 = 20 ; にじゅうご = 25.',
    pitfall: 'On ne dit jamais わたしはも : も remplace は.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Quel âge ?',
          jp: 'にじゅうごさいです。',
          choices: ['25 ans', '52 ans', '15 ans'],
          explanation: 'に × じゅう + ご = 2 × 10 + 5 = 25.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Comment dit-on 16 ?',
          choices: ['じゅうろく', 'ろくじゅう', 'じゅうご'],
          explanation: 'じゅう (10) + ろく (6). ろくじゅう = 6 × 10 = 60.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Moi aussi, je suis français :',
          jp: 'わたし＿ フランスじんです。',
          choices: ['も', 'は', 'の'],
          explanation: 'も = aussi, à la place de は.'),
      OrderExercise(
          fr: 'Moi aussi, j’ai 15 ans.',
          tiles: ['わたし', 'も', 'じゅうご', 'さい', 'です'],
          extra: ['は'],
          explanation: 'わたしも remplace わたしは.'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Quel âge a le professeur ?',
          jp: 'せんせいは さんじゅうよんさいです。',
          choices: ['34 ans', '43 ans', '14 ans'],
          explanation: 'さん × じゅう + よん = 3 × 10 + 4 = 34.'),
      WriteExercise(
          fr: 'Yuki, tu as quel âge ?',
          answers: ['ユキさんは なんさいですか', 'なんさいですか'],
          explanation: 'ユキさんは + なんさい + ですか.'),
      WriteExercise(
          fr: 'J’ai 22 ans.',
          answers: ['にじゅうにさいです', 'わたしは にじゅうにさいです'],
          explanation: 'にじゅうに (2 × 10 + 2) + さい + です.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : qui a 16 ans ?',
          jp: 'レオさんは じゅうろくさいです。ユキさんも じゅうろくさいです。',
          choices: ['Léo et Yuki.', 'Seulement Léo.', 'Seulement Yuki.'],
          explanation: 'ユキさんも = Yuki aussi.'),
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
    note: 'X は どこですか = « Où est X ? ». On répond : X は ここ / そこ / あそこ です.\n'
        'C’est la même famille que これ / それ / あれ : こ = près de moi, そ = près de toi, あ = loin des deux, ど = la question.',
    pitfall: '« X は？ » tout seul veut dire « Et X ? », comme dans la scène.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'きょうしつは どこですか。',
          choices: ['Où est la salle de classe ?', 'C’est la salle de classe ?', 'La salle de classe est ici.'],
          explanation: 'どこですか = où est-ce ?'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'La bibliothèque est loin de vous deux. Yuki dit :',
          jp: 'としょかんは ＿です。',
          choices: ['あそこ', 'ここ', 'そこ'],
          explanation: 'Loin des deux : あそこ.'),
      OrderExercise(
          fr: 'Excuse-moi, où sont les toilettes ?',
          tiles: ['すみません', 'トイレ', 'は', 'どこ', 'です', 'か'],
          extra: ['なん'],
          explanation: 'Le lieu + は + どこですか.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Lequel de ces mots pose une question ?',
          choices: ['どこ', 'ここ', 'あそこ'],
          explanation: 'Les mots en ど posent la question : どこ (où), どれ (lequel).'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'わたしの かばんは そこです。',
          choices: ['Mon sac est là, près de toi.', 'Mon sac est ici.', 'Où est mon sac ?'],
          explanation: 'そこ = là, près de la personne à qui on parle.'),
      WriteExercise(
          fr: 'La salle de classe, c’est ici.',
          answers: ['きょうしつは ここです'],
          explanation: 'きょうしつは + ここです.'),
      WriteExercise(
          fr: 'Où est la bibliothèque ?',
          answers: ['としょかんは どこですか'],
          explanation: 'としょかんは + どこですか.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : où est la bibliothèque ?',
          jp: 'トイレは あそこです。としょかんは ここです。',
          choices: ['Ici.', 'Là-bas.', 'Près de toi.'],
          explanation: 'としょかんは ここです = la bibliothèque est ici.'),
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
    note: 'あります = il y a, pour les objets et les plantes. います = il y a, pour les personnes et les animaux.\n'
        'Lieu + に, puis la chose + が + あります : へやに つくえが あります = dans la chambre, il y a un bureau.\n'
        'Négation : ありません, いません.',
    pitfall: 'Ce qui existe prend が, pas は. On verra が en détail au palier 3.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'へやに いぬが います。',
          choices: ['Il y a un chien dans la chambre.', 'Il y a un chat dans la chambre.', 'Le chien est en classe.'],
          explanation: 'へやに = dans la chambre ; いぬが います = il y a un chien.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Il y a un chat :',
          jp: 'ねこが ＿。',
          choices: ['います', 'あります', 'です'],
          explanation: 'Un chat est vivant : います.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Il y a un bureau :',
          jp: 'つくえが ＿。',
          choices: ['あります', 'います', 'です'],
          explanation: 'Un bureau est un objet : あります.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Dans la classe, il y a le professeur :',
          jp: 'きょうしつ＿ せんせいが います。',
          choices: ['に', 'の', 'も'],
          explanation: 'Le lieu où l’on se trouve prend に.'),
      OrderExercise(
          fr: 'Il y a une chaise dans la chambre.',
          tiles: ['へや', 'に', 'いす', 'が', 'あります'],
          extra: ['います'],
          explanation: 'Lieu + に, chose + が + あります (une chaise est un objet).'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'ねこは いません。',
          choices: ['Il n’y a pas de chat.', 'Il y a un chat.', 'Ce n’est pas un chat.'],
          explanation: 'いません = il n’y a pas (être vivant).'),
      WriteExercise(
          fr: 'Il y a un chien.',
          answers: ['いぬが います'],
          explanation: 'いぬ + が + います (un chien est vivant).'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : qu’est-ce qu’il n’y a pas ?',
          jp: 'へやに つくえが あります。ねこも います。いぬは いません。',
          choices: ['Un chien.', 'Un chat.', 'Un bureau.'],
          explanation: 'いぬは いません = il n’y a pas de chien.'),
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
    note: 'Les adjectifs en い finissent par い : おおきい, たかい. On ajoute です : たかいです = c’est cher.\n'
        'Négation : le い final devient くないです : たかい → たかくないです.\n'
        'Devant un nom, rien ne change : あたらしい ほん = un livre neuf.',
    pitfall: 'いい (bien, bon) est irrégulier : よくないです = ce n’est pas bien.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'この ほんは おもしろいです。',
          choices: ['Ce livre est intéressant.', 'Ce livre est neuf.', 'Ce livre n’est pas intéressant.'],
          explanation: 'おもしろい = intéressant.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Négation de ちいさいです :',
          choices: ['ちいさくないです', 'ちいさいじゃないです', 'ちいさくです'],
          explanation: 'い → くないです.'),
      OrderExercise(
          fr: 'Ce sac est très grand.',
          tiles: ['この', 'かばん', 'は', 'とても', 'おおきい', 'です'],
          extra: ['ちいさい'],
          explanation: 'とても se place juste avant l’adjectif.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Le contraire de たかい (cher) :',
          choices: ['やすい', 'おおきい', 'あたらしい'],
          explanation: 'やすい = bon marché.'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'あたらしくないです。',
          choices: ['Ce n’est pas neuf.', 'C’est neuf.', 'C’est très neuf.'],
          explanation: 'あたらしい → あたらしくない : pas neuf.'),
      WriteExercise(
          fr: 'C’est bon marché.',
          answers: ['やすいです'],
          explanation: 'やすい + です.'),
      WriteExercise(
          fr: 'Ce n’est pas bon (à manger).',
          answers: ['おいしくないです'],
          explanation: 'おいしい → おいしくないです.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : comment est la chambre de Léo ?',
          jp: 'レオさんの へやは ちいさいです。つくえは あたらしいです。',
          choices: ['Petite.', 'Grande.', 'Neuve.'],
          explanation: 'へやは ちいさいです = la chambre est petite (c’est le bureau qui est neuf).'),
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
    note: 'Certains adjectifs se comportent comme des noms : les adjectifs en な. しずかです = c’est calme ; '
        'négation : しずかじゃないです, comme pour un nom.\n'
        'Devant un nom, ils prennent な : しずかな へや = une pièce calme.\n'
        'すき et きらい sont des adjectifs en な. Ce qu’on aime prend が : まんがが すきです = j’aime les mangas.',
    pitfall: 'きれい finit par い, mais c’est un adjectif en な : きれいじゃないです, jamais きれくないです.',
    exercises: [
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'すしが すきです。',
          choices: ['J’aime les sushis.', 'Je n’aime pas les sushis.', 'Les sushis sont jolis.'],
          explanation: 'すき = aimé : j’aime.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'J’adore les mangas :',
          jp: 'まんが＿ だいすきです。',
          choices: ['が', 'を', 'の'],
          explanation: 'Avec すき / きらい / だいすき, ce qu’on aime prend が.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Négation de しずかです :',
          choices: ['しずかじゃないです', 'しずかくないです', 'しずくないです'],
          explanation: 'Adjectif en な : じゃないです, comme un nom.'),
      OrderExercise(
          fr: 'Yuki n’aime pas les chiens.',
          tiles: ['ユキさん', 'は', 'いぬ', 'が', 'きらい', 'です'],
          extra: ['を'],
          explanation: 'Personne + は, chose + が + きらいです.'),
      ChoiceExercise(ChoiceMode.choose,
          prompt: 'Une salle de classe calme :',
          choices: ['しずかな きょうしつ', 'しずか きょうしつ', 'しずかの きょうしつ'],
          explanation: 'Devant un nom, un adjectif en な prend な.'),
      ChoiceExercise(ChoiceMode.listen,
          prompt: 'Écoute. Que veut dire cette phrase ?',
          jp: 'せんせいは げんきです。',
          choices: ['Le professeur est en forme.', 'Le professeur est calme.', 'Le professeur n’est pas là.'],
          explanation: 'げんき = en forme.'),
      WriteExercise(
          fr: 'J’adore les mangas.',
          answers: ['まんがが だいすきです', 'わたしは まんがが だいすきです'],
          explanation: 'まんが + が + だいすきです.'),
      WriteExercise(
          fr: 'Ce n’est pas propre.',
          answers: ['きれいじゃないです'],
          explanation: 'きれい est un adjectif en な : きれいじゃないです.'),
      ChoiceExercise(ChoiceMode.read,
          prompt: 'Lis, puis réponds : qu’est-ce que Léo n’aime pas ?',
          jp: 'レオさんは まんがが すきです。すしは きらいです。',
          choices: ['Les sushis.', 'Les mangas.', 'Les chiens.'],
          explanation: 'すしは きらいです = il n’aime pas les sushis.'),
    ],
  ),
];

/// Toutes les unités écrites, dans l'ordre.
List<GrammarUnit> get allUnits => [for (final p in paliers) ...p.units];

/// L'unité de numéro [n] (null si elle n'est pas encore écrite).
GrammarUnit? unitByNumber(int n) {
  for (final u in allUnits) {
    if (u.number == n) return u;
  }
  return null;
}
