// Tests de la lecture du JSON du serveur et du client HTTP (sans vrai serveur).

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kana_app/api_client.dart';
import 'package:kana_app/reading.dart';
import 'package:kana_app/settings.dart';

// Une réponse au format de server/api.py (voir tests/test_api.py côté Python).
const sample = {
  'text': '食べられなかった',
  'words': [
    {
      'surface': '食べられなかった',
      'reading': 'たべられなかった',
      'base': '食べる',
      'pos': 'verbe',
      'aux': [
        {'surface': 'られ', 'base': 'られる', 'meaning': 'passif / possible / respect'},
        {'surface': 'なかっ', 'base': 'ない', 'meaning': 'négation'},
      ],
      'entries': [
        {
          'kanji': ['食べる'],
          'kana': ['たべる'],
          'common': true,
          'lang': 'fr',
          'senses': [
            {'glosses': ['manger'], 'pos': ['Ichidan verb'], 'source': 'jmdict'},
          ],
        },
      ],
    },
    {'surface': 'よ', 'reading': 'よ', 'base': 'よ', 'pos': 'particule', 'aux': [], 'entries': []},
    {'surface': 'だ', 'reading': 'だ', 'base': 'だ', 'pos': 'auxiliaire', 'grammar': '« c\'est » (familier)', 'aux': [], 'entries': []},
  ],
  'timings_ms': {'segment': 1.2, 'dictionary': 0.4, 'total': 2},
};

void main() {
  test('Reading.fromJson lit mots, auxiliaires, entrées et temps', () {
    final r = Reading.fromJson(sample);
    expect(r.words, hasLength(3));
    expect(r.words[2].grammar, contains('c\'est'));
    final w = r.words.first;
    expect(w.base, '食べる');
    expect(w.aux[1].meaning, 'négation');
    expect(w.entries.single.headword, '食べる');
    expect(w.entries.single.senses.single.glosses, ['manger']);
    expect(w.needsReading, isTrue);
    expect(r.words[1].isGrammar, isTrue);
    expect(r.words[1].found, isFalse);
    expect(r.timingsMs['total'], 2.0);
  });

  group('ServerSettings.normalizeUrl', () {
    test('ajoute http:// et le port 8000', () {
      expect(ServerSettings.normalizeUrl(' 192.168.1.20 '), 'http://192.168.1.20:8000');
    });
    test('garde un port donné et retire le / final', () {
      expect(ServerSettings.normalizeUrl('http://pc:9000/'), 'http://pc:9000');
    });
  });

  group('ApiClient', () {
    const settings = ServerSettings(baseUrl: 'http://pc:8000', apiKey: 'cle');

    test('read envoie la clé, la photo et le cadre', () async {
      late http.BaseRequest seen;
      String body = '';
      final client = MockClient((request) async {
        seen = request;
        body = request.body;
        return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
      });
      final r = await ApiClient(settings, client: client)
          .read(Uint8List.fromList([1, 2, 3]), const Rect.fromLTRB(0.1, 0.2, 0.5, 0.6));
      expect(r.text, '食べられなかった');
      expect(seen.url.toString(), 'http://pc:8000/read');
      expect(seen.headers['X-API-Key'], 'cle');
      expect(body, contains('0.1000,0.2000,0.5000,0.6000'));
    });

    test('401 donne un message clair', () async {
      final client = MockClient((_) async => http.Response('', 401));
      expect(
        () => ApiClient(settings, client: client).analyze('猫'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Clé'))),
      );
    });

    test('serveur injoignable donne un message clair', () async {
      final client = MockClient((_) async => throw http.ClientException('refusé'));
      expect(
        () => ApiClient(settings, client: client).analyze('猫'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Wi-Fi'))),
      );
    });
  });

  test('timingLine : temps de calcul sous la bulle', () {
    const r = Reading(text: '猫', words: [], timingsMs: {'ocr': 851.4, 'segment': 12.2, 'total': 870});
    expect(timingLine(r, detectMs: 620, translateMs: 410.6),
        'page 620 ms · OCR 851 ms · mots 12 ms · traduction 411 ms');
    expect(timingLine(r), 'OCR 851 ms · mots 12 ms · traduction…');
  });
}
