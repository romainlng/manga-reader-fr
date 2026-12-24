import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/deinflect.dart';

/// Le candidat [term] avec ce type, ou null.
Candidate? find(String text, String term, WordType type) {
  for (final c in deinflect(text)) {
    if (c.term == term && c.types.contains(type)) return c;
  }
  return null;
}

List<String> steps(Candidate? c) => [for (final s in c!.steps) s.form];

void main() {
  test('la forme telle quelle est toujours proposée', () {
    final c = deinflect('猫').first;
    expect(c.term, '猫');
    expect(c.isRaw, isTrue);
  });

  test('食べられなかった -> 食べる : passif, négation, passé', () {
    final c = find('食べられなかった', '食べる', WordType.v1);
    expect(steps(c), ['られる', 'ない', 'た']);
  });

  test('verbes v5 : 読んだ, 書いて, 行った, 話します', () {
    expect(find('読んだ', '読む', WordType.v5), isNotNull);
    expect(find('書いて', '書く', WordType.v5), isNotNull);
    expect(find('行った', '行く', WordType.v5), isNotNull);
    expect(find('話します', '話す', WordType.v5), isNotNull);
    expect(find('読める', '読む', WordType.v5), isNotNull);
  });

  test('する et 来る', () {
    expect(steps(find('しなかった', 'する', WordType.vs)), ['ない', 'た']);
    expect(find('来なかった', '来る', WordType.vk), isNotNull);
    expect(find('こない', 'くる', WordType.vk), isNotNull);
  });

  test('forme en -te + auxiliaire : してる, 食べちゃった, 見てください', () {
    expect(steps(find('してる', 'する', WordType.vs)), ['て', 'ている']);
    expect(steps(find('食べちゃった', '食べる', WordType.v1)), ['て', 'てしまう', 'た']);
    expect(find('見てください', '見る', WordType.v1), isNotNull);
    expect(find('読んでいる', '読む', WordType.v5), isNotNull);
  });

  test('adjectifs en -i', () {
    expect(steps(find('高くなかった', '高い', WordType.adjI)), ['ない', 'た']);
    expect(find('高かった', '高い', WordType.adjI), isNotNull);
  });

  test('formes polies et parlées : ませんでした, わかんない, 帰らなきゃ', () {
    expect(steps(find('食べませんでした', '食べる', WordType.v1)), ['ませんでした']);
    expect(steps(find('行きませんでした', '行く', WordType.v5)), ['ませんでした']);
    expect(find('わかんない', 'わかる', WordType.v5), isNotNull);
    expect(find('許さねえ', '許す', WordType.v5), isNotNull);
    expect(steps(find('帰らなきゃ', '帰る', WordType.v5)), ['ない', 'なきゃ']);
    expect(steps(find('しないで', 'する', WordType.vs)), ['ない', 'で']);
    expect(find('笑いながら', '笑う', WordType.v5), isNotNull);
    expect(find('食べすぎた', '食べる', WordType.v1), isNotNull);
  });

  test('ていく, てくる, てあげる, てほしい', () {
    expect(find('飛んでいきます', '飛ぶ', WordType.v5), isNotNull);
    expect(find('出てきました', '出る', WordType.v1), isNotNull);
    expect(find('買ってあげる', '買う', WordType.v5), isNotNull);
    expect(find('歩いて行った', '歩く', WordType.v5), isNotNull);
    expect(find('見てほしい', '見る', WordType.v1), isNotNull);
  });

  test('だ et です au passé', () {
    expect(steps(find('でした', 'です', WordType.cop)), ['た']);
    expect(typesFromPos(['copula']), {WordType.cop});
  });

  test('types JMdict', () {
    expect(typesFromPos(['Ichidan verb', 'transitive verb']), {WordType.v1});
    expect(typesFromPos(["Godan verb with 'ku' ending"]), {WordType.v5});
    expect(typesFromPos(['adjective (keiyoushi) - yoi/ii class']), {WordType.adjI});
    expect(typesFromPos(['noun (common) (futsuumeishi)']), isEmpty);
  });
}
