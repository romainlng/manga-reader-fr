import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/segmenter.dart';
import 'package:kana_app/reading.dart';

StoredEntry e(
  int id,
  List<String> kanji,
  List<String> kana,
  List<String> pos,
  String gloss, {
  bool common = true,
  String lang = 'fre',
}) => StoredEntry(
  id: id,
  kanji: kanji,
  kana: kana,
  common: common,
  senses: [
    StoredSense(lang: lang, pos: pos, glosses: [gloss], source: 'jmdict'),
  ],
);

/// Un tout petit dictionnaire en mémoire, à la place de dict.sqlite.
class FakeDict implements DictStore {
  FakeDict(List<StoredEntry> entries) {
    for (final x in entries) {
      for (final f in [...x.kanji, ...x.kana]) {
        forms.putIfAbsent(f, () => []).add(x);
      }
    }
  }

  final Map<String, List<StoredEntry>> forms = {};

  @override
  Future<Map<String, List<StoredEntry>>> lookupForms(Set<String> wanted) async => {
    for (final f in wanted)
      if (forms.containsKey(f)) f: forms[f]!,
  };
}

final dict = FakeDict([
  e(1, ['お前'], ['おまえ'], ['pronoun'], 'toi'),
  e(2, ['何'], ['なに', 'なん'], ['pronoun'], 'quoi'),
  e(3, [], ['する'], ['suru verb - included'], 'faire'),
  e(4, [], ['の'], ['particle'], 'particule'),
  e(5, ['食べる'], ['たべる'], ['Ichidan verb'], 'manger'),
  e(6, ['歯'], ['は'], ['noun (common) (futsuumeishi)'], 'dent'),
  e(7, [], ['は'], ['particle'], 'thème', common: false),
  e(8, ['猫'], ['ねこ'], ['noun (common) (futsuumeishi)'], 'chat'),
  e(9, [], ['だ'], ['copula'], 'c\'est'),
  e(10, ['高い'], ['たかい'], ['adjective (keiyoushi)'], 'haut'),
  e(11, ['高'], ['たか'], ['noun (common) (futsuumeishi)'], 'quantité', common: false),
]);

void main() {
  final seg = Segmenter(dict);

  Future<List<String>> cut(String text) async => [for (final w in (await seg.analyze(text)).words) w.surface];

  test('découpe une phrase et saute la ponctuation', () async {
    expect(await cut('お前何してるの？'), ['お前', '何', 'してる', 'の']);
  });

  test('verbe conjugué : forme du dico, lecture, grammaire', () async {
    final w = (await seg.analyze('猫を食べられなかった')).words.last;
    expect(w.surface, '食べられなかった');
    expect(w.base, '食べる');
    expect(w.reading, 'たべられなかった');
    expect(w.pos, 'verbe');
    expect([for (final a in w.aux) a.base], ['られる', 'ない', 'た']);
    expect(w.entries.first.senses.first.glosses, ['manger']);
  });

  test('は seul = particule, pas « dent »', () async {
    final w = (await seg.analyze('猫は')).words.last;
    expect(w.pos, 'particule');
    expect(w.isGrammar, isTrue);
    expect(w.entries.first.senses.first.glosses, ['thème']);
  });

  test('adjectif conjugué : le bon type l\'emporte', () async {
    final w = (await seg.analyze('高かった')).words.single;
    expect(w.base, '高い');
    expect(w.reading, 'たかかった');
  });

  test('auxiliaire seul : son rôle', () async {
    final w = (await seg.analyze('猫だ')).words.last;
    expect(w.pos, 'auxiliaire');
    expect(w.grammar, contains('c\'est'));
  });

  test('inconnu : suite de katakana gardée en un mot', () async {
    final words = (await seg.analyze('ドカーン猫')).words;
    expect(words.first.surface, 'ドカーン');
    expect(words.first.found, isFalse);
    expect(words.first.reading, 'どかーん');
  });

  test('lecture de la forme écrite', () {
    expect(surfaceReading('食べられなかった', '食べる', 'たべる'), 'たべられなかった');
    expect(surfaceReading('した', 'する', 'する'), 'した');
    expect(surfaceReading('猫', '猫', 'ねこ'), 'ねこ');
  });

  group('pièges du « plus long mot » (vus sur le vrai dictionnaire)', () {
    // Faux dictionnaire qui reproduit les entrées de JMdict en cause.
    final tricky = Segmenter(
      FakeDict([
        e(1, ['食'], ['しょく'], ['noun (common) (futsuumeishi)'], 'nourriture'),
        e(2, ['紅'], ['べに'], ['noun (common) (futsuumeishi)'], 'rouge'),
        e(3, ['食べる'], ['たべる'], ['Ichidan verb'], 'manger'),
        e(4, [], ['に'], ['particle'], 'à'),
        e(5, ['行く'], ['いく'], ['Godan verb - Iku/Yuku special class'], 'aller'),
        e(6, [], ['が'], ['particle'], 'sujet'),
        e(7, [], ['があ'], ['interjection (kandoushi)'], 'onomatopée', common: false),
        e(8, ['有る'], ['ある'], ['Godan verb with \'ru\' ending'], 'il y a'),
        e(9, ['時間'], ['じかん'], ['noun (common) (futsuumeishi)'], 'heure'),
        e(10, ['３時'], ['さんじ'], ['noun (common) (futsuumeishi)'], 'trois heures'),
        e(11, ['時'], ['とき'], ['noun (common) (futsuumeishi)'], 'moment'),
        e(12, ['間'], ['あいだ'], ['noun (common) (futsuumeishi)'], 'intervalle'),
        e(13, ['今日'], ['きょう'], ['noun (common) (futsuumeishi)'], 'aujourd\'hui'),
        e(14, ['今日は'], ['こんにちは'], ['interjection (kandoushi)'], 'bonjour'),
        e(15, [], ['は'], ['particle'], 'thème'),
        e(16, [], ['から'], ['particle'], 'depuis'),
        e(17, [], ['もう'], ['adverb (fukushi)'], 'déjà'),
        e(18, [], ['からもう'], ['expressions (phrases, clauses, etc.)'], '?', common: false),
        e(19, ['準備'], ['じゅんび'], ['noun (common) (futsuumeishi)'], 'préparation'),
        e(20, ['良い'], ['いい', 'よい'], ['adjective (keiyoushi)'], 'bien'),
        e(21, [], ['はいい'], ['interjection (kandoushi)'], 'oui oui', common: false),
        e(22, [], ['この'], ['pre-noun adjectival (rentaishi)'], 'ce'),
        e(23, ['子'], ['こ'], ['noun (common) (futsuumeishi)'], 'enfant'),
        e(24, ['絡む'], ['からむ'], ['Godan verb with \'mu\' ending'], 'se mêler'),
        e(25, [], ['しか'], ['particle'], 'seulement'),
        e(26, [], ['か'], ['particle'], 'question'),
        e(27, ['為る'], ['する'], ['suru verb - included'], 'faire'),
        e(28, ['事'], ['こと'], ['noun (common) (futsuumeishi)'], 'chose'),
        e(29, [], ['と'], ['particle'], 'et'),
        e(30, ['千円'], ['せんえん'], ['noun (common) (futsuumeishi)'], 'mille yens'),
        e(31, ['円'], ['えん'], ['noun (common) (futsuumeishi)'], 'yen'),
        e(32, [], ['の'], ['particle'], 'de'),
        e(33, ['日本'], ['にほん'], ['noun (common) (futsuumeishi)'], 'Japon'),
        e(34, ['日'], ['ひ'], ['noun (common) (futsuumeishi)'], 'jour'),
        e(42, ['本'], ['ほん'], ['noun (common) (futsuumeishi)'], 'livre'),
        e(43, ['胃'], ['い'], ['noun (common) (futsuumeishi)'], 'estomac'),
        e(35, ['本の'], ['ほんの'], ['pre-noun adjectival (rentaishi)'], 'simple'),
        e(36, [], ['はい'], ['interjection (kandoushi)'], 'oui'),
        e(37, ['烏賊'], ['いか'], ['noun (common) (futsuumeishi)'], 'calmar'),
        e(38, ['物'], ['もの'], ['noun (common) (futsuumeishi)'], 'chose'),
        e(39, [], ['も'], ['particle'], 'aussi'),
        e(40, [], ['ので'], ['conjunction'], 'parce que'),
        e(41, [], ['で'], ['particle'], 'à'),
      ]),
    );
    Future<List<String>> cut2(String t) async => [for (final w in (await tricky.analyze(t)).words) w.surface];

    test('食べに行こう : radical du verbe, pas 食 + べに', () async {
      expect(await cut2('食べに行こう'), ['食べ', 'に', '行こう']);
      final w = (await tricky.analyze('食べに')).words.first;
      expect(w.base, '食べる');
      expect(w.aux, isEmpty); // le radical n'ajoute pas d'étape affichée
    });

    test('がある : particule + verbe, pas があ + る', () async {
      expect(await cut2('があある'), ['があ', 'ある']); // ici があ est bien seul
      expect(await cut2('がある'), ['が', 'ある']);
    });

    test('nombres : ３ / 時間, pas ３時 / 間', () async {
      expect(await cut2('３時間'), ['３', '時間']);
      expect(await cut2('２４時間'), ['２４', '時間']);
    });

    test('particule avalée : 今日 / は, から / もう, は / いい', () async {
      expect(await cut2('今日は'), ['今日', 'は']);
      expect(await cut2('からもう'), ['から', 'もう']);
      expect(await cut2('準備はいい'), ['準備', 'は', 'いい']);
    });

    test('mots-outils en kana gardés entiers : この, しか, こと', () async {
      expect(await cut2('この'), ['この']);
      expect(await cut2('しか'), ['しか']);
      expect(await cut2('こと'), ['こと']);
    });

    test('から / もう, pas 絡もう en kana', () async {
      expect(await cut2('からもう'), ['から', 'もう']);
    });

    test('nombre avec ses unités : ３万８千 / 円', () async {
      expect(await cut2('３万８千円'), ['３万８千', '円']);
    });

    test('日本 / の, は / いい / か, もの / で', () async {
      expect(await cut2('日本の'), ['日本', 'の']);
      expect(await cut2('はいいか'), ['は', 'いい', 'か']);
      expect(await cut2('もので'), ['もの', 'で']);
    });
  });

  group('répliques de manga', () {
    const noun = 'noun (common) (futsuumeishi)';
    final manga = Segmenter(
      FakeDict([
        e(1, [], ['です'], ['copula'], 'c\'est'),
        e(2, [], ['で'], ['particle'], 'à'),
        e(3, ['下'], ['した'], [noun], 'dessous'),
        e(4, ['為る'], ['する'], ['suru verb - included'], 'faire'),
        e(5, ['本'], ['ほん'], [noun], 'livre'),
        e(6, [], ['は'], ['particle'], 'thème'),
        e(7, ['言う'], ['ゆう'], ['Godan verb with \'u\' ending'], 'dire'),
        e(8, [], ['くん'], ['suffix'], 'suffixe'),
        e(9, [], ['た'], ['auxiliary verb'], 'passé', common: false),
        e(10, ['綺麗'], ['きれい'], ['adjectival nouns or quasi-adjectives (keiyodoshi)'], 'joli'),
        e(11, ['切れ'], ['きれ'], [noun], 'morceau'),
        e(12, ['否'], ['いな'], ['interjection (kandoushi)', noun], 'non'),
        e(13, [], ['な'], ['particle'], 'particule'),
        e(14, ['人'], ['ひと'], [noun], 'personne'),
        e(15, ['別に'], ['べつに'], ['adverb (fukushi)'], 'pas spécialement'),
        e(16, [], ['すまん'], ['expressions (phrases, clauses, etc.)'], 'désolé', common: false),
        e(17, ['済む'], ['すむ'], ['Godan verb with \'mu\' ending'], 'finir'),
        e(18, [], ['よ'], ['particle'], 'emphase'),
        StoredEntry(id: 19, kanji: ['教える'], kana: ['おしえる'], common: true, senses: const [
          StoredSense(lang: 'fre', pos: ['verbe transitif'], glosses: ['enseigner'], source: 'jibiki'),
          StoredSense(lang: 'eng', pos: ['Ichidan verb'], glosses: ['to teach'], source: 'jmdict'),
        ]),
        e(20, [], ['カレー'], [noun], 'curry', common: false),
        e(21, [], ['さん'], ['suffix'], 'suffixe'),
        e(22, [], ['レオ'], [noun], 'constellation du Lion', common: false),
      ]),
    );
    Future<List<Word>> read(String t) async => (await manga.analyze(t)).words;
    Future<List<String>> cut3(String t) async => [for (final w in await read(t)) w.surface];

    test('でした : un seul mot, le passé de です, pas で + した', () async {
      final w = (await read('本でした')).last;
      expect(w.surface, 'でした');
      expect(w.base, 'です');
      expect(w.isGrammar, isTrue);
    });

    test('prénom devant くん ou さん : gardé entier et signalé comme un nom', () async {
      expect(await cut3('ゆうたくんは'), ['ゆうた', 'くん', 'は']);
      final leo = (await read('レオさんは')).first;
      expect(leo.pos, 'nom propre');
      expect(leo.found, isFalse); // pas « constellation du Lion »
    });

    test('きれい / な, pas きれ / いな', () async {
      expect(await cut3('きれいな人'), ['きれい', 'な', '人']);
    });

    test('« べ、別に » : bégaiement', () async {
      final words = await read('べ、別に');
      expect(words.first.pos, 'bégaiement');
      expect(words.last.surface, '別に');
    });

    test('mot rare qui remplit la bulle, et っ final sauté', () async {
      expect(await cut3('すまん！'), ['すまん']);
      expect(await cut3('人よっ！'), ['人', 'よ']);
    });

    test('mot rare en katakana trouvé dans le dictionnaire', () async {
      expect((await read('カレー')).single.found, isTrue);
    });

    test('catégorie : un verbe étiqueté en français reste un verbe', () async {
      expect((await read('教える')).single.pos, 'verbe');
      expect((await read('教えて')).single.pos, 'verbe');
    });
  });
}
