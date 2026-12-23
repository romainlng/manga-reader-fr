// Le titre japonais des couvertures : ordre de préférence, repli, numéros.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/japanese_titles.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/ui/book.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('titre saisi, puis titre déjà en japonais, puis liste, puis rien', () {
    expect(japaneseTitle(Manga(id: 1, title: 'One Piece', titleJa: ' 海賊 ')), '海賊');
    expect(japaneseTitle(Manga(id: 1, title: 'ワンピース')), 'ワンピース');
    expect(japaneseTitle(Manga(id: 1, title: 'L’Attaque des Titans')), '進撃の巨人');
    expect(japaneseTitle(Manga(id: 1, title: 'the promised  neverland')), '約束のネバーランド');
    expect(japaneseTitle(Manga(id: 1, title: 'Haikyū!!')), 'ハイキュー!!');
    expect(japaneseTitle(Manga(id: 1, title: 'Le chat du marché')), isNull);
  });

  test('tome et dossier se prêtent leur titre', () {
    final folder = MangaFolder(id: 1, name: 'Mon manga', nameJa: '漫画');
    expect(japaneseTitle(Manga(id: 1, title: 'x'), folder: folder), '漫画');
    expect(folderJapaneseTitle(MangaFolder(id: 2, name: 'x'), [Manga(id: 1, title: 'y', titleJa: '猫')]), '猫');
    expect(folderJapaneseTitle(MangaFolder(id: 2, name: 'x'), []), isNull);
  });

  test('numéros en kanji', () {
    expect([1, 10, 11, 20, 42, 100, 104, 215].map(kanjiNumber), ['一', '十', '十一', '二十', '四十二', '百', '百四', '二百十五']);
    expect(kanjiNumber(0), '0');
    expect(volumeInJapanese(3), '第三巻');
  });

  test('le titre japonais est enregistré, et absent des anciennes sauvegardes', () {
    final lib = Library([Manga(id: 1, title: 'a', titleJa: '猫')], [MangaFolder(id: 1, name: 'b', nameJa: '犬')]);
    final back = Library.fromJson(jsonDecode(jsonEncode(lib.toJson())) as Map<String, dynamic>);
    expect(back.mangas.single.titleJa, '猫');
    expect(back.folders.single.nameJa, '犬');
    expect(Manga.fromJson({'id': 1, 'title': 'a', 'pages': <String>[]}).titleJa, isNull);
  });

  test('la perspective amène chaque coin de la couverture à sa place', () {
    const q = (Offset(1, 12), Offset(80, 1), Offset(80, 150), Offset(1, 139));
    final m = quadTransform(const Size(79, 149), q);
    for (final (from, to) in [
      (Offset.zero, q.$1),
      (const Offset(79, 0), q.$2),
      (const Offset(79, 149), q.$3),
      (const Offset(0, 149), q.$4),
    ]) {
      expect((MatrixUtils.transformPoint(m, from) - to).distance, lessThan(1e-3));
    }
  });
}
