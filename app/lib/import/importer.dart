// Tire les pages d'un fichier (PDF, CBZ, ZIP, TAR, EPUB, images) et les
// passe une par une à [onPage], qui les enregistre. Les pages ne sont jamais
// toutes en mémoire en même temps : un tome de 200 pages tient sur un
// téléphone d'entrée de gamme.
//
// Les PDF sont rendus par PDFium (paquet pdfrx), puis compressés en JPEG dans
// un isolate pour ne pas figer l'écran.

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart' show PdfDocument, PdfPasswordException, pdfrxFlutterInitialize;

import 'formats.dart';

/// Une page tirée d'un fichier : ses octets et l'extension à lui donner.
typedef PageSink = Future<void> Function(Uint8List bytes, String extension);

/// Avancement : [done] pages sur [total] (total peut être inconnu : null).
typedef ImportProgress = void Function(int done, int? total);

/// Largeur des pages rendues depuis un PDF : assez pour l'OCR des bulles
/// (la même que pour les photos, voir manga_actions.dart).
const pdfPageWidth = 2000;

bool _pdfReady = false;

/// Lit le fichier [path] (nommé [name] par l'utilisateur) et renvoie le
/// nombre de pages trouvées. Lève [ImportException] si le fichier ne peut
/// pas être importé.
Future<int> importFile(String path, String name, {required PageSink onPage, ImportProgress? onProgress}) async {
  final file = File(path);
  final raf = await file.open();
  final head = await raf.read(300);
  await raf.close();
  final kind = detectKind(name, head);

  switch (kind) {
    case ImportKind.image:
      await onPage(await file.readAsBytes(), _imageExtension(name, head));
      onProgress?.call(1, 1);
      return 1;
    case ImportKind.pdf:
      return _importPdf(path, onPage, onProgress);
    case ImportKind.zip || ImportKind.epub || ImportKind.tar:
      final input = InputFileStream(path);
      try {
        final archive = switch (kind) {
          ImportKind.tar => TarDecoder().decodeStream(input),
          _ => ZipDecoder().decodeStream(input),
        };
        // Un EPUB reçu sans son nom (partage) peut passer pour un simple ZIP.
        final isEpub = kind == ImportKind.epub || archive.findFile('META-INF/container.xml') != null;
        final pages = isEpub ? epubPages(archive) : archivePages(archive);
        for (var i = 0; i < pages.length; i++) {
          final bytes = pages[i].readBytes();
          if (bytes != null && bytes.isNotEmpty) await onPage(bytes, _imageExtension(pages[i].name, bytes));
          pages[i].clear(); // libère la page avant de lire la suivante
          onProgress?.call(i + 1, pages.length);
        }
        return pages.length;
      } on ImportException {
        rethrow;
      } catch (e) {
        throw ImportException('Archive illisible ou abîmée ($e).');
      } finally {
        await input.close();
      }
  }
}

/// Un ZIP qui ne contient pas d'images mais des livres (un PDF par tome,
/// par exemple) : extrait chaque livre dans [tmpDir] et les renvoie, à
/// importer comme des fichiers séparés. Renvoie null pour tout autre fichier.
Future<List<({String path, String name})>?> unpackBooks(String path, String name, Directory tmpDir) async {
  final raf = await File(path).open();
  final head = await raf.read(300);
  await raf.close();
  if (detectKind(name, head) != ImportKind.zip) return null;
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(input);
    if (archive.findFile('META-INF/container.xml') != null) return null; // EPUB
    final books = innerBooks(archive);
    if (books.isEmpty) return null;
    final out = <({String path, String name})>[];
    final stamp = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < books.length; i++) {
      final copy = File('${tmpDir.path}/unzip-$stamp-$i');
      final output = OutputFileStream(copy.path);
      books[i].writeContent(output);
      await output.close();
      books[i].clear();
      out.add((path: copy.path, name: innerBookName(books[i].name, name, i, books.length)));
    }
    return out;
  } on ImportException {
    rethrow;
  } catch (e) {
    throw ImportException('Archive illisible ou abîmée ($e).');
  } finally {
    await input.close();
  }
}

/// Plusieurs images choisies d'un coup : un seul tome, pages dans l'ordre
/// naturel des noms (page2 avant page10).
Future<int> importImages(
  List<({String path, String name})> images, {
  required PageSink onPage,
  ImportProgress? onProgress,
}) async {
  final sorted = [...images]..sort((a, b) => naturalCompare(a.name, b.name));
  for (var i = 0; i < sorted.length; i++) {
    final bytes = await File(sorted[i].path).readAsBytes();
    detectKind(sorted[i].name, bytes.length > 300 ? bytes.sublist(0, 300) : bytes);
    await onPage(bytes, _imageExtension(sorted[i].name, bytes));
    onProgress?.call(i + 1, sorted.length);
  }
  return sorted.length;
}

Future<int> _importPdf(String path, PageSink onPage, ImportProgress? onProgress) async {
  if (!_pdfReady) {
    await pdfrxFlutterInitialize();
    _pdfReady = true;
  }
  final PdfDocument doc;
  try {
    doc = await PdfDocument.openFile(path);
  } on PdfPasswordException {
    throw const ImportException('Ce PDF est protégé par un mot de passe.');
  } catch (e) {
    throw ImportException('PDF illisible ($e).');
  }
  try {
    final pages = doc.pages;
    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      final scale = pdfPageWidth / page.width;
      final rendered = await page.render(
        fullWidth: page.width * scale,
        fullHeight: page.height * scale,
        backgroundColor: 0xFFFFFFFF,
      );
      if (rendered == null) continue;
      final (w, h, pixels) = (rendered.width, rendered.height, Uint8List.fromList(rendered.pixels));
      rendered.dispose();
      final jpeg = await Isolate.run(() => encodeBgraJpeg(w, h, pixels));
      await onPage(jpeg, 'jpg');
      onProgress?.call(i + 1, pages.length);
    }
    return pages.length;
  } finally {
    await doc.dispose();
  }
}

/// Pixels BGRA (sortie de PDFium) → JPEG qualité 88.
Uint8List encodeBgraJpeg(int width, int height, Uint8List bgra) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: bgra.buffer,
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  return img.encodeJpg(image, quality: 88);
}

/// Extension d'une image, d'après ses octets (sinon d'après son nom).
String _imageExtension(String name, Uint8List head) {
  if (head.length >= 3 && head[0] == 0xFF && head[1] == 0xD8) return 'jpg';
  if (head.length >= 4 && head[0] == 0x89 && head[1] == 0x50) return 'png';
  if (head.length >= 12 && head[0] == 0x52 && head[8] == 0x57) return 'webp';
  if (head.length >= 3 && head[0] == 0x47 && head[1] == 0x49) return 'gif';
  final ext = extensionOf(name);
  return imageExtensions.contains(ext) ? (ext == 'jpeg' ? 'jpg' : ext) : 'jpg';
}
