// Dialogue avec le serveur Python sur le PC (voir server/api.py).

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:http/http.dart' as http;

import 'bubbles.dart';
import 'engine.dart';
import 'reading.dart';
import 'settings.dart';

/// Erreur affichable telle quelle à l'utilisateur.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiClient implements ReadingEngine {
  ApiClient(this.settings, {http.Client? client}) : _client = client ?? http.Client();

  final ServerSettings settings;
  final http.Client _client;

  static const _timeout = Duration(seconds: 60);

  Uri _uri(String path) => Uri.parse('${settings.baseUrl}$path');

  Map<String, String> get _headers => {'X-API-Key': settings.apiKey};

  /// Envoie la photo et le cadre de la bulle (fractions de 0 à 1 de l'image).
  @override
  Future<Reading> read(Uint8List photo, Rect box) async {
    final request = http.MultipartRequest('POST', _uri('/read'))
      ..headers.addAll(_headers)
      ..fields['box'] = _boxField(box)
      ..files.add(http.MultipartFile.fromBytes('image', photo, filename: 'page.jpg'));
    return Reading.fromJson(
        await _send(() async => http.Response.fromStream(await _client.send(request))));
  }

  /// Envoie la photo de la page ; le serveur renvoie les bulles trouvées,
  /// dans l'ordre de lecture. [page] (fractions) limite la recherche à la page
  /// choisie, quand la page voisine est visible sur la photo.
  @override
  Future<Detection> detect(Uint8List photo, {Rect? page}) async {
    final request = http.MultipartRequest('POST', _uri('/detect'))
      ..headers.addAll(_headers)
      ..files.add(http.MultipartFile.fromBytes('image', photo, filename: 'page.jpg'));
    if (page != null) request.fields['box'] = _boxField(page);
    return Detection.fromJson(
        await _send(() async => http.Response.fromStream(await _client.send(request))));
  }

  /// Cadre en fractions -> « x0,y0,x1,y1 », le format attendu par le serveur.
  static String _boxField(Rect box) => [box.left, box.top, box.right, box.bottom]
      .map((v) => v.clamp(0.0, 1.0).toStringAsFixed(4))
      .join(',');

  /// Analyse un texte tapé ou corrigé à la main (sans OCR).
  @override
  Future<Reading> analyze(String text) async => Reading.fromJson(await _send(() => _client.post(
        _uri('/analyze'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      )));

  /// Traduit en français le texte d'une bulle (route /translate).
  @override
  Future<String> translate(String text) async {
    final json = await _send(() => _client.post(
          _uri('/translate'),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode({'text': text}),
        ));
    return json['translation'] as String;
  }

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
        // Le serveur dit quel modèle manque (détecteur ou traducteur).
        throw ApiException('${_detail(response) ?? 'Un modèle n\'est pas chargé'} : '
            'relance le serveur (après pip install -e ".[ocr,dev]").');
      default:
        throw ApiException('Erreur du serveur (${response.statusCode}).');
    }
  }

  /// Le champ « detail » d'une erreur FastAPI, s'il existe.
  static String? _detail(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map && json['detail'] is String ? json['detail'] as String : null;
    } on FormatException {
      return null;
    }
  }
}
