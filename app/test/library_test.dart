// La bibliothèque : ajout, tri, reprise, JSON.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/manga_actions.dart' show sameTitle;

void main() {
  test('add donne des id croissants et un titre par défaut', () {
    final lib = Library();
    final a = lib.add('  One Piece ', volume: 3, now: DateTime.utc(2026, 12, 1));
    final b = lib.add('', now: DateTime.utc(2026, 12, 2));
    expect([a.id, b.id], [1, 2]);
    expect(a.title, 'One Piece');
    expect(b.title, 'Sans titre');
  });

  test('current : le dernier manga ouvert qui a des pages', () {
    final lib = Library();
    final a = lib.add('A', now: DateTime.utc(2026, 12, 1))..pages.add('a.jpg');
    lib.add('B', now: DateTime.utc(2026, 12, 5)); // plus récent mais vide
    expect(lib.recent.first.title, 'B');
    expect(lib.current, same(a));
    expect(lib.pageCount, 1);
  });

  test('dossiers : tomes triés, étagère, suppression sans perdre les tomes', () {
    final lib = Library();
    final t2 = lib.add('One Piece', volume: 2, now: DateTime.utc(2026, 12, 1));
    final t1 = lib.add('One Piece', volume: 1, now: DateTime.utc(2026, 12, 9));
    final other = lib.add('Yotsuba', now: DateTime.utc(2026, 12, 5));
    final f = lib.addFolder(' One Piece ');
    final empty = lib.addFolder('');
    expect([f.name, empty.name], ['One Piece', 'Sans nom']);
    t1.folderId = t2.folderId = f.id;
    expect(lib.inFolder(f.id), [t1, t2]);
    // Le dossier prend la date de son tome le plus récent (t1, 9 déc).
    expect(lib.shelf, [f, other, empty]);
    f.cover = '/covers/1.jpg';
    t1.cover = '/covers/2.jpg';

    final back = Library.fromJson(jsonDecode(jsonEncode(lib.toJson())) as Map<String, dynamic>);
    expect(back.folders.map((x) => x.name), ['One Piece', 'Sans nom']);
    expect(back.folders.first.cover, '/covers/1.jpg');
    expect(back.inFolder(f.id).map((m) => m.volume), [1, 2]);
    expect(back.byId(t1.id)!.cover, '/covers/2.jpg');

    lib.removeFolder(f.id);
    expect(lib.mangas.length, 3);
    expect(t1.folderId, isNull);
  });

  test('bibliothèque enregistrée avant les dossiers : se lit toujours', () {
    final lib = Library.fromJson({
      'mangas': [
        {'id': 1, 'title': 'A', 'volume': 1, 'pages': <String>[], 'lastPage': 0, 'openedAt': '2026-12-01T00:00:00Z'},
      ],
    });
    expect(lib.folders, isEmpty);
    expect(lib.shelf.single, lib.mangas.single);
  });

  test('sameTitle : même manga malgré la casse et le numéro de tome', () {
    for (final t in ['one piece', 'One Piece 3', 'One  Piece T3', 'One Piece, tome 12', 'One Piece vol. 2']) {
      expect(sameTitle('One Piece', t), isTrue, reason: t);
    }
    expect(sameTitle('One Piece', 'One Punch Man'), isFalse);
  });

  test('progress et aller-retour JSON', () {
    final lib = Library();
    final m = lib.add('A', now: DateTime.utc(2026, 12, 1))
      ..pages.addAll(['1.jpg', '2.jpg', '3.jpg', '4.jpg'])
      ..lastPage = 1;
    expect(m.progress, 0.5);
    final back = Library.fromJson(jsonDecode(jsonEncode(lib.toJson())) as Map<String, dynamic>);
    final m2 = back.byId(1)!;
    expect(m2.pages, m.pages);
    expect(m2.lastPage, 1);
    expect(m2.openedAt, m.openedAt);
    back.remove(1);
    expect(back.mangas, isEmpty);
  });
}
