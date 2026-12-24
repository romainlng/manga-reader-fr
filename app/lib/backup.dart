// Sauvegarde de la progression dans un fichier, et retour en arrière depuis ce
// fichier (téléphone changé, appli désinstallée).
//
// Tout ce que l'appli retient tient dans shared_preferences : on en écrit le
// contenu en JSON. La règle est « tout, sauf » (voir [_excluded]) : une donnée
// ajoutée plus tard sera sauvegardée sans rien changer ici.
// Testé par test/backup_test.dart.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'achievements.dart';
import 'app_prefs.dart';
import 'confusions.dart';
import 'course/course_progress.dart';
import 'course/grammar.dart';
import 'deck.dart';
import 'vocab_deck.dart';

const _app = 'yonde';
const _format = 1;

/// Ce qui ne quitte pas ce téléphone, et qu'un retour en arrière ne touche pas :
/// la clé du serveur (un secret), l'endroit du calcul, et la bibliothèque, dont
/// les photos de pages sont trop lourdes pour le fichier (sans elles, la liste
/// ne montrerait que des mangas vides).
const _excluded = {'server_url', 'server_key', 'on_device', 'library_v1'};

/// Restent aussi ici les paquets illisibles mis de côté par storage.dart.
bool _stays(String key) => _excluded.contains(key) || key.endsWith('_illisible');

/// Un fichier qu'on ne peut pas reprendre ; [message] s'affiche tel quel.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Une sauvegarde lue et vérifiée, pas encore appliquée.
class Backup {
  const Backup._(this.savedAt, this._values, {required this.words, required this.reviews});

  final DateTime savedAt;
  final int words, reviews;
  final Map<String, Object> _values;
}

/// « yonde-2026-12-22.json »
String backupFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'yonde-${now.year}-${two(now.month)}-${two(now.day)}.json';
}

Future<String> exportBackup(DateTime now) async {
  final p = await SharedPreferences.getInstance();
  return const JsonEncoder.withIndent(' ').convert({
    'app': _app,
    'format': _format,
    'savedAt': now.toUtc().toIso8601String(),
    'values': _snapshot(p),
  });
}

/// Lit un fichier de sauvegarde. Lance [BackupException] s'il n'est pas bon,
/// avant d'avoir touché à quoi que ce soit.
Backup readBackup(String text) {
  const unreadable = BackupException('Ce fichier n’est pas une sauvegarde de Yonde, ou il est abîmé.');
  try {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['app'] != _app) throw unreadable;
    if (json['format'] as int > _format) {
      throw const BackupException('Cette sauvegarde vient d’une version plus récente. Mets Yonde à jour.');
    }
    final values = <String, Object>{
      for (final MapEntry(:key, :value) in (json['values'] as Map<String, dynamic>).entries)
        if (!_stays(key)) key: value is List ? List<String>.from(value) : value as Object,
    };
    // Tout relire maintenant : au démarrage, un paquet illisible serait
    // remplacé en silence par un paquet vide (storage.dart).
    T? parse<T, J>(String key, T Function(J) read) {
      final v = values[key];
      return v == null ? null : read(jsonDecode(v as String) as J);
    }

    final deck = parse('deck_v1', Deck.fromJson);
    final vocab = parse('vocab_v1', VocabDeck.fromJson);
    parse('kanji_lessons_v1', CourseProgress.fromJson);
    parse('grammar_v1', GrammarProgress.fromJson);
    parse('achievements_v1', Achievements.fromJson);
    parse('confusions_v1', Confusions.fromJson);
    return Backup._(
      DateTime.parse(json['savedAt'] as String),
      values,
      words: vocab?.words.length ?? 0,
      reviews: (deck?.logs.length ?? 0) + (vocab?.logs.length ?? 0),
    );
  } on BackupException {
    rethrow;
  } catch (_) {
    throw unreadable;
  }
}

/// Remplace la progression et les réglages de ce téléphone. En cas d'échec, ce
/// qui y était est remis en place.
Future<void> restoreBackup(Backup backup) async {
  final p = await SharedPreferences.getInstance();
  final before = _snapshot(p);
  try {
    await _replace(p, backup._values);
    // Un réglage du mauvais type empêcherait l'appli de s'ouvrir.
    await AppPrefs.load();
  } catch (_) {
    await _replace(p, before);
    await AppPrefs.load();
    throw const BackupException('Cette sauvegarde n’a pas pu être reprise. Rien n’a changé.');
  }
}

Map<String, Object> _snapshot(SharedPreferences p) => {
  for (final key in p.getKeys().toList()..sort())
    if (!_stays(key)) key: p.get(key)!,
};

Future<void> _replace(SharedPreferences p, Map<String, Object> values) async {
  for (final key in _snapshot(p).keys) {
    if (!values.containsKey(key)) await p.remove(key);
  }
  for (final MapEntry(:key, :value) in values.entries) {
    await switch (value) {
      final bool v => p.setBool(key, v),
      final int v => p.setInt(key, v),
      final double v => p.setDouble(key, v),
      final String v => p.setString(key, v),
      final List<String> v => p.setStringList(key, v),
      _ => throw FormatException('valeur inattendue pour $key'),
    };
  }
}
