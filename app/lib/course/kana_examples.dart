// Un mot d'exemple pour chaque kana, montré dans les leçons de l'onglet Cours.
//
// Hiragana : des mots japonais du quotidien. Katakana : des mots venus
// d'autres langues (c'est leur usage principal). Dart pur.

/// Le mot d'exemple d'un kana : (mot, sens en français).
typedef KanaExample = (String word, String meaning);

const Map<String, KanaExample> kanaExamples = {
  // Hiragana
  'あ': ('あめ', 'la pluie'), 'い': ('いぬ', 'le chien'), 'う': ('うみ', 'la mer'), 'え': ('えき', 'la gare'), 'お': ('おに', 'l’ogre'),
  'か': ('かさ', 'le parapluie'), 'き': ('きつね', 'le renard'), 'く': ('くも', 'le nuage'), 'け': ('けむり', 'la fumée'), 'こ': ('こども', 'l’enfant'),
  'さ': ('さかな', 'le poisson'), 'し': ('しお', 'le sel'), 'す': ('すし', 'les sushis'), 'せ': ('せなか', 'le dos'), 'そ': ('そら', 'le ciel'),
  'た': ('たまご', 'l’œuf'), 'ち': ('ちず', 'la carte (plan)'), 'つ': ('つき', 'la lune'), 'て': ('て', 'la main'), 'と': ('とり', 'l’oiseau'),
  'な': ('なつ', 'l’été'), 'に': ('にく', 'la viande'), 'ぬ': ('ぬの', 'le tissu'), 'ね': ('ねこ', 'le chat'), 'の': ('のり', 'l’algue nori'),
  'は': ('はな', 'la fleur'), 'ひ': ('ひと', 'la personne'), 'ふ': ('ふね', 'le bateau'), 'へ': ('へや', 'la chambre'), 'ほ': ('ほし', 'l’étoile'),
  'ま': ('まど', 'la fenêtre'), 'み': ('みみ', 'l’oreille'), 'む': ('むし', 'l’insecte'), 'め': ('め', 'l’œil'), 'も': ('もり', 'la forêt'),
  'や': ('やま', 'la montagne'), 'ゆ': ('ゆき', 'la neige'), 'よ': ('よる', 'la nuit'),
  'ら': ('らいねん', 'l’an prochain'), 'り': ('りんご', 'la pomme'), 'る': ('るす', 'absent (de chez soi)'), 'れ': ('れきし', 'l’histoire'), 'ろ': ('ろうか', 'le couloir'),
  'わ': ('わたし', 'moi, je'), 'を': ('ほんをよむ', 'lire un livre (を marque ce qu’on lit)'), 'ん': ('ほん', 'le livre'),
  'が': ('がっこう', 'l’école'), 'ぎ': ('ぎんこう', 'la banque'), 'ぐ': ('かぐ', 'le meuble'), 'げ': ('げんき', 'en forme'), 'ご': ('ごはん', 'le riz, le repas'),
  'ざ': ('ざっし', 'le magazine'), 'じ': ('じかん', 'le temps, l’heure'), 'ず': ('みず', 'l’eau'), 'ぜ': ('かぜ', 'le vent'), 'ぞ': ('ぞう', 'l’éléphant'),
  'だ': ('だれ', 'qui ?'), 'ぢ': ('はなぢ', 'le saignement de nez'), 'づ': ('つづく', 'continuer'), 'で': ('でんわ', 'le téléphone'), 'ど': ('どこ', 'où ?'),
  'ば': ('ばしょ', 'le lieu'), 'び': ('びょういん', 'l’hôpital'), 'ぶ': ('ぶた', 'le cochon'), 'べ': ('べんきょう', 'l’étude'), 'ぼ': ('ぼうし', 'le chapeau'),
  'ぱ': ('かんぱい', 'santé ! (en trinquant)'), 'ぴ': ('えんぴつ', 'le crayon'), 'ぷ': ('てんぷら', 'les tempuras'), 'ぺ': ('ぺらぺら', 'parler couramment'), 'ぽ': ('さんぽ', 'la promenade'),
  // Katakana
  'ア': ('アイス', 'la glace'), 'イ': ('イメージ', 'l’image'), 'ウ': ('ウール', 'la laine'), 'エ': ('エアコン', 'la climatisation'), 'オ': ('オレンジ', 'l’orange'),
  'カ': ('カメラ', 'l’appareil photo'), 'キ': ('キス', 'le bisou'), 'ク': ('クラス', 'la classe'), 'ケ': ('ケーキ', 'le gâteau'), 'コ': ('コーヒー', 'le café'),
  'サ': ('サッカー', 'le football'), 'シ': ('シャツ', 'la chemise'), 'ス': ('スープ', 'la soupe'), 'セ': ('セーター', 'le pull'), 'ソ': ('ソース', 'la sauce'),
  'タ': ('タクシー', 'le taxi'), 'チ': ('チーズ', 'le fromage'), 'ツ': ('ツアー', 'la visite guidée'), 'テ': ('テレビ', 'la télé'), 'ト': ('トイレ', 'les toilettes'),
  'ナ': ('ナイフ', 'le couteau'), 'ニ': ('ニュース', 'les informations'), 'ヌ': ('カヌー', 'le canoë'), 'ネ': ('ネクタイ', 'la cravate'), 'ノ': ('ノート', 'le cahier'),
  'ハ': ('ハンバーガー', 'le hamburger'), 'ヒ': ('ヒーロー', 'le héros'), 'フ': ('フランス', 'la France'), 'ヘ': ('ヘリコプター', 'l’hélicoptère'), 'ホ': ('ホテル', 'l’hôtel'),
  'マ': ('マンガ', 'le manga'), 'ミ': ('ミルク', 'le lait'), 'ム': ('ハム', 'le jambon'), 'メ': ('メール', 'l’e-mail'), 'モ': ('メモ', 'la note, le mémo'),
  'ヤ': ('タイヤ', 'le pneu'), 'ユ': ('ユーモア', 'l’humour'), 'ヨ': ('ヨーグルト', 'le yaourt'),
  'ラ': ('ラーメン', 'les ramen'), 'リ': ('リモコン', 'la télécommande'), 'ル': ('ルール', 'la règle'), 'レ': ('レストラン', 'le restaurant'), 'ロ': ('ロボット', 'le robot'),
  'ワ': ('ワイン', 'le vin'), 'ヲ': ('ヲ', 'presque jamais utilisé : on écrit を, en hiragana'), 'ン': ('レモン', 'le citron'),
  'ガ': ('ガム', 'le chewing-gum'), 'ギ': ('ギター', 'la guitare'), 'グ': ('グラス', 'le verre'), 'ゲ': ('ゲーム', 'le jeu vidéo'), 'ゴ': ('ゴール', 'le but'),
  'ザ': ('ピザ', 'la pizza'), 'ジ': ('ジュース', 'le jus'), 'ズ': ('ズボン', 'le pantalon'), 'ゼ': ('ゼロ', 'zéro'), 'ゾ': ('ゾンビ', 'le zombie'),
  'ダ': ('ダンス', 'la danse'), 'ヂ': ('ヂ', 'très rare : on écrit presque toujours ジ'), 'ヅ': ('ヅ', 'très rare : on écrit presque toujours ズ'), 'デ': ('デザート', 'le dessert'), 'ド': ('ドア', 'la porte'),
  'バ': ('バス', 'le bus'), 'ビ': ('ビール', 'la bière'), 'ブ': ('ブログ', 'le blog'), 'ベ': ('ベッド', 'le lit'), 'ボ': ('ボール', 'la balle'),
  'パ': ('パン', 'le pain'), 'ピ': ('ピアノ', 'le piano'), 'プ': ('プール', 'la piscine'), 'ペ': ('ペン', 'le stylo'), 'ポ': ('ポスト', 'la boîte aux lettres'),
};
