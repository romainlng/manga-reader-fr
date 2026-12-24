// Ce qu'on sait faire d'un fichier de manga : le reconnaître, en tirer les
// pages dans l'ordre de lecture, et deviner le titre et le tome d'après son
// nom. Dart pur (aucun appel à Flutter) : testé par test/import_test.dart.
//
// Formats lus :
//  - PDF (rendu page par page par importer.dart) ;
//  - CBZ, ZIP : une archive d'images, l'ordre est celui des noms ;
//  - CBT, TAR : pareil, en archive tar ;
//  - EPUB à pages images (les mangas des boutiques sans DRM) : l'ordre est
//    celui de la « spine » du livre, pas celui des noms ;
//  - images seules (JPEG, PNG, WebP, GIF, BMP).
// Refusés avec une explication : les fichiers protégés (Kindle, EPUB chiffré)
// et les formats qu'on ne sait pas encore ouvrir (CBR/RAR, CB7/7z).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

enum ImportKind { pdf, zip, tar, epub, image }

/// Un fichier qu'on ne peut pas importer, avec la raison en français.
class ImportException implements Exception {
  const ImportException(this.message);
  final String message;
  @override
  String toString() => message;
}

const imageExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'};

/// Extensions proposées dans le sélecteur de fichiers.
const pickerExtensions = ['pdf', 'cbz', 'zip', 'cbt', 'tar', 'epub', ...imageExtensions];

String extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
}

/// Reconnaît le format d'après les premiers octets (plus sûr que le nom : un
/// fichier partagé par une autre appli arrive parfois sans extension), puis
/// d'après le nom.
ImportKind detectKind(String name, Uint8List head) {
  final ext = extensionOf(name);
  bool starts(List<int> magic) =>
      head.length >= magic.length && [for (var i = 0; i < magic.length; i++) head[i]].join(',') == magic.join(',');

  // Formats protégés ou non pris en charge : on le dit tout de suite.
  if (const {'azw', 'azw3', 'azw4', 'kfx', 'mobi', 'prc', 'kcr'}.contains(ext) ||
      (head.length >= 68 && ascii.decode(head.sublist(60, 68), allowInvalid: true) == 'BOOKMOBI')) {
    throw const ImportException(
      'Ce fichier vient de Kindle : il est protégé et ne se lit que dans l’appli Kindle. '
      'Yonde ne contourne aucune protection.',
    );
  }
  if (starts([0x52, 0x61, 0x72, 0x21]) || const {'cbr', 'rar'}.contains(ext)) {
    throw const ImportException(
      'Les archives RAR (.cbr) ne sont pas encore prises en charge. '
      'Convertis-la en .cbz (ZIP) sur un ordinateur, ou importe les images.',
    );
  }
  if (starts([0x37, 0x7A, 0xBC, 0xAF]) || const {'cb7', '7z'}.contains(ext)) {
    throw const ImportException('Les archives 7z (.cb7) ne sont pas encore prises en charge. Convertis-la en .cbz.');
  }

  if (starts([0x25, 0x50, 0x44, 0x46])) return ImportKind.pdf; // %PDF
  if (starts([0x50, 0x4B, 0x03, 0x04]) || starts([0x50, 0x4B, 0x05, 0x06])) {
    // Un EPUB est un ZIP dont le premier fichier est « mimetype ».
    final s = latin1.decode(head.length > 80 ? head.sublist(0, 80) : head);
    return s.contains('application/epub+zip') || ext == 'epub' ? ImportKind.epub : ImportKind.zip;
  }
  if (starts([0xFF, 0xD8, 0xFF]) ||
      starts([0x89, 0x50, 0x4E, 0x47]) ||
      starts([0x47, 0x49, 0x46, 0x38]) ||
      starts([0x42, 0x4D]) ||
      (starts([0x52, 0x49, 0x46, 0x46]) && head.length >= 12 && ascii.decode(head.sublist(8, 12)) == 'WEBP')) {
    return ImportKind.image;
  }
  if (head.length >= 262 && ascii.decode(head.sublist(257, 262), allowInvalid: true) == 'ustar') return ImportKind.tar;

  switch (ext) {
    case 'pdf':
      return ImportKind.pdf;
    case 'cbz' || 'zip':
      return ImportKind.zip;
    case 'epub':
      return ImportKind.epub;
    case 'cbt' || 'tar':
      return ImportKind.tar;
  }
  if (imageExtensions.contains(ext)) return ImportKind.image;
  throw ImportException('Format inconnu (« $name »). Yonde lit les PDF, CBZ, ZIP, EPUB et les images.');
}

// ------------------------------------------------------------ ordre naturel

final _chunk = RegExp(r'\d+|\D+');

/// Compare « page2.jpg » et « page10.jpg » comme un humain : 2 avant 10.
int naturalCompare(String a, String b) {
  final ca = _chunk.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final cb = _chunk.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < ca.length && i < cb.length; i++) {
    final x = ca[i], y = cb[i];
    final nx = int.tryParse(x), ny = int.tryParse(y);
    final c = nx != null && ny != null ? (nx != ny ? nx.compareTo(ny) : x.length.compareTo(y.length)) : x.compareTo(y);
    if (c != 0) return c;
  }
  return ca.length.compareTo(cb.length);
}

// ------------------------------------------------------------- archives

/// Un nom de fichier d'archive qui est une vraie page : image, hors des
/// dossiers cachés et des miniatures ajoutées par macOS ou Windows.
bool isPageEntry(String path) {
  final parts = path.split('/');
  if (parts.any((p) => p.startsWith('.') || p == '__MACOSX')) return false;
  final name = parts.last.toLowerCase();
  if (name == 'thumbs.db') return false;
  return imageExtensions.contains(extensionOf(name));
}

/// Extensions des livres qu'un ZIP peut contenir à la place des images
/// (des sites gratuits mettent un PDF par tome dans un ZIP).
const bookExtensions = {'pdf', 'cbz', 'zip', 'epub', 'cbt', 'tar'};

/// Les livres rangés dans une archive sans images (PDF, CBZ, EPUB…), dans
/// l'ordre naturel. Vide si l'archive contient des pages ou aucun livre.
List<ArchiveFile> innerBooks(Archive archive) {
  bool visible(String path) => !path.split('/').any((p) => p.startsWith('.') || p == '__MACOSX');
  if (archive.files.any((f) => f.isFile && isPageEntry(f.name))) return const [];
  return [
    for (final f in archive.files)
      if (f.isFile && visible(f.name) && bookExtensions.contains(extensionOf(f.name.split('/').last))) f,
  ]..sort((a, b) => naturalCompare(a.name, b.name));
}

/// Le nom à donner à un livre sorti d'une archive. Les ZIP japonais codent
/// souvent les noms en Shift-JIS, que le décodeur lit de travers (« ¥Ö¥é »).
/// Dans ce cas, ou si le nom n'apprend rien, on garde le nom de l'archive,
/// numéroté s'il y a plusieurs livres.
String innerBookName(String entry, String archiveName, int index, int count) {
  final name = entry.split('/').last;
  final ext = extensionOf(name);
  final garbled = RegExp(r'[\u0080-\u00ff\ufffd]').hasMatch(name);
  if (!garbled && guessTitle(name).title != 'Sans titre') return name;
  final dot = archiveName.lastIndexOf('.');
  final base = dot > 0 ? archiveName.substring(0, dot) : archiveName;
  return count == 1 ? '$base.$ext' : '$base ${index + 1}.$ext';
}

/// Les pages d'une archive CBZ, ZIP ou TAR, dans l'ordre naturel des chemins.
List<ArchiveFile> archivePages(Archive archive) {
  final pages = [
    for (final f in archive.files)
      if (f.isFile && isPageEntry(f.name)) f,
  ]..sort((a, b) => naturalCompare(a.name, b.name));
  if (pages.isEmpty) throw const ImportException('Cette archive ne contient aucune image.');
  return pages;
}

// ----------------------------------------------------------------- EPUB

/// Les pages d'un EPUB, dans l'ordre de lecture du livre. Un manga en EPUB
/// est « à mise en page fixe » : chaque page XHTML montre une seule image.
List<ArchiveFile> epubPages(Archive archive) {
  ArchiveFile? find(String path) => archive.findFile(path) ?? _findIgnoringCase(archive, path);

  // Un EPUB chiffré (DRM Adobe, Readium LCP…) liste ses fichiers chiffrés dans
  // META-INF/encryption.xml. Les polices obfusquées seules n'empêchent pas
  // de lire les images.
  final encryption = find('META-INF/encryption.xml');
  if (encryption != null) {
    final xml = utf8.decode(encryption.content, allowMalformed: true);
    final targets = RegExp(r'URI="([^"]+)"').allMatches(xml).map((m) => m[1]!).toList();
    if (targets.any((t) => !RegExp(r'\.(otf|ttf|woff2?)$', caseSensitive: false).hasMatch(t))) {
      throw const ImportException(
        'Cet EPUB est protégé (DRM) : il ne se lit que dans l’appli de la boutique. '
        'Yonde ne contourne aucune protection.',
      );
    }
  }

  final container = find('META-INF/container.xml');
  final opfPath = container == null
      ? null
      : RegExp(r'full-path="([^"]+)"').firstMatch(utf8.decode(container.content, allowMalformed: true))?[1];
  final opf = opfPath == null ? null : find(opfPath);
  if (opf == null) return archivePages(archive); // EPUB mal formé : ordre des noms

  final opfDir = _dirOf(opfPath!);
  final opfXml = utf8.decode(opf.content, allowMalformed: true);

  // manifest : id → (chemin, type)
  final manifest = <String, ({String href, String type})>{};
  for (final m in RegExp(r'<(?:\w+:)?item\b[^>]*>').allMatches(opfXml)) {
    final tag = m[0]!;
    final id = _attr(tag, 'id'), href = _attr(tag, 'href');
    if (id != null && href != null) {
      manifest[id] = (href: _resolve(opfDir, Uri.decodeFull(href)), type: _attr(tag, 'media-type') ?? '');
    }
  }

  final pages = <ArchiveFile>[];
  final seen = <String>{};
  void add(String path) {
    final f = find(path);
    if (f != null && isPageEntry(f.name) && seen.add(f.name)) pages.add(f);
  }

  for (final m in RegExp(r'<(?:\w+:)?itemref\b[^>]*>').allMatches(opfXml)) {
    final item = manifest[_attr(m[0]!, 'idref')];
    if (item == null) continue;
    if (item.type.startsWith('image/')) {
      add(item.href);
      continue;
    }
    final page = find(item.href);
    if (page == null) continue;
    final html = utf8.decode(page.content, allowMalformed: true);
    // <img src="…">, ou <image xlink:href="…"> dans un SVG.
    for (final img in RegExp(r'<(?:img|image)\b[^>]*>', caseSensitive: false).allMatches(html)) {
      final src = _attr(img[0]!, 'src') ?? _attr(img[0]!, 'xlink:href') ?? _attr(img[0]!, 'href');
      if (src != null && !src.startsWith('data:')) add(_resolve(_dirOf(item.href), Uri.decodeFull(src)));
    }
  }
  if (pages.isEmpty) {
    throw const ImportException(
      'Cet EPUB ne contient pas de pages en images : c’est un livre de texte, pas un manga. '
      'Yonde n’importe que les mangas pour l’instant.',
    );
  }
  return pages;
}

String? _attr(String tag, String name) =>
    RegExp('\\s${RegExp.escape(name)}\\s*=\\s*["\']([^"\']*)["\']').firstMatch(tag)?[1];

String _dirOf(String path) {
  final i = path.lastIndexOf('/');
  return i < 0 ? '' : path.substring(0, i + 1);
}

/// « OEBPS/text/ » + « ../images/p1.jpg » → « OEBPS/images/p1.jpg ».
String _resolve(String dir, String href) {
  final clean = href.split('#').first.split('?').first;
  final out = <String>[];
  for (final part in '$dir$clean'.split('/')) {
    if (part == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else if (part.isNotEmpty && part != '.') {
      out.add(part);
    }
  }
  return out.join('/');
}

ArchiveFile? _findIgnoringCase(Archive archive, String path) {
  final lower = path.toLowerCase();
  for (final f in archive.files) {
    if (f.name.toLowerCase() == lower) return f;
  }
  return null;
}

// --------------------------------------------------------- titre et tome

/// Devine le titre et le tome d'après le nom du fichier :
/// « ワンピース 第3巻.cbz » → (ワンピース, 3) ;
/// « [尾田栄一郎] ONE PIECE 03.pdf » → (ONE PIECE, 3) ;
/// « Frieren T02.epub » → (Frieren, 2). Sans numéro : tome 1.
({String title, int volume}) guessTitle(String fileName) {
  var s = fileName;
  final dot = s.lastIndexOf('.');
  if (dot > 0 && extensionOf(s).length <= 4) s = s.substring(0, dot);
  // Chiffres pleine largeur → ASCII, séparateurs → espaces.
  s = s.replaceAllMapped(RegExp('[０-９]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xFF10 + 0x30));
  s = s.replaceAll(RegExp(r'[_　]+'), ' ');
  // Auteur, éditeur ou version entre crochets : [尾田栄一郎], (Digital), 【完】…
  s = s.replaceAll(RegExp(r'\[[^\]]*\]|【[^】]*】|\((?:digital|v\d+|\d{4})[^)]*\)', caseSensitive: false), ' ');

  int? volume;
  final patterns = [
    RegExp(r'第\s*(\d+)\s*巻'),
    RegExp(r'(\d+)\s*巻'),
    RegExp(r'\b(?:t|tome|vol|volume|v)\.?\s*(\d+)\b', caseSensitive: false),
    RegExp(r'[（(]\s*(\d+)\s*[）)]'),
    RegExp(r'(?:^|\s|-)(\d{1,3})\s*$'),
  ];
  for (final p in patterns) {
    final m = p.firstMatch(s);
    if (m != null) {
      volume = int.parse(m[1]!);
      s = s.replaceRange(m.start, m.end, ' ');
      break;
    }
  }
  // Nom donné par l'appareil photo ou la capture d'écran : pas un titre.
  if (RegExp(r'^\s*(img|image|screenshot|capture|pxl|dsc|photo|scan)\b|\d{6,}', caseSensitive: false).hasMatch(s)) {
    return (title: 'Sans titre', volume: volume ?? 1);
  }
  final title = s.replaceAll(RegExp(r'[\s\-–:]+$|^[\s\-–:]+'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return (title: title.isEmpty ? 'Sans titre' : title, volume: volume ?? 1);
}
