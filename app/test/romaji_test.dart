// Saisie en romaji -> hiragana, et comparaison des réponses tapées.

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/course/romaji.dart';

void main() {
  test('syllabes simples et composées', () {
    expect(romajiToKana('tabemasu'), 'たべます');
    expect(romajiToKana('watashi'), 'わたし');
    expect(romajiToKana('gakusei'), 'がくせい');
    expect(romajiToKana('kyoushitsu'), 'きょうしつ');
    expect(romajiToKana('toshokan', finished: true), 'としょかん');
    expect(romajiToKana('jaanai'), 'じゃあない');
    expect(romajiToKana('chiisai'), 'ちいさい');
    expect(romajiToKana('fu tsu'), 'ふ つ');
  });

  test('petit っ, ん et trait d’allongement', () {
    expect(romajiToKana('kitte'), 'きって');
    expect(romajiToKana('zasshi'), 'ざっし');
    expect(romajiToKana('matcha'), 'まっちゃ');
    expect(romajiToKana('konnichiha'), 'こんにちは');
    expect(romajiToKana('konnbanha'), 'こんばんは');
    expect(romajiToKana("kon'ya"), 'こんや');
    expect(romajiToKana('konya'), 'こにゃ');
    expect(romajiToKana('sensei'), 'せんせい');
    expect(romajiToKana('ra-men'), 'らーめn');
    expect(romajiToKana('ra-men', finished: true), 'らーめん');
  });

  test('saisie en cours : la lettre en attente reste visible', () {
    expect(romajiToKana('tab'), 'たb');
    expect(romajiToKana('gakusein'), 'がくせいn');
    expect(romajiToKana('gakusein', finished: true), 'がくせいん');
  });

  test('ce qui n’est pas du romaji passe tel quel', () {
    expect(romajiToKana('わたし wa'), 'わたし わ');
    expect(romajiToKana('Desu.'), 'です.');
  });

  test('réponses : espaces, ponctuation et katakana ignorés', () {
    expect(answerMatch('watashiha gakuseidesu', ['わたしは がくせいです']), AnswerMatch.exact);
    expect(answerMatch('Reo desu.', ['レオです']), AnswerMatch.exact);
    expect(answerMatch('ha i so u de su', ['はい そうです']), AnswerMatch.exact);
  });

  test('particule écrite comme elle se prononce : juste, mais signalé', () {
    expect(answerMatch('watashiwa gakuseidesu', ['わたしは がくせいです']), AnswerMatch.particleSpelling);
    expect(answerMatch('pan o tabemasu', ['パンを たべます']), AnswerMatch.particleSpelling);
  });

  test('réponse fausse ou vide', () {
    expect(answerMatch('sensei desu', ['がくせいです']), AnswerMatch.wrong);
    expect(answerMatch('  ', ['がくせいです']), AnswerMatch.wrong);
  });
}
