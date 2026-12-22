// Réglages de connexion au serveur, gardés sur le téléphone.

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Le serveur du PC (v1) est un outil de développement : ses réglages
/// n'apparaissent pas dans la version publiée, où le http:// est interdit.
const serverModeAvailable = !kReleaseMode;

class ServerSettings {
  const ServerSettings({required this.baseUrl, required this.apiKey});

  /// Exemple : http://192.168.1.20:8000 (adresse du PC sur le Wi-Fi).
  final String baseUrl;
  final String apiKey;

  bool get isComplete => baseUrl.isNotEmpty && apiKey.isNotEmpty;

  /// Nettoie une adresse tapée à la main : « 192.168.1.20 » ->
  /// « http://192.168.1.20:8000 », sans « / » final.
  static String normalizeUrl(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    final uri = Uri.tryParse(url);
    if (uri != null && !uri.hasPort) url = '$url:8000';
    return url;
  }

  static Future<ServerSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ServerSettings(
      baseUrl: prefs.getString('server_url') ?? '',
      apiKey: prefs.getString('server_key') ?? '',
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', baseUrl);
    await prefs.setString('server_key', apiKey);
  }
}
