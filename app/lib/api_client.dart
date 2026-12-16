// Dialogue avec le serveur Python sur le PC (voir server/api.py).

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:http/http.dart' as http;

import 'bubbles.dart';
import 'reading.dart';
import 'settings.dart';

/// Erreur affichable telle quelle à l'utilisateur.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this.settings, {http.Client? client}) : _client = client ?? http.Client();

  final ServerSettings settings;
  final http.Client _client;

  static const _timeout = Duration(seconds: 60);

  Uri _uri(String path) => Uri.parse('${settings.baseUrl}$path');

  Map<String, String> get _headers => {'X-API-Key': settings.apiKey};

  /// Envoie la photo et le cadre de la bulle (fractions de 0 à 1 de l'image).
  Future<Reading> read(Uint8List photo, Rect box) async {
    final request = http.MultipartRequest('POST', _uri('/read'))
      ..headers.addAll(_headers)
      ..fields['box'] = [box.left, box.top, box.right, box.bottom]
          .map((v) => v.clamp(0.0, 1.0).toStringAsFixed(4))
          .join(',')
      ..files.add(http.MultipartFile.fromBytes('image', photo, filename: 'page.jpg'));
    return Reading.fromJson(
        await _send(() async => http.Response.fromStream(await _client.send(request))));
  }

  /// Envoie la photo de la page ; le serveur renvoie les bulles trouvées,
  /// dans l'ordre de lecture.
  Future<Detection> detect(Uint8List photo) async {
    final request = http.MultipartRequest('POST', _uri('/detect'))
      ..headers.addAll(_headers)
      ..files.add(http.MultipartFile.fromBytes('image', photo, filename: 'page.jpg'));
    return Detection.fromJson(
        await _send(() async => http.Response.fromStream(await _client.send(request))));
  }

  /// Analyse un texte tapé ou corrigé à la main (sans OCR).
  Future<Reading> analyze(String text) async => Reading.fromJson(await _send(() => _client.post(
        _uri('/analyze'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      )));

  /// Vérifie que le serveur répond et que la clé est bonne.
  Future<void> check() async {
    await analyze('猫');
  }

  /// Envoie la requête et renvoie le JSON décodé, ou lève une ApiException.
  Future<Map<String, dynamic>> _send(Future<http.Response> Function() call) async {
    final http.Response response;
    try {
      response = await call().timeout(_timeout);
    } catch (e) {
      throw ApiException(
          'Serveur injoignable (${settings.baseUrl}). Le PC est-il allumé, '
          'le serveur lancé, et le téléphone sur le même Wi-Fi ?');
    }
    switch (response.statusCode) {
      case 200:
        return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      case 401:
        throw ApiException('Clé d\'accès refusée : vérifie-la dans les réglages.');
      case 503:
        throw ApiException('Le détecteur de bulles n\'est pas chargé : '
            'relance le serveur (après pip install -e ".[ocr,dev]").');
      default:
        throw ApiException('Erreur du serveur (${response.statusCode}).');
    }
  }
}
