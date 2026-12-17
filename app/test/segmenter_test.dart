import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/segmenter.dart';

StoredEntry e(int id, List<String> kanji, List<String> kana, List<String> pos, String gloss,
        {bool common = true, String lang = 'fre'}) =>
    StoredEntry(id: id, kanji: kanji, kana: kana, common: common, senses: [
      StoredSense(lang: lang, pos: pos, glosses: [gloss], source: 'jmdict'),
    ]);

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
  Future<Map<String, List<StoredEntry>>> lookupForms(Set<String> wanted) async =>
      {for (final f in wanted) if (forms.containsKey(f)) f: forms[f]!};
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
}
