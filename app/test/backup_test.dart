import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/backup.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/screens/backup_tiles.dart';
import 'package:kana_app/storage.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.utc(2026, 12, 22, 19);

/// Un téléphone qui a servi : une rangée de kana, un manga, des réglages.
Future<void> _usedPhone() async {
  SharedPreferences.setMockInitialValues({
    'pseudo': 'Mike',
    'sfx_volume': 1.0,
    'furigana': false,
    'open_sections': ['hiragana', 'palier 1'],
    'server_key': 'secret',
    'grammar_v1': '[1,2]',
  });
  final deck = Deck()..maybeIntroduceNewRow(_now);
  await saveDeck(deck);
  await saveLibrary(Library()..add('Yotsuba', now: _now));
}

void main() {
  test('aller-retour vers un téléphone neuf', () async {
    await _usedPhone();
    final cards = (await loadDeck()).cards.length;
    expect(cards, greaterThan(0));
    final text = await exportBackup(_now);
    expect(text, isNot(contains('secret')));
    expect(text, isNot(contains('Yotsuba')));

    // L'autre téléphone a déjà un manga et un réglage absent du fichier.
    SharedPreferences.setMockInitialValues({'server_key': 'à moi', 'avatar': 'chat'});
    await saveLibrary(Library()..add('One Piece', now: _now));
    final backup = readBackup(text);
    expect(backup.savedAt, _now);
    await restoreBackup(backup);

    expect((await loadDeck()).cards.length, cards);
    expect((await loadGrammar()).toJson(), [1, 2]);
    final prefs = await AppPrefs.load();
    expect((prefs.pseudo, prefs.sfxVolume, prefs.furigana, prefs.avatar), ('Mike', 1.0, false, ''));
    expect(prefs.openSections, {'hiragana', 'palier 1'});
    expect((await loadLibrary()).mangas.single.title, 'One Piece');
    expect((await SharedPreferences.getInstance()).getString('server_key'), 'à moi');
  });

  test('un mauvais fichier est refusé avant de toucher à quoi que ce soit', () async {
    String file(Object? values, {Object? app = 'yonde', Object? format = 1}) =>
        jsonEncode({'app': app, 'format': format, 'savedAt': _now.toIso8601String(), 'values': values});
    for (final bad in [
      '',
      'bonjour',
      '[]',
      file({}, app: 'autre'),
      file(null),
      file({'deck_v1': '{}'}),
      file({'deck_v1': 3}),
      file({'vocab_v1': 'abîmé'}),
      file({'open_sections': [1]}),
    ]) {
      expect(() => readBackup(bad), throwsA(isA<BackupException>()), reason: bad);
    }
    expect(
      () => readBackup(file({}, format: 2)),
      throwsA(isA<BackupException>().having((e) => e.message, 'message', contains('plus récente'))),
    );
  });

  test('un réglage du mauvais type : tout revient comme avant', () async {
    await _usedPhone();
    final before = await exportBackup(_now);
    final backup = readBackup(
      jsonEncode({
        'app': 'yonde',
        'format': 1,
        'savedAt': _now.toIso8601String(),
        'values': {'furigana': 'oui', 'pseudo': 'Autre'},
      }),
    );
    await expectLater(restoreBackup(backup), throwsA(isA<BackupException>()));
    expect(await exportBackup(_now), before);
  });

  test('le nom du fichier porte la date', () {
    expect(backupFileName(DateTime(2027, 1, 5)), 'yonde-2027-01-05.json');
  });

  group('Réglages', () {
    late _FakePicker picker;
    var reloads = 0;

    Future<void> open(WidgetTester tester) async {
      await _usedPhone();
      FilePickerPlatform.instance = picker = _FakePicker();
      reloads = 0;
      final data = AppData(
        deck: Deck(),
        vocab: VocabDeck(),
        library: Library(),
        prefs: AppPrefs(),
        reload: () async => reloads++,
      );
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: BackupTiles(data: data))));
    }

    testWidgets('enregistrer, puis reprendre après confirmation', (tester) async {
      await open(tester);
      await tester.tap(find.text('Enregistrer ma progression'));
      await tester.pumpAndSettle();
      expect(readBackup(utf8.decode(picker.bytes!)).words, 0);
      expect(find.textContaining('Progression enregistrée'), findsOneWidget);

      await (await SharedPreferences.getInstance()).setString('pseudo', 'Autre');
      await tester.tap(find.text('Reprendre une sauvegarde'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect((reloads, (await AppPrefs.load()).pseudo), (0, 'Autre'));

      await tester.tap(find.text('Reprendre une sauvegarde'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remplacer'));
      await tester.pumpAndSettle();
      expect((reloads, (await AppPrefs.load()).pseudo), (1, 'Mike'));
    });

    testWidgets('un autre fichier : un message, rien ne change', (tester) async {
      await open(tester);
      picker.bytes = Uint8List.fromList([0xff, 0xd8, 0xff]); // une photo
      await tester.tap(find.text('Reprendre une sauvegarde'));
      await tester.pumpAndSettle();
      expect(find.textContaining('n’est pas une sauvegarde'), findsOneWidget);
      expect(reloads, 0);
    });
  });
}

/// Le sélecteur d'Android, remplacé par une case mémoire.
class _FakePicker extends FilePickerPlatform {
  Uint8List? bytes;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.bytes = bytes;
    return Uri.parse('content://$fileName');
  }

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _MemoryFile(bytes!);
}

final class _MemoryFile extends PlatformFile {
  _MemoryFile(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'yonde.json';

  @override
  Uri get uri => Uri.parse('content://yonde.json');

  @override
  int lengthSync() => bytes.length;

  @override
  Future<int> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
