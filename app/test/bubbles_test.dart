// Tests des bulles détectées : lecture du JSON, bulle sous le doigt, client HTTP.

import 'dart:convert';
import 'dart:typed_data';

import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kana_app/api_client.dart';
import 'package:kana_app/bubbles.dart';
import 'package:kana_app/settings.dart';

// Une réponse au format de POST /detect (voir tests/test_bubbles.py côté Python).
const sample = {
  'width': 1200,
  'height': 1800,
  'bubbles': [
    {'box': [0.6, 0.1, 0.8, 0.3], 'score': 0.93, 'kind': 'text_bubble'},
    {'box': [0.1, 0.12, 0.3, 0.35], 'score': 0.88, 'kind': 'text_bubble'},
    {'box': [0.2, 0.15, 0.25, 0.2], 'score': 0.6, 'kind': 'text_free'},
  ],
  'timings_ms': {'detect': 412.5, 'total': 430},
};

void main() {
  final detection = Detection.fromJson(sample);

  test('Detection.fromJson lit les cadres, scores et temps', () {
    expect(detection.bubbles, hasLength(3));
    final first = detection.bubbles.first;
    expect(first.box.left, 0.6);
    expect(first.box.bottom, 0.3);
    expect(first.kind, 'text_bubble');
    expect(detection.timingsMs['total'], 430.0);
  });

  group('bubbleAt', () {
    test('trouve la bulle sous le doigt', () {
      expect(bubbleAt(detection.bubbles, const Offset(0.7, 0.2)), 0);
    });
    test('prend la plus petite quand deux cadres se chevauchent', () {
      expect(bubbleAt(detection.bubbles, const Offset(0.22, 0.17)), 2);
      expect(bubbleAt(detection.bubbles, const Offset(0.12, 0.3)), 1);
    });
    test('accepte un doigt un peu à côté du cadre', () {
      expect(bubbleAt(detection.bubbles, const Offset(0.805, 0.2)), 0);
    });
    test('null hors des bulles', () {
      expect(bubbleAt(detection.bubbles, const Offset(0.5, 0.9)), isNull);
      expect(bubbleAt(const [], const Offset(0.5, 0.5)), isNull);
    });
  });

  group('ApiClient.detect', () {
    const settings = ServerSettings(baseUrl: 'http://pc:8000', apiKey: 'cle');

    test('envoie la photo et la clé, lit les bulles', () async {
      late http.BaseRequest seen;
      final client = MockClient((request) async {
        seen = request;
        return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
      });
      final d = await ApiClient(settings, client: client).detect(Uint8List.fromList([1, 2, 3]));
      expect(seen.url.toString(), 'http://pc:8000/detect');
      expect(seen.headers['X-API-Key'], 'cle');
      expect(d.bubbles, hasLength(3));
    });

    test('envoie la page choisie dans le champ box', () async {
      String body = '';
      final client = MockClient((request) async {
        body = request.body;
        return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
      });
      await ApiClient(settings, client: client)
          .detect(Uint8List.fromList([1, 2, 3]), page: const Rect.fromLTRB(0.2, 0, 1, 1));
      expect(body, contains('name="box"'));
      expect(body, contains('0.2000,0.0000,1.0000,1.0000'));
    });

    test('sans page, pas de champ box', () async {
      String body = '';
      final client = MockClient((request) async {
        body = request.body;
        return http.Response.bytes(utf8.encode(jsonEncode(sample)), 200);
      });
      await ApiClient(settings, client: client).detect(Uint8List.fromList([1, 2, 3]));
      expect(body, isNot(contains('name="box"')));
    });

    test('503 : détecteur non chargé, message clair', () async {
      // FastAPI renvoie {"detail": "..."} : l'appli reprend ce texte.
      final client = MockClient((_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'detail': 'Détecteur de bulles non chargé'})), 503));
      expect(
        () => ApiClient(settings, client: client).detect(Uint8List(0)),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Détecteur'))),
      );
    });

    test('503 sans détail : message générique', () async {
      final client = MockClient((_) async => http.Response('', 503));
      expect(
        () => ApiClient(settings, client: client).detect(Uint8List(0)),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('modèle'))),
      );
    });
  });

  group('ApiClient.translate', () {
    const settings = ServerSettings(baseUrl: 'http://pc:8000', apiKey: 'cle');

    test('envoie le texte et renvoie la traduction', () async {
      late http.Request seen;
      final client = MockClient((request) async {
        seen = request;
        return http.Response.bytes(
            utf8.encode(jsonEncode({'text': '猫', 'translation': 'Chat.', 'timings_ms': {'translate': 80.0}})),
            200);
      });
      final fr = await ApiClient(settings, client: client).translate('猫');
      expect(fr, 'Chat.');
      expect(seen.url.toString(), 'http://pc:8000/translate');
      expect(jsonDecode(seen.body), {'text': '猫'});
    });

    test('503 : traducteur non chargé', () async {
      final client = MockClient((_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'detail': 'Traducteur non chargé'})), 503));
      expect(
        () => ApiClient(settings, client: client).translate('猫'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Traducteur'))),
      );
    });
  });
}
