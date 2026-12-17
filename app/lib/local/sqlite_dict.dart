// Le dictionnaire JMdict + Jibiki (dict.sqlite, le même fichier que sur le
// PC) lu sur le téléphone avec sqflite (licence BSD-2).

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'segmenter.dart';

class SqliteDict implements DictStore {
  SqliteDict._(this._db);

  final Database _db;
  final Map<int, StoredEntry> _cache = {}; // entrées déjà lues

  static Future<SqliteDict> open(String path) async =>
      SqliteDict._(await openDatabase(path, readOnly: true, singleInstance: true));

  @override
  Future<Map<String, List<StoredEntry>>> lookupForms(Set<String> forms) async {
    final result = <String, List<StoredEntry>>{};
    final list = forms.toList();
    // SQLite limite le nombre de « ? » par requête : on découpe par 500.
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final rows = await _db.rawQuery(
        'SELECT f.text, e.id, e.kanji, e.kana, e.common FROM form f '
        'JOIN entry e ON e.id = f.entry_id '
        'WHERE f.text IN (${List.filled(chunk.length, '?').join(',')}) ORDER BY e.id',
        chunk,
      );
      final ids = {for (final r in rows) r['id'] as int}..removeAll(_cache.keys);
      final senses = await _senses(ids);
      for (final r in rows) {
        final id = r['id'] as int;
        final entry = _cache[id] ??= StoredEntry(
          id: id,
          kanji: List<String>.from(jsonDecode(r['kanji'] as String) as List),
          kana: List<String>.from(jsonDecode(r['kana'] as String) as List),
          common: (r['common'] as int) != 0,
          senses: senses[id] ?? const [],
        );
        final bucket = result.putIfAbsent(r['text'] as String, () => []);
        if (!bucket.any((e) => e.id == id)) bucket.add(entry);
      }
    }
    return result;
  }

  Future<Map<int, List<StoredSense>>> _senses(Set<int> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await _db.rawQuery(
      'SELECT entry_id, lang, pos, glosses, source FROM sense '
      'WHERE entry_id IN (${ids.join(',')}) ORDER BY entry_id, position',
    );
    final out = <int, List<StoredSense>>{};
    for (final r in rows) {
      out.putIfAbsent(r['entry_id'] as int, () => []).add(StoredSense(
            lang: r['lang'] as String,
            pos: List<String>.from(jsonDecode(r['pos'] as String) as List),
            glosses: List<String>.from(jsonDecode(r['glosses'] as String) as List),
            source: r['source'] as String,
          ));
    }
    return out;
  }
}
