// Copie des pages photographiées ou importées dans le dossier privé de
// l'appli (supprimé avec l'appli, invisible des autres applis).

import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Écrit une page et renvoie son chemin : `<dossier appli>/mangas/<id>/<horodatage>.jpg`.
Future<String> savePage(int mangaId, Uint8List bytes) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/mangas/$mangaId');
  await dir.create(recursive: true);
  final file = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Supprime toutes les pages d'un manga.
Future<void> deletePages(int mangaId) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/mangas/$mangaId');
  if (await dir.exists()) await dir.delete(recursive: true);
}
