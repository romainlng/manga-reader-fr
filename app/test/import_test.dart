// Import de fichiers : formats reconnus, ordre des pages, titre deviné.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/import/formats.dart';
import 'package:kana_app/import/importer.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/import_flow.dart' show groupInFolders;

// Petites « images » : seuls les premiers octets comptent pour la détection.
final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 9]);

Uint8List zipOf(Map<String, List<int>> files) {
  final a = Archive();
  for (final e in files.entries) {
    // Comme dans un vrai EPUB, « mimetype » est stocké sans compression.
    final f = ArchiveFile.bytes(e.key, e.value);
    if (e.key == 'mimetype') f.compression = CompressionType.none;
    a.addFile(f);
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

Uint8List epub({String? encryption, bool textOnly = false}) => zipOf({
  'mimetype': utf8.encode('application/epub+zip'),
  'META-INF/container.xml': utf8.encode(
    '<container><rootfiles><rootfile full-path="OEBPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
  ),
  if (encryption != null) 'META-INF/encryption.xml': utf8.encode(encryption),
  'OEBPS/book.opf': utf8.encode('''
<package><manifest>
  <item id="p1" href="text/p-001.xhtml" media-type="application/xhtml+xml"/>
  <item id="p2" href="text/p-002.xhtml" media-type="application/xhtml+xml"/>
  <item id="cover" href="image/cover.jpg" media-type="image/jpeg"/>
</manifest><spine page-progression-direction="rtl">
  <itemref idref="cover"/><itemref idref="p2"/><itemref idref="p1"/>
</spine></package>'''),
  'OEBPS/text/p-001.xhtml': utf8.encode(
    textOnly ? '<p>texte</p>' : '<svg><image width="1" height="1" xlink:href="../image/z.png"/></svg>',
  ),
  'OEBPS/text/p-002.xhtml': utf8.encode(textOnly ? '<p>texte</p>' : '<img src="../image/a.jpg" alt=""/>'),
  'OEBPS/image/cover.jpg': jpg,
  'OEBPS/image/a.jpg': jpg,
  'OEBPS/image/z.png': png,
});

void main() {
  group('detectKind', () {
    test('par le contenu, même sans extension', () {
      expect(detectKind('x', Uint8List.fromList(utf8.encode('%PDF-1.7'))), ImportKind.pdf);
      expect(detectKind('x', jpg), ImportKind.image);
      expect(detectKind('x', png), ImportKind.image);
      expect(detectKind('tome.cbz', zipOf({'1.jpg': jpg})), ImportKind.zip);
      expect(detectKind('livre', epub()), ImportKind.epub);
    });

    test('Kindle, RAR et 7z sont refusés avec une explication', () {
      expect(() => detectKind('a.azw3', Uint8List(0)), throwsA(isA<ImportException>()));
      expect(
        () => detectKind('a.cbr', Uint8List.fromList(utf8.encode('Rar!'))),
        throwsA(predicate((e) => e.toString().contains('RAR'))),
      );
      expect(() => detectKind('a.cb7', Uint8List(0)), throwsA(isA<ImportException>()));
      expect(
        () => detectKind('notes.txt', Uint8List.fromList(utf8.encode('bonjour'))),
        throwsA(isA<ImportException>()),
      );
    });
  });

  test('ordre naturel : 2 avant 10', () {
    final names = ['p10.jpg', 'p2.jpg', 'p1.jpg', 'P3.jpg'];
    expect(names..sort(naturalCompare), ['p1.jpg', 'p2.jpg', 'P3.jpg', 'p10.jpg']);
  });

  test('CBZ : images seulement, dans l’ordre, sans les fichiers cachés', () {
    final a = ZipDecoder().decodeBytes(
      zipOf({
        'tome/010.jpg': jpg,
        'tome/002.png': png,
        'tome/info.txt': [1],
        '__MACOSX/tome/._002.png': [0],
        'tome/.thumb.jpg': jpg,
      }),
    );
    expect(archivePages(a).map((f) => f.name), ['tome/002.png', 'tome/010.jpg']);
    expect(
      () => archivePages(
        ZipDecoder().decodeBytes(
          zipOf({
            'a.txt': [1],
          }),
        ),
      ),
      throwsA(isA<ImportException>()),
    );
  });

  group('EPUB', () {
    test('suit la spine du livre, pas les noms (img et image SVG)', () {
      final pages = epubPages(ZipDecoder().decodeBytes(epub()));
      expect(pages.map((f) => f.name), ['OEBPS/image/cover.jpg', 'OEBPS/image/a.jpg', 'OEBPS/image/z.png']);
    });

    test('un EPUB protégé est refusé, des polices obfusquées non', () {
      const drm = '<encryption><EncryptedData><CipherReference URI="OEBPS/image/a.jpg"/></EncryptedData></encryption>';
      const fonts = '<encryption><EncryptedData><CipherReference URI="OEBPS/font/a.otf"/></EncryptedData></encryption>';
      expect(
        () => epubPages(ZipDecoder().decodeBytes(epub(encryption: drm))),
        throwsA(predicate((e) => e.toString().contains('DRM'))),
      );
      expect(epubPages(ZipDecoder().decodeBytes(epub(encryption: fonts))), hasLength(3));
    });

    test('un livre de texte n’est pas un manga', () {
      // Seule la couverture est une image : c'est un roman.
      final pages = epubPages(ZipDecoder().decodeBytes(epub(textOnly: true)));
      expect(pages, hasLength(1));
    });
  });

  group('guessTitle', () {
    final cases = {
      'ワンピース 第3巻.cbz': ('ワンピース', 3),
      'ワンピース　１０巻.pdf': ('ワンピース', 10),
      '[尾田栄一郎] ONE PIECE 03.pdf': ('ONE PIECE', 3),
      'Frieren T02.epub': ('Frieren', 2),
      'Frieren_vol.5.cbz': ('Frieren', 5),
      'よつばと！ (12).zip': ('よつばと！', 12),
      'ブラックジャックによろしく.pdf': ('ブラックジャックによろしく', 1),
      'IMG_20261223_101500.jpg': ('Sans titre', 1),
    };
    for (final e in cases.entries) {
      test(e.key, () {
        final g = guessTitle(e.key);
        expect((g.title, g.volume), e.value);
      });
    }
  });

  group('importFile', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('yonde-import'));
    tearDown(() => dir.deleteSync(recursive: true));

    Future<List<String>> run(String name, List<int> bytes) async {
      final f = File('${dir.path}/$name')..writeAsBytesSync(bytes);
      final got = <String>[];
      final progress = <int>[];
      final n = await importFile(
        f.path,
        name,
        onPage: (b, ext) async => got.add('$ext:${b.length}'),
        onProgress: (done, total) => progress.add(done),
      );
      expect(n, got.length);
      expect(progress, [for (var i = 1; i <= n; i++) i]);
      return got;
    }

    test('CBZ', () async {
      expect(await run('t.cbz', zipOf({'2.png': png, '1.jpg': jpg})), ['jpg:${jpg.length}', 'png:${png.length}']);
    });

    test('EPUB', () async {
      expect(await run('t.epub', epub()), ['jpg:${jpg.length}', 'jpg:${jpg.length}', 'png:${png.length}']);
    });

    test('TAR', () async {
      final a = Archive()..addFile(ArchiveFile.bytes('01.jpg', jpg));
      expect(await run('t.cbt', TarEncoder().encode(a)), ['jpg:${jpg.length}']);
    });

    test('image seule', () async {
      expect(await run('page.png', png), ['png:${png.length}']);
    });

    test('ZIP qui contient des PDF : un livre par PDF, noms gardés ou repris', () async {
      final pdf = utf8.encode('%PDF-1.4 rien');
      final zip = File('${dir.path}/ブラックジャックによろしく.zip')
        ..writeAsBytesSync(
          zipOf({
            'BJ_02.pdf': pdf,
            'BJ_01.pdf': pdf,
            '__MACOSX/._BJ_01.pdf': pdf,
            'lisez-moi.txt': [1],
          }),
        );
      final out = (await unpackBooks(zip.path, 'ブラックジャックによろしく.zip', dir))!;
      expect(out.map((b) => b.name), ['BJ_01.pdf', 'BJ_02.pdf']);
      for (final b in out) {
        expect(File(b.path).readAsBytesSync(), pdf);
        expect(detectKind(b.name, File(b.path).readAsBytesSync()), ImportKind.pdf);
      }
      // Un CBZ normal (avec images) et un EPUB ne sont pas « dépaquetés ».
      final cbz = File('${dir.path}/t.cbz')..writeAsBytesSync(zipOf({'1.jpg': jpg, 'x.pdf': pdf}));
      expect(await unpackBooks(cbz.path, 't.cbz', dir), isNull);
      final ep = File('${dir.path}/t.epub')..writeAsBytesSync(epub());
      expect(await unpackBooks(ep.path, 't.epub', dir), isNull);
    });

    test('plusieurs images : ordre naturel', () async {
      final files = [
        for (final (name, bytes) in [('p10.jpg', jpg), ('p2.png', png)])
          (path: (File('${dir.path}/$name')..writeAsBytesSync(bytes)).path, name: name),
      ];
      final got = <String>[];
      await importImages(files, onPage: (b, ext) async => got.add(ext));
      expect(got, ['png', 'jpg']);
    });
  });

  test('nom d’un livre sorti d’un ZIP : Shift-JIS mal lu → nom de l’archive', () {
    expect(innerBookName('vol/BJ_03.pdf', 'bj.zip', 0, 1), 'BJ_03.pdf');
    expect(innerBookName('\u0083u\u0083\u008c.pdf', 'ブラックジャックによろしく 1.zip', 0, 1), 'ブラックジャックによろしく 1.pdf');
    expect(innerBookName('001.pdf', 'Tome.zip', 1, 3), 'Tome 2.pdf');
  });

  test('PDF : pixels BGRA → JPEG', () {
    // 2 × 1 pixels : rouge puis bleu, en BGRA.
    final jpeg = encodeBgraJpeg(2, 1, Uint8List.fromList([0, 0, 255, 255, 255, 0, 0, 255]));
    expect(jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
  });

  test('les tomes d’un même titre se rangent dans un dossier', () {
    final lib = Library();
    final now = DateTime.utc(2026, 12, 23);
    final t1 = lib.add('Frieren', volume: 1, now: now);
    final t2 = lib.add('Frieren', volume: 2, now: now);
    final other = lib.add('Dandadan', now: now);
    groupInFolders(lib, [t1, t2, other]);
    expect(lib.folders.single.name, 'Frieren');
    expect([t1.folderId, t2.folderId, other.folderId], [lib.folders.single.id, lib.folders.single.id, null]);
    // Un 3e tome importé plus tard rejoint le dossier existant.
    final t3 = lib.add('frieren', volume: 3, now: now);
    groupInFolders(lib, [t3]);
    expect(t3.folderId, lib.folders.single.id);
  });
}
