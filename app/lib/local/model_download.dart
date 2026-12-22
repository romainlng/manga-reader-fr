// Téléchargement des fichiers de lecture (modèles et dictionnaire).
//
// Ils pèsent plus de 500 Mo : trop lourd pour le dépôt Git, et inutile de les
// retélécharger à chaque mise à jour de l'appli. Ils sont donc publiés à part,
// dans une « release » GitHub, avec un manifest.json qui donne pour chaque
// fichier sa taille et son empreinte SHA-256 (scripts/prepare_release.py).
//
// Déroulé :
//   1. on lit le manifeste ;
//   2. on garde les fichiers absents ou différents (même mécanisme pour une
//      première installation et pour une mise à jour du dictionnaire) ;
//   3. chacun est écrit dans un fichier « .part ». Si le réseau coupe, on
//      redemande seulement la suite (en-tête HTTP Range) ;
//   4. l'empreinte est vérifiée, puis « .part » prend son nom définitif : un
//      fichier incomplet n'est donc jamais vu par l'appli.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'model_files.dart';

/// « models-v1 » = format des fichiers attendu par ce code. Un modèle
/// incompatible devra être publié sous une autre étiquette (models-v2), pour
/// ne pas casser les applis déjà installées.
const modelsBaseUrl = 'https://github.com/romainlng/manga-reader-fr/releases/download/models-v1';

/// Erreur affichable telle quelle.
class DownloadException implements Exception {
  DownloadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ModelFile {
  const ModelFile({required this.name, required this.size, required this.sha256});

  final String name;
  final int size; // en octets
  final String sha256;
}

class ModelManifest {
  const ModelManifest(this.files);

  final List<ModelFile> files;

  /// Lit manifest.json. Seuls les noms connus de l'appli sont acceptés : un
  /// manifeste abîmé ne peut pas écrire ailleurs que prévu.
  factory ModelManifest.parse(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final files = [
        for (final f in json['files'] as List)
          ModelFile(
            name: f['name'] as String,
            size: f['size'] as int,
            sha256: f['sha256'] as String,
          ),
      ];
      final expected = {for (final names in modelFiles.values) ...names};
      final names = {for (final f in files) f.name};
      if (files.length != expected.length || !setEquals(names, expected)) {
        throw const FormatException('liste de fichiers inattendue');
      }
      return ModelManifest(files);
    } catch (_) {
      throw DownloadException('La liste des fichiers est illisible. Réessaie plus tard.');
    }
  }
}

int totalSize(Iterable<ModelFile> files) => files.fold(0, (n, f) => n + f.size);

/// « 523 Mo » (1 Mo = 1 000 000 octets, comme l'affiche Android).
String formatMb(int bytes) => '${(bytes / 1e6).round()} Mo';

/// L'état du téléchargement, partagé par les écrans : on peut quitter l'écran
/// sans l'interrompre (mais pas fermer l'appli).
class ModelDownloader extends ChangeNotifier {
  ModelDownloader({
    http.Client Function()? client,
    Future<String> Function()? directory,
    this.retryDelay = const Duration(seconds: 2),
  })  : _newClient = client ?? http.Client.new,
        _directory = directory ?? (() async => (await ModelDir.private()).path);

  static final ModelDownloader instance = ModelDownloader();

  final http.Client Function() _newClient;
  final Future<String> Function() _directory;
  final Duration retryDelay;

  static const _timeout = Duration(seconds: 30);
  static const _maxFailures = 3; // échecs d'affilée sans recevoir un octet

  /// Fichiers à télécharger ; null tant qu'on n'a pas vérifié.
  List<ModelFile>? pending;
  bool checking = false;
  bool downloading = false;
  String? error;
  int done = 0; // octets reçus, pour la barre de progression
  int total = 0;
  bool _cancelled = false;
  int _shownPercent = -1;

  double get progress => total == 0 ? 0 : done / total;

  /// Compare le téléphone au manifeste. Remplit [pending].
  Future<void> check() async {
    if (checking || downloading) return;
    checking = true;
    error = null;
    notifyListeners();
    final client = _newClient();
    try {
      final http.Response r;
      try {
        r = await client.get(Uri.parse('$modelsBaseUrl/manifest.json')).timeout(_timeout);
      } catch (_) {
        throw DownloadException('Pas de connexion à GitHub. Vérifie ton réseau, puis réessaie.');
      }
      if (r.statusCode != 200) {
        throw DownloadException('Les fichiers sont indisponibles pour l’instant (HTTP ${r.statusCode}).');
      }
      final manifest = ModelManifest.parse(utf8.decode(r.bodyBytes));
      pending = await _pendingFiles(manifest, await _directory());
    } on DownloadException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Erreur pendant la vérification : $e';
    } finally {
      client.close();
      checking = false;
      notifyListeners();
    }
  }

  /// Télécharge les fichiers de [pending].
  Future<void> download() async {
    final files = pending;
    if (files == null || files.isEmpty || checking || downloading) return;
    downloading = true;
    _cancelled = false;
    error = null;
    done = 0;
    total = totalSize(files);
    _shownPercent = -1;
    notifyListeners();
    final client = _newClient();
    try {
      final dir = await _directory();
      await Directory(dir).create(recursive: true);
      for (final f in files) {
        await _fetch(client, dir, f);
        if (_cancelled) break;
        pending = [...pending!.where((p) => p.name != f.name)];
      }
    } on DownloadException catch (e) {
      error = e.message;
    } on FileSystemException {
      error = 'Écriture impossible : il manque sans doute de la place sur le téléphone. '
          'Libère ${formatMb(totalSize(pending!))}, puis reprends.';
    } catch (e) {
      error = 'Téléchargement interrompu : $e';
    } finally {
      client.close();
      downloading = false;
      notifyListeners();
    }
  }

  /// Met en pause : ce qui est reçu est gardé.
  void cancel() => _cancelled = true;

  Future<void> _fetch(http.Client client, String dir, ModelFile f) async {
    // L'empreinte dans le nom : un reste d'une ancienne version n'est pas repris.
    final part = File('$dir/${f.name}.${f.sha256.substring(0, 8)}.part');
    await _removeOldParts(dir, f, keep: part.path);
    final before = done;
    var failures = 0;
    var corrupted = false;
    while (true) {
      var have = await part.exists() ? await part.length() : 0;
      if (have > f.size) {
        await part.delete();
        have = 0;
      }
      _setDone(before + have);
      if (have == f.size) {
        if (await sha256Of(part.path) == f.sha256) break;
        await part.delete();
        if (corrupted) throw DownloadException('Le fichier ${f.name} arrive abîmé. Réessaie plus tard.');
        corrupted = true;
        continue;
      }
      try {
        await _receive(client, part, f, have, before);
      } on FileSystemException {
        rethrow;
      } on DownloadException {
        rethrow;
      } catch (_) {
        // Réseau coupé : on reprendra où on en était.
      }
      if (_cancelled) return;
      final now = await part.exists() ? await part.length() : 0;
      if (now > have) {
        failures = 0;
      } else if (++failures >= _maxFailures) {
        throw DownloadException('Connexion perdue. Ce qui est déjà reçu est gardé : touche « Reprendre ».');
      } else {
        await Future<void>.delayed(retryDelay);
      }
    }
    await part.rename('$dir/${f.name}');
    await _record(dir, f);
    _setDone(before + f.size);
  }

  /// Reçoit la suite du fichier à partir de l'octet [have].
  Future<void> _receive(http.Client client, File part, ModelFile f, int have, int before) async {
    final request = http.Request('GET', Uri.parse('$modelsBaseUrl/${f.name}'));
    if (have > 0) request.headers['Range'] = 'bytes=$have-';
    final response = await client.send(request).timeout(_timeout);
    // 206 = la suite demandée ; 200 = le serveur renvoie tout depuis le début.
    final resumed = response.statusCode == 206;
    if (!resumed && response.statusCode != 200) {
      unawaited(response.stream.listen(null).cancel());
      if (response.statusCode >= 500) throw http.ClientException('HTTP ${response.statusCode}');
      throw DownloadException('Le fichier ${f.name} est indisponible (HTTP ${response.statusCode}).');
    }
    var received = resumed ? have : 0;
    final out = await part.open(mode: resumed ? FileMode.append : FileMode.write);
    try {
      await for (final chunk in response.stream.timeout(_timeout)) {
        if (_cancelled) return; // quitter la boucle ferme la connexion
        await out.writeFrom(chunk);
        received += chunk.length;
        if (received > f.size) return; // refusé au tour suivant
        _setDone(before + received);
      }
    } finally {
      await out.close();
    }
  }

  /// Redessine à chaque pour cent, pas à chaque paquet reçu.
  void _setDone(int value) {
    done = value;
    final percent = (progress * 100).floor();
    if (percent != _shownPercent) {
      _shownPercent = percent;
      notifyListeners();
    }
  }
}

/// Fichiers du manifeste absents du téléphone, ou d'une autre version.
Future<List<ModelFile>> _pendingFiles(ModelManifest manifest, String dir) async {
  final installed = await _installed(dir);
  final out = <ModelFile>[];
  for (final f in manifest.files) {
    final file = File('$dir/${f.name}');
    if (!await file.exists() || await file.length() != f.size) {
      out.add(f);
    } else if (installed[f.name] != f.sha256) {
      // Copié par câble USB (push_models.ps1) : empreinte inconnue, à calculer.
      if (await sha256Of(file.path) == f.sha256) {
        await _record(dir, f);
      } else {
        out.add(f);
      }
    }
  }
  return out;
}

/// installed.json : l'empreinte de chaque fichier téléchargé, pour ne pas
/// relire 500 Mo à chaque vérification.
Future<Map<String, dynamic>> _installed(String dir) async {
  try {
    return jsonDecode(await File('$dir/installed.json').readAsString()) as Map<String, dynamic>;
  } catch (_) {
    return {}; // absent ou illisible : on recalculera les empreintes
  }
}

Future<void> _record(String dir, ModelFile f) async {
  final all = await _installed(dir)
    ..[f.name] = f.sha256;
  await File('$dir/installed.json').writeAsString(jsonEncode(all), flush: true);
}

Future<void> _removeOldParts(String dir, ModelFile f, {required String keep}) async {
  await for (final e in Directory(dir).list()) {
    final name = e.uri.pathSegments.last;
    if (e is File && name.startsWith('${f.name}.') && name.endsWith('.part') && e.path != keep) {
      await e.delete();
    }
  }
}

/// Empreinte d'un fichier, calculée à part (isolate) pour ne pas figer l'écran.
Future<String> sha256Of(String path) =>
    Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());
