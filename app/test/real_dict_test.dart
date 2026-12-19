// Découpage du téléphone sur le VRAI dictionnaire, pour le comparer à Sudachi.
//
// Sauté tant que les fichiers n'existent pas (en CI, ou avant l'export). Sur
// le PC, depuis la racine du dépôt :
//   python scripts/compare_segment.py ref        (Sudachi -> segment_ref.json)
//   cd app ; flutter test test/real_dict_test.dart ; cd ..
//   python scripts/compare_segment.py score      (-> data/mobile/segment.md)

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/segmenter.dart';
import 'package:kana_app/local/sqlite_dict.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final dict = File('../data/mobile/dict.sqlite');
  final ref = File('../data/mobile/segment_ref.json');
  final ready = dict.existsSync() && ref.existsSync();

  test('découpe les phrases de segment_ref.json avec dict.sqlite', () async {
    // SQLite du PC (paquet sqlite3) au lieu de celui d'Android.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final segmenter = Segmenter(await SqliteDict.open(dict.absolute.path));
    final out = <Map<String, dynamic>>[];
    for (final item in jsonDecode(ref.readAsStringSync()) as List) {
      final text = (item as Map<String, dynamic>)['text'] as String;
      final reading = await segmenter.analyze(text);
      out.add({
        'text': text,
        'ms': reading.timingsMs['segment'],
        'words': [
          for (final w in reading.words)
            {'surface': w.surface, 'base': w.base, 'found': w.entries.isNotEmpty},
        ],
      });
    }
    File('../data/mobile/segment_app.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
  }, skip: ready ? false : 'data/mobile/dict.sqlite ou segment_ref.json absent');
}
