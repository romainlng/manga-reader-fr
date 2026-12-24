// Copie des pages et des couvertures photographiées ou importées dans le dossier privé de
// l'appli (supprimé avec l'appli, invisible des autres applis).

import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

int _pageCounter = 0;

/// Écrit une page et renvoie son chemin :
/// `<dossier appli>/mangas/<id>/<horodatage>-<compteur>.<extension>`.
/// L'extension suit le format de l'image (jpg, png, webp…) : les pages
/// importées d'un CBZ ou d'un EPUB gardent leurs octets d'origine.
Future<String> savePage(int mangaId, Uint8List bytes, {String extension = 'jpg'}) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/mangas/$mangaId');
  await dir.create(recursive: true);
  // Le compteur évite deux noms égaux quand un import écrit plusieurs pages
  // dans la même microseconde.
  final file = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}-${_pageCounter++}.$extension');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Supprime une page.
Future<void> deletePage(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}

/// Supprime toutes les pages d'un manga.
Future<void> deletePages(int mangaId) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/mangas/$mangaId');
  if (await dir.exists()) await dir.delete(recursive: true);
}

/// Écrit une photo de couverture (manga ou dossier) et renvoie son chemin.
/// Un nouveau nom à chaque fois : Flutter garde les images en mémoire par
/// chemin, il montrerait sinon l'ancienne photo.
Future<String> saveCover(Uint8List bytes) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/covers');
  await dir.create(recursive: true);
  final file = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Supprime une photo de couverture remplacée ou devenue inutile.
Future<void> deleteCover(String? path) async {
  if (path == null) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}
