// Mêmes exemples que tests/test_mobile_reference.py (côté Python).

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/text_tools.dart';

const scores = {
  '▁': -1.0, '▁お': -2.0, 'お': -3.0, '前': -3.0, 'お前': -2.5, 'は': -2.0, '猫': -4.0, '!': -3.0,
};

void main() {
  test('OCR : jetons spéciaux et « ## » retirés', () {
    final vocab = ['[PAD]', '[UNK]', '[CLS]', '[SEP]', '猫', '##だ', '。'];
    expect(ocrDecode([2, 4, 5, 6, 3], vocab, {0, 1, 2, 3}), '猫だ。');
  });

  test('OCR : même nettoyage que manga-ocr', () {
    expect(ocrPostprocess('お 前\nは…'), 'お前は．．．');
    expect(ocrPostprocess('OK!12'), 'ＯＫ！１２');
    expect(ocrPostprocess('え・・・'), 'え．．．');
  });

  test('traduction : nettoyage comme le serveur', () {
    expect(cleanForTranslation('え\nっ！！！！'), 'えっ！！');
    expect(cleanForTranslation('そう……'), 'そう……');
  });

  test('SentencePiece : le meilleur score total gagne', () {
    expect(unigramPieces('お前は', scores), ['▁', 'お前', 'は']);
  });

  test('SentencePiece : inconnus fusionnés en un seul <unk>', () {
    expect(unigramPieces('猫犬馬', scores), ['▁', '猫', null]);
  });

  test('SentencePiece : pleine chasse normalisée', () {
    expect(unigramPieces('猫！', scores), ['▁', '猫', '!']);
  });

  test('Marian : numéros et retour au français', () {
    const vocab = {'</s>': 0, '<unk>': 1, '▁': 2, 'お前': 3, 'は': 4, '<pad>': 5};
    expect(marianEncode('お前は犬', scores, vocab, unkId: 1, eosId: 0), [2, 3, 4, 1, 0]);
    const tokens = ['</s>', '<unk>', '▁Tu', '▁es', '▁un', '▁chat', '.'];
    expect(marianDecode([2, 3, 4, 5, 6, 0], tokens, {0, 1}), 'Tu es un chat.');
  });

  test('kana', () {
    expect(toHiragana('タベル'), 'たべる');
    expect(isAllKana('たべル'), isTrue);
    expect(isAllKana('食べる'), isFalse);
    expect(isPunctuation('！'), isTrue);
  });
}
