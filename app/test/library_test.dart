// La bibliothèque : ajout, tri, reprise, JSON.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/library.dart';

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
