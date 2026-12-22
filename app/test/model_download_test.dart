// Téléchargement des fichiers de lecture : reprise, vérification, mise à jour.

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kana_app/local/model_download.dart';
import 'package:kana_app/local/model_files.dart';

/// Un faux GitHub, qui sait couper la connexion ou abîmer un fichier.
class FakeRelease {
  FakeRelease() {
    for (final name in {for (final n in modelFiles.values) ...n}) {
      files[name] = utf8.encode('contenu de $name ' * 20);
    }
  }

  final Map<String, List<int>> files = {};
  final List<String> requests = []; // « fichier » ou « fichier bytes=… »
  String? cutOnce; // coupe ce fichier au milieu, une fois
  String? corrupt; // renvoie toujours ce fichier abîmé
  bool ignoreRange = false;
  bool offline = false;

  String get manifest => jsonEncode({
        'files': [
          for (final MapEntry(:key, :value) in files.entries)
            {'name': key, 'size': value.length, 'sha256': '${sha256.convert(value)}'},
        ],
      });

  http.Client client() => MockClient.streaming((request, _) async {
        if (offline) throw const SocketException('hors ligne');
        final name = request.url.pathSegments.last;
        if (name == 'manifest.json') return _reply(200, utf8.encode(manifest));
        final range = request.headers['Range'];
        requests.add(range == null ? name : '$name $range');
        final all = files[name]!;
        final from = range == null || ignoreRange ? 0 : int.parse(range.substring(6, range.length - 1));
        var body = all.sublist(from);
        if (corrupt == name) body = List.filled(body.length, 0);
        final status = from > 0 ? 206 : 200;
        if (cutOnce == name) {
          cutOnce = null;
          return http.StreamedResponse(_cut(body.sublist(0, body.length ~/ 2)), status);
        }
        return _reply(status, body);
      });

  static http.StreamedResponse _reply(int status, List<int> body) =>
      http.StreamedResponse(Stream.value(body), status);

  static Stream<List<int>> _cut(List<int> half) async* {
    yield half;
    throw http.ClientException('connexion coupée');
  }
}

void main() {
  late Directory dir;
  late FakeRelease release;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('yomu');
    release = FakeRelease();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  ModelDownloader downloader() => ModelDownloader(
        client: release.client,
        directory: () async => '${dir.path}/models',
        retryDelay: Duration.zero,
      );

  Future<ModelDownloader> run() async {
    final d = downloader();
    await d.check();
    await d.download();
    return d;
  }

  void expectInstalled() {
    for (final MapEntry(:key, :value) in release.files.entries) {
      expect(File('${dir.path}/models/$key').readAsBytesSync(), value, reason: key);
    }
    expect(dir.listSync(recursive: true).where((f) => f.path.endsWith('.part')), isEmpty);
    expect(ModelDir('${dir.path}/models').missing(), isEmpty);
  }

  test('première installation : tout est téléchargé, puis plus rien à faire', () async {
    final d = await run();
    expect(d.error, isNull);
    expect(d.pending, isEmpty);
    expect(d.progress, 1);
    expectInstalled();

    release.requests.clear();
    await d.check();
    expect(d.pending, isEmpty);
    expect(release.requests, isEmpty);
  });

  test('connexion coupée : seule la suite est redemandée', () async {
    release.cutOnce = 'dict.sqlite';
    final d = await run();
    expect(d.error, isNull);
    expectInstalled();
    final half = release.files['dict.sqlite']!.length ~/ 2;
    expect(release.requests.where((r) => r.startsWith('dict')), ['dict.sqlite', 'dict.sqlite bytes=$half-']);
  });

  test('serveur qui ignore la reprise : le fichier repart de zéro, sans doublon', () async {
    release
      ..cutOnce = 'dict.sqlite'
      ..ignoreRange = true;
    expect((await run()).error, isNull);
    expectInstalled();
  });

  test('fichier abîmé : refusé, jamais installé', () async {
    release.corrupt = 'ocr.json';
    final d = await run();
    expect(d.error, contains('ocr.json'));
    expect(File('${dir.path}/models/ocr.json').existsSync(), isFalse);
    expect(d.pending!.map((f) => f.name), contains('ocr.json'));
  });

  test('hors ligne : message clair, puis reprise', () async {
    final d = downloader();
    release.offline = true;
    await d.check();
    expect(d.pending, isNull);
    expect(d.error, contains('connexion'));

    release.offline = false;
    await d.check();
    release.offline = true;
    await d.download();
    expect(d.error, contains('Reprendre'));

    release.offline = false;
    await d.download();
    expect(d.error, isNull);
    expectInstalled();
  });

  test('pause : ce qui est reçu est gardé', () async {
    final d = downloader();
    await d.check();
    void pause() {
      if (d.done > 0) d.cancel();
    }

    d.addListener(pause);
    await d.download();
    expect(d.downloading, isFalse);
    expect(d.error, isNull);
    expect(d.pending, isNotEmpty);
    d.removeListener(pause);
    await d.download();
    expectInstalled();
  });

  test('mise à jour : seul le fichier changé est retéléchargé', () async {
    await run();
    // Même taille : seule l'empreinte change.
    release.files['dict.sqlite'] = release.files['dict.sqlite']!.reversed.toList();
    release.requests.clear();
    expect((await run()).error, isNull);
    expect(release.requests, ['dict.sqlite']);
    expectInstalled();
  });

  test('fichiers copiés par câble USB : reconnus à leur empreinte', () async {
    Directory('${dir.path}/models').createSync();
    release.files.forEach((name, bytes) => File('${dir.path}/models/$name').writeAsBytesSync(bytes));
    final d = downloader();
    await d.check();
    expect(d.pending, isEmpty);
  });

  test('manifeste inattendu : refusé', () {
    for (final body in ['pas du JSON', '{"files": []}', '{"files": [{"name": "../x", "size": 1, "sha256": "00"}]}']) {
      expect(() => ModelManifest.parse(body), throwsA(isA<DownloadException>()));
    }
  });
}
