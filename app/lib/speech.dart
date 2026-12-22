// La voix japonaise : la synthèse vocale d'Android (moteur déjà présent sur
// le téléphone), via le paquet flutter_tts (licence MIT).
//
// Rien à importer dans l'appli : il suffit que la voix japonaise soit
// téléchargée dans les réglages du téléphone (Samsung : Paramètres > Gestion
// globale > Synthèse vocale ; moteur Google : « Installer les données
// vocales » > japonais). Si elle manque, [Speech.available] renvoie false et
// l'écran l'explique.
//
// Toute erreur (pas de moteur, tests sans téléphone) est avalée : sans voix,
// le cours reste utilisable.

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_tts/flutter_tts.dart';

abstract class Speech {
  /// La voix japonaise est-elle installée ?
  Future<bool> available();

  /// Lit [jp] à voix haute (les espaces entre les mots sont retirés, pour ne
  /// pas marquer de pause).
  Future<void> say(String jp);
}

class TtsSpeech implements Speech {
  FlutterTts? _tts;
  bool? _ok;

  Future<FlutterTts?> _engine() async {
    if (_tts != null) return _tts;
    try {
      final tts = FlutterTts();
      _ok = (await tts.isLanguageAvailable('ja-JP')) == true;
      if (_ok!) {
        await tts.setLanguage('ja-JP');
      }
      _tts = tts;
    } catch (e) {
      debugPrint('Synthèse vocale indisponible : $e');
      _ok = false;
    }
    return _tts;
  }

  @override
  Future<bool> available() async {
    await _engine();
    return _ok ?? false;
  }

  @override
  Future<void> say(String jp) async {
    final tts = await _engine();
    if (tts == null || _ok != true) return;
    try {
      await tts.stop();
      await tts.setVolume(speechVolume);
      await tts.setSpeechRate(speechSpeed.rate);
      await tts.speak(jp.replaceAll(' ', ''));
    } catch (e) {
      debugPrint('Lecture impossible : $e');
    }
  }
}

/// Volume de la voix, de 0 à 1 (réglage de l'appli, voir AppPrefs.apply).
double speechVolume = 1;

/// Vitesse de la voix : 0,5 est la vitesse normale du moteur d'Android ; par
/// défaut, un peu plus lent, pour apprendre.
enum VoiceSpeed {
  slow('Lente', 0.3),
  normal('Normale', 0.42),
  fast('Rapide', 0.55);

  const VoiceSpeed(this.label, this.rate);

  final String label;
  final double rate;
}

VoiceSpeed speechSpeed = VoiceSpeed.normal;

/// La voix utilisée par l'appli (remplaçable dans les tests).
Speech speech = TtsSpeech();
