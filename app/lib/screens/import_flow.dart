// Importer des fichiers dans la bibliothèque, depuis le « + », depuis
// « Ouvrir avec Yonde » ou depuis le bouton Partager d'une autre appli.
//
// Règles :
//  - chaque PDF, CBZ, ZIP, TAR ou EPUB devient un tome ; le titre et le
//    numéro sont devinés d'après le nom du fichier (formats.dart) ;
//  - des images seules forment un seul tome (ou s'ajoutent au manga choisi) ;
//  - les tomes d'un même titre se rangent tout seuls dans un dossier.

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../app_data.dart';
import '../import/formats.dart';
import '../import/importer.dart';
import '../library.dart';
import '../page_files.dart';
import '../storage.dart';
import '../ui/text_prompt.dart';
import 'manga_actions.dart' show sameTitle;

/// Un fichier à importer, déjà lisible sur le disque.
typedef ImportInput = ({String path, String name});

/// Ouvre le sélecteur de fichiers du téléphone (plusieurs à la fois) et
/// copie les fichiers choisis dans le dossier temporaire de l'appli.
/// Tous les types sont montrés : Android ne connaît pas l'extension .cbz et
/// la cacherait sinon. Le format est reconnu ensuite, d'après le contenu.
Future<List<ImportInput>> pickImportFiles() async {
  final files = await FilePicker.pickFiles(dialogTitle: 'Importer un manga');
  final tmp = await getTemporaryDirectory();
  final out = <ImportInput>[];
  for (final f in files) {
    final local = f.path;
    if (local != null) {
      out.add((path: local, name: f.name));
      continue;
    }
    final copy = File('${tmp.path}/import-${DateTime.now().microsecondsSinceEpoch}-${out.length}');
    final sink = copy.openWrite();
    await sink.addStream(f.xFile.openRead());
    await sink.close();
    out.add((path: copy.path, name: f.name));
  }
  return out;
}

/// Importe [files] et renvoie les mangas créés ou complétés. Avec [into],
/// les images s'ajoutent à ce manga au lieu d'en créer un nouveau.
Future<List<Manga>> importIntoLibrary(
  BuildContext context,
  AppData data, {
  required List<ImportInput> files,
  Manga? into,
}) async {
  if (files.isEmpty) return const [];
  final images = <ImportInput>[];
  final books = <ImportInput>[];
  final errors = <String>[];
  final unpacked = <File>[]; // livres sortis d'un ZIP, effacés à la fin
  final tmp = await getTemporaryDirectory();
  for (final f in files) {
    try {
      final head = await _head(f.path);
      if (detectKind(f.name, head) == ImportKind.image) {
        images.add(f);
        continue;
      }
      final inner = await unpackBooks(f.path, f.name, tmp);
      if (inner == null) {
        books.add(f);
        continue;
      }
      unpacked.addAll(inner.map((b) => File(b.path)));
      for (final b in inner) {
        try {
          detectKind(b.name, await _head(b.path));
          books.add(b);
        } on ImportException catch (e) {
          errors.add('« ${b.name} » : ${e.message}');
        }
      }
    } on ImportException catch (e) {
      errors.add('« ${f.name} » : ${e.message}');
    }
  }
  try {
    if (!context.mounted) return const [];
    return await _importAll(context, data, images: images, books: books, errors: errors, into: into);
  } finally {
    for (final f in unpacked) {
      if (f.existsSync()) f.deleteSync();
    }
  }
}

Future<List<Manga>> _importAll(
  BuildContext context,
  AppData data, {
  required List<ImportInput> images,
  required List<ImportInput> books,
  required List<String> errors,
  Manga? into,
}) async {
  final library = data.library;

  // Un seul fichier : on montre le titre deviné pour qu'il puisse le corriger.
  // Plusieurs : on importe tout, il pourra renommer ensuite.
  final plans = <(List<ImportInput>, String, int, Manga?)>[];
  if (images.isNotEmpty) {
    if (into != null) {
      plans.add((images, into.title, into.volume, into));
    } else {
      final guess = guessTitle(images.first.name);
      if (!context.mounted) return const [];
      final named = await _confirmTitle(context, guess.title, guess.volume, images.length);
      if (named != null) plans.add((images, named.$1, named.$2, null));
    }
  }
  for (final b in books) {
    final guess = guessTitle(b.name);
    if (into != null) {
      plans.add(([b], into.title, into.volume, into));
    } else if (books.length == 1 && images.isEmpty && into == null) {
      if (!context.mounted) return const [];
      final named = await _confirmTitle(context, guess.title, guess.volume, null);
      if (named != null) plans.add(([b], named.$1, named.$2, null));
    } else {
      plans.add(([b], guess.title, guess.volume, null));
    }
  }
  if (plans.isEmpty || !context.mounted) {
    if (errors.isNotEmpty && context.mounted) await _showErrors(context, errors);
    return const [];
  }

  final progress = ValueNotifier<String>('Préparation…');
  final dialog = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 18),
            Expanded(
              child: ValueListenableBuilder(valueListenable: progress, builder: (_, text, _) => Text(text)),
            ),
          ],
        ),
      ),
    ),
  );

  final done = <Manga>[];
  final now = DateTime.now().toUtc();
  for (final (inputs, title, volume, existing) in plans) {
    final manga = existing ?? library.add(title, volume: volume, now: now);
    final before = manga.pages.length;
    final label = inputs.length == 1 ? inputs.single.name : '${inputs.length} images';
    try {
      Future<void> sink(Uint8List bytes, String ext) async =>
          manga.pages.add(await savePage(manga.id, bytes, extension: ext));
      void tick(int n, int? total) => progress.value = '$label\nPage $n${total == null ? '' : ' sur $total'}';
      if (identical(inputs, images)) {
        await importImages(inputs, onPage: sink, onProgress: tick);
      } else {
        await importFile(inputs.single.path, inputs.single.name, onPage: sink, onProgress: tick);
      }
      if (manga.pages.length == before) throw const ImportException('Aucune page lisible.');
      if (existing == null) manga.lastPage = 0;
      done.add(manga);
    } catch (e) {
      errors.add('« $label » : ${e is ImportException ? e.message : e}');
      // On ne garde pas un tome à moitié importé.
      if (existing == null) {
        await deletePages(manga.id);
        library.remove(manga.id);
      } else {
        manga.pages.removeRange(before, manga.pages.length);
      }
    }
  }
  groupInFolders(library, done);
  await saveLibrary(library);
  progress.dispose();
  if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  await dialog;

  if (context.mounted) {
    if (errors.isNotEmpty) {
      await _showErrors(context, errors);
    } else if (done.length > 1) {
      final pages = done.fold(0, (n, m) => n + m.pages.length);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${done.length} tomes importés ($pages pages). Appui long sur un tome pour le renommer.'),
        ),
      );
    }
  }
  return done;
}

/// Range ensemble les tomes d'un même titre : dans le dossier qui porte ce
/// nom s'il existe, sinon dans un nouveau dossier dès qu'il y a 2 tomes.
void groupInFolders(Library library, List<Manga> imported) {
  for (final m in imported) {
    if (m.folderId != null) continue;
    final folder = library.folders.where((f) => sameTitle(f.name, m.title)).firstOrNull;
    if (folder != null) {
      m.folderId = folder.id;
      continue;
    }
    final same = library.mangas.where((o) => o.folderId == null && sameTitle(o.title, m.title)).toList();
    if (same.length >= 2) {
      final f = library.addFolder(m.title);
      for (final o in same) {
        o.folderId = f.id;
      }
    }
  }
}

Future<(String, int)?> _confirmTitle(BuildContext context, String title, int volume, int? imageCount) async {
  final values = await showTextPrompt(
    context,
    title: imageCount == null ? 'Importer ce manga' : 'Importer $imageCount image${imageCount > 1 ? 's' : ''}',
    confirm: 'Importer',
    fields: [
      promptField(label: 'Titre', initial: title == 'Sans titre' ? '' : title),
      promptField(label: 'Tome', initial: '$volume', keyboard: TextInputType.number),
    ],
  );
  if (values == null) return null;
  return (values[0].trim().isEmpty ? 'Sans titre' : values[0].trim(), int.tryParse(values[1]) ?? volume);
}

Future<void> _showErrors(BuildContext context, List<String> errors) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(errors.length == 1 ? 'Import impossible' : '${errors.length} fichiers non importés'),
    content: SingleChildScrollView(child: Text(errors.join('\n\n'))),
    actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
  ),
);

Future<Uint8List> _head(String path) async {
  final raf = await File(path).open();
  try {
    return await raf.read(300);
  } finally {
    await raf.close();
  }
}
