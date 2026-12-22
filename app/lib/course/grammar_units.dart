// Contenu du cours de grammaire. Paliers 1 et 2 écrits (unités 1 à 16) ;
// les paliers 3 à 6 suivent, un par PR. Puis les mini-cours (hors parcours).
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
// Textes écrits pour Yomu (aucun texte copié d'un manuel).

import 'grammar.dart';

const paliers = <Palier>[
  Palier(1, 'Se présenter', 'A1', palier1, storyId: 'palier1'),
  Palier(2, 'La journée', 'A1', palier2, storyId: 'palier2'),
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
