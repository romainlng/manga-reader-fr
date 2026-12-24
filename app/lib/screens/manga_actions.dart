// Ce qu'on peut faire avec un manga ou un dossier (ouvrir, ajouter des pages,
// ranger, changer la couverture, supprimer), partagé par la Bibliothèque et
// l'écran d'un dossier.

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../library.dart';
import '../page_files.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../ui/covers.dart';
import '../ui/text_prompt.dart';
import 'import_flow.dart';
import 'reader_screen.dart';

/// Une ligne d'un menu du bas : (valeur renvoyée, icône, texte).
typedef MenuItem = (String, IconData, String);

mixin MangaActions<T extends StatefulWidget> on State<T> {
  AppData get data;
  Library get library => data.library;

  /// Redessine l'écran après un changement, s'il est encore affiché.
  void refresh() {
    if (mounted) setState(() {});
  }

  Future<void> saveAndRefresh() async {
    refresh();
    await saveLibrary(library);
  }

  Future<String?> showMenuSheet(List<MenuItem> items) => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, icon, label) in items)
              ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, value)),
          ],
        ),
      ),
    ),
  );

  Future<bool> confirmDelete(String title, String content) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
          ],
        ),
      ) ??
      false;

  // ---------------------------------------------------------------- mangas

  Future<void> openManga(Manga manga, {int? page}) async {
    if (manga.pages.isEmpty) {
      await addPages(manga);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(data: data, manga: manga, initialPage: page ?? manga.lastPage),
      ),
    );
    refresh(); // la page lue a pu changer
  }

  /// Crée un manga. Dans un dossier, le titre et le numéro du tome suivant
  /// sont déjà remplis. Hors dossier, un titre égal au nom d'un dossier y
  /// range le tome tout seul.
  Future<Manga?> newManga({MangaFolder? folder}) async {
    final tomes = folder == null ? const <Manga>[] : library.inFolder(folder.id);
    final values = await showTextPrompt(
      context,
      title: folder == null ? 'Nouveau manga' : 'Nouveau tome',
      confirm: 'Créer',
      fields: [
        promptField(label: 'Titre', initial: folder?.name ?? ''),
        promptField(label: 'Titre japonais (facultatif)', initial: folder?.nameJa ?? ''),
        promptField(
          label: 'Tome',
          initial: '${tomes.isEmpty ? 1 : tomes.last.volume + 1}',
          keyboard: TextInputType.number,
        ),
      ],
    );
    if (values == null) return null;
    final m = library.add(values[0], volume: int.tryParse(values[2]) ?? 1, now: DateTime.now().toUtc())
      ..titleJa = _orNull(values[1]);
    m.folderId = (folder ?? library.folders.where((f) => sameTitle(f.name, m.title)).firstOrNull)?.id;
    await saveAndRefresh();
    return m;
  }

  /// Choisit des fichiers (PDF, CBZ, EPUB, images…) et les importe : dans
  /// [into] s'il est donné, sinon chaque fichier devient un tome. Un seul
  /// tome importé s'ouvre tout de suite.
  Future<void> importFiles({Manga? into}) async {
    final files = await pickImportFiles();
    if (!mounted || files.isEmpty) return;
    final firstNew = into?.pages.length ?? 0;
    final done = await importIntoLibrary(context, data, files: files, into: into);
    refresh();
    if (done.length == 1 && mounted) await openManga(done.single, page: firstNew);
  }

  /// Fichier, photo (une page) ou galerie (plusieurs pages d'un coup).
  Future<void> addPages(Manga manga) async {
    final source = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                manga.title,
                style: TextStyle(fontFamily: titleFont, fontSize: 20, color: Cartoon.of(context).ink),
              ),
              const SizedBox(height: 14),
              CartoonButton(
                label: 'Importer un fichier',
                icon: Icons.file_open_outlined,
                color: Pastel.yellow,
                onPressed: () => Navigator.pop(context, 'file'),
              ),
              const SizedBox(height: 12),
              CartoonButton(
                label: 'Photographier une page',
                icon: Icons.photo_camera_outlined,
                color: Pastel.sky,
                onPressed: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 12),
              CartoonButton(
                label: 'Choisir des images',
                icon: Icons.photo_library_outlined,
                color: Pastel.mint,
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    if (source is! ImageSource) return importFiles(into: manga);
    final picker = ImagePicker();
    // maxWidth : une photo de 12 Mpx est réduite à 2400 px de large, assez
    // pour l'OCR et 5 fois plus légère.
    final files = source == ImageSource.camera
        ? [?await picker.pickImage(source: source, maxWidth: 2400, imageQuality: 90)]
        : await picker.pickMultiImage(maxWidth: 2400, imageQuality: 90);
    if (files.isEmpty) return;
    final firstNew = manga.pages.length;
    for (final f in files) {
      manga.pages.add(await savePage(manga.id, await f.readAsBytes()));
    }
    await saveLibrary(library);
    if (!mounted) return;
    refresh();
    await openManga(manga, page: firstNew);
  }

  Future<void> mangaOptions(Manga manga) async {
    final action = await showMenuSheet([
      ('add', Icons.add_photo_alternate_outlined, 'Ajouter des pages'),
      ('cover', Icons.image_outlined, 'Changer la couverture'),
      ('folder', Icons.folder_outlined, 'Ranger dans un dossier'),
      if (manga.folderId != null) ('out', Icons.drive_file_move_outlined, 'Sortir du dossier'),
      ('rename', Icons.edit_outlined, 'Renommer'),
      ('delete', Icons.delete_outline, 'Supprimer de la bibliothèque'),
    ]);
    if (!mounted || action == null) return;
    switch (action) {
      case 'add':
        await addPages(manga);
      case 'cover':
        final photo = await _pickCover(current: manga.cover, firstPage: manga.pages.firstOrNull);
        if (photo == null) return;
        final old = manga.cover;
        manga.cover = photo.path;
        await saveAndRefresh();
        await deleteCover(old);
      case 'folder':
        await _chooseFolder(manga);
      case 'out':
        manga.folderId = null;
        await saveAndRefresh();
      case 'rename':
        final values = await showTextPrompt(
          context,
          title: 'Renommer',
          fields: [
            promptField(label: 'Titre', initial: manga.title),
            promptField(label: 'Titre japonais (facultatif)', initial: manga.titleJa ?? ''),
            promptField(label: 'Tome', initial: '${manga.volume}', keyboard: TextInputType.number),
          ],
        );
        if (values == null) return;
        if (values[0].isNotEmpty) manga.title = values[0];
        manga.titleJa = _orNull(values[1]);
        manga.volume = int.tryParse(values[2]) ?? manga.volume;
        await saveAndRefresh();
      case 'delete':
        final ok = await confirmDelete(
          'Supprimer « ${manga.title} », tome ${manga.volume} ?',
          '${switch (manga.pages.length) {
                0 => 'Il est vide',
                1 => 'Sa page sera effacée du téléphone',
                final n => 'Ses $n pages seront effacées du téléphone',
              }}. '
              'Les mots ajoutés à ta collection restent.',
        );
        if (!ok) return;
        await deletePages(manga.id);
        await deleteCover(manga.cover);
        library.remove(manga.id);
        await saveAndRefresh();
    }
  }

  // --------------------------------------------------------------- dossiers

  /// Crée un dossier puis propose d'y ranger des mangas ; ceux qui portent le
  /// même titre sont déjà cochés, ainsi que [with_].
  Future<MangaFolder?> newFolder({Manga? with_}) async {
    final name = (await showTextPrompt(
      context,
      title: 'Nouveau dossier',
      confirm: 'Créer',
      fields: [promptField(label: 'Nom du manga', initial: with_?.title ?? '')],
    ))?.single;
    if (name == null || !mounted) return null;
    final folder = library.addFolder(name);
    with_?.folderId = folder.id;
    await saveAndRefresh();
    if (mounted) await pickTomes(folder, suggest: true);
    return folder;
  }

  /// Coche les mangas à mettre dans [folder]. Ne montre que ceux qui sont hors
  /// dossier ou déjà dedans.
  Future<void> pickTomes(MangaFolder folder, {bool suggest = false}) async {
    final choices = library.mangas.where((m) => m.folderId == folder.id || library.folderOf(m) == null).toList()
      ..sort((a, b) => a.title == b.title ? a.volume.compareTo(b.volume) : a.title.compareTo(b.title));
    if (choices.isEmpty || (suggest && choices.every((m) => m.folderId == folder.id))) return;
    final picked = {
      for (final m in choices)
        if (m.folderId == folder.id || (suggest && sameTitle(m.title, folder.name))) m.id,
    };
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Quels tomes vont dans « ${folder.name} » ?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final m in choices)
                        CheckboxListTile(
                          value: picked.contains(m.id),
                          onChanged: (v) => setSheet(() => v! ? picked.add(m.id) : picked.remove(m.id)),
                          secondary: MiniCover(child: CoverFace.manga(m, folder: folder, titleSize: 8)),
                          title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('Tome ${m.volume}'),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                  child: CartoonButton(
                    label: 'Ranger',
                    icon: Icons.check,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true) return;
    for (final m in choices) {
      m.folderId = picked.contains(m.id) ? folder.id : null;
    }
    await saveAndRefresh();
  }

  Future<void> _chooseFolder(Manga manga) async {
    if (library.folders.isEmpty) {
      await newFolder(with_: manga);
      return;
    }
    final choice = await showMenuSheet([
      ('new', Icons.create_new_folder_outlined, 'Nouveau dossier'),
      for (final f in library.folders)
        if (f.id != manga.folderId) ('${f.id}', Icons.folder_outlined, f.name),
    ]);
    if (choice == null || !mounted) return;
    if (choice == 'new') {
      await newFolder(with_: manga);
      return;
    }
    manga.folderId = int.parse(choice);
    await saveAndRefresh();
  }

  /// Renvoie true si le dossier a été supprimé.
  Future<bool> folderOptions(MangaFolder folder) async {
    final action = await showMenuSheet([
      ('tomes', Icons.library_add_check_outlined, 'Choisir les tomes'),
      ('cover', Icons.image_outlined, 'Changer la couverture'),
      ('rename', Icons.edit_outlined, 'Renommer'),
      ('delete', Icons.folder_off_outlined, 'Supprimer le dossier (garde les tomes)'),
    ]);
    if (!mounted || action == null) return false;
    switch (action) {
      case 'tomes':
        await pickTomes(folder);
      case 'cover':
        final firstPage = library.inFolder(folder.id).expand((m) => m.pages).firstOrNull;
        final photo = await _pickCover(current: folder.cover, firstPage: firstPage);
        if (photo == null) return false;
        final old = folder.cover;
        folder.cover = photo.path;
        await saveAndRefresh();
        await deleteCover(old);
      case 'rename':
        final values = await showTextPrompt(
          context,
          title: 'Renommer',
          fields: [
            promptField(label: 'Titre', initial: folder.name),
            promptField(label: 'Titre japonais (facultatif)', initial: folder.nameJa ?? ''),
          ],
        );
        if (values == null) return false;
        if (values[0].isNotEmpty) folder.name = values[0];
        folder.nameJa = _orNull(values[1]);
        await saveAndRefresh();
      case 'delete':
        // Rien n'est perdu (les tomes restent) : pas de confirmation.
        library.removeFolder(folder.id);
        await saveAndRefresh();
        await deleteCover(folder.cover);
        return true;
    }
    return false;
  }

  /// Choix d'une couverture. null = annulé ; path null = revenir au dessin.
  Future<({String? path})?> _pickCover({required String? current, required String? firstPage}) async {
    final choice = await showMenuSheet([
      ('camera', Icons.photo_camera_outlined, 'Photographier la couverture'),
      ('gallery', Icons.photo_library_outlined, 'Choisir une image'),
      if (firstPage != null) ('page', Icons.looks_one_outlined, 'Utiliser la première page'),
      if (current != null) ('none', Icons.brush_outlined, 'Remettre le dessin'),
    ]);
    if (choice == null) return null;
    if (choice == 'none') return (path: null);
    final file = choice == 'page'
        ? XFile(firstPage!)
        : await ImagePicker().pickImage(
            source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
            maxWidth: 1000,
            imageQuality: 88,
          );
    if (file == null) return null;
    return (path: await saveCover(await file.readAsBytes()));
  }
}

String? _orNull(String s) => s.isEmpty ? null : s;

/// Même manga ? « One Piece » = « one piece » = « One Piece 3 » = « One Piece T3 ».
bool sameTitle(String a, String b) => _bareTitle(a) == _bareTitle(b);

String _bareTitle(String s) {
  final base = s.trim().toLowerCase().replaceFirst(RegExp(r'[\s,-]+(t|tome|vol\.?|n°)?\s*\d+$'), '');
  return base.replaceAll(RegExp(r'\s+'), ' ');
}
