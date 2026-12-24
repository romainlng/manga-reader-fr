// Onglet Bibliothèque : tes mangas en couvertures, rangés ou non dans des
// dossiers. Toucher un manga ouvre la lecture, toucher un dossier montre ses
// tomes, un appui long ouvre le menu ; le « + » importe un fichier (PDF, CBZ,
// EPUB…), des images ou une photo.
//
// Les pages restent sur le téléphone (voir page_files.dart).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../library.dart';
import '../ui/book.dart';
import '../ui/cartoon.dart';
import '../ui/covers.dart';
import '../ui/drawings.dart' show ShelfIcon;
import 'catalog_screen.dart';
import 'find_manga_screen.dart';
import 'folder_screen.dart';
import 'manga_actions.dart';
import 'models_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.data});

  final AppData data;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

/// Filtres de la bibliothèque : tous, en cours (pas encore à la dernière
/// page), finis (dernière page atteinte).
enum _Filter { all, reading, done }

class _LibraryScreenState extends State<LibraryScreen> with MangaActions {
  @override
  AppData get data => widget.data;

  _Filter _filter = _Filter.all;

  bool _keep(Manga m) => switch (_filter) {
    _Filter.all => true,
    _Filter.reading => m.progress < 1,
    _Filter.done => m.pages.isNotEmpty && m.progress >= 1,
  };

  /// « + » : choisir le manga (nouveau ou existant), puis ajouter des pages.
  Future<void> _add() async {
    final c = Cartoon.of(context);
    // La feuille renvoie le manga choisi, ou « _newManga » pour en créer un.
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          children: [
            Text(
              'Ajouter des pages',
              style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 20, color: c.ink),
            ),
            const SizedBox(height: 14),
            CartoonButton(
              label: 'Importer un fichier',
              icon: Icons.file_open_outlined,
              color: Pastel.yellow,
              onPressed: () => Navigator.pop(context, _file),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Text(
                'PDF, CBZ, ZIP, EPUB ou images. Chaque fichier devient un tome.',
                style: TextStyle(color: c.mute, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            CartoonButton(
              label: 'Nouveau manga',
              icon: Icons.add,
              color: Pastel.pink,
              onPressed: () => Navigator.pop(context, _new),
            ),
            const SizedBox(height: 12),
            CartoonButton(
              label: 'Nouveau dossier',
              icon: Icons.create_new_folder_outlined,
              color: Pastel.lavender,
              onPressed: () => Navigator.pop(context, _folder),
            ),
            if (library.mangas.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('… ou à un manga de ta bibliothèque :', style: TextStyle(color: c.mute)),
              const SizedBox(height: 8),
              for (final m in library.recent)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: MiniCover(child: CoverFace.manga(m, folder: library.folderOf(m), titleSize: 8)),
                  title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Tome ${m.volume} · ${m.pages.length} page${m.pages.length > 1 ? 's' : ''}'),
                  onTap: () => Navigator.pop(context, m),
                ),
            ],
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice is Manga) {
      await addPages(choice);
    } else if (choice == _new) {
      final m = await newManga();
      if (m != null) await addPages(m);
    } else if (choice == _folder) {
      await newFolder();
    } else if (choice == _file) {
      await importFiles();
    }
  }

  static const _new = 'nouveau', _folder = 'dossier', _file = 'fichier';

  Future<void> _openFolder(MangaFolder folder) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FolderScreen(data: data, folder: folder)));
    refresh();
  }

  Future<void> _openCatalog() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CatalogScreen(data: widget.data)));
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final current = library.current;
    final all = library.recent;
    // Un dossier reste affiché dès qu'un de ses tomes passe le filtre.
    final shelf = library.shelf.where(
      (x) => x is MangaFolder ? _filter == _Filter.all || library.inFolder(x.id).any(_keep) : _keep(x as Manga),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Bibliothèque',
          color: Pastel.yellow,
          leading: [
            SquareIconButton(
              icon: Icons.add,
              tooltip: 'Importer un manga',
              onPressed: _add,
            ),
          ],
          // Les réglages ne sont plus que sur le Profil (choix du 20 déc).
          actions: [
            SquareIconButton(
              icon: Icons.travel_explore,
              tooltip: 'Trouver un manga',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FindMangaScreen())),
            ),
            const SizedBox(width: 8),
            SquareIconButton(
              drawing: const ShelfIcon(),
              tooltip: 'Catalogue gratuit',
              onPressed: _openCatalog,
            ),
          ],
        ),
        if (widget.data.prefs.onDevice) const MissingModelsCard(),
        if (current != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 30, 18, 0),
            child: _ResumeCard(
              manga: current,
              folder: library.folderOf(current),
              onOpen: () => openManga(current),
            ),
          ),
        if (all.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
            child: CartoonBox(
              child: Text(
                'Ta bibliothèque est vide.\nTouche « + » pour importer ton manga : un fichier PDF, CBZ ou EPUB, '
                'des captures d’écran ou des photos. Les pages restent sur ton téléphone.\n'
                'Pas encore de manga en japonais ? Touche la loupe en haut à droite : Yonde trouve son titre '
                'japonais et où le lire. Pour commencer tout de suite : l’étagère, le catalogue gratuit.',
                style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
              ),
            ),
          ),
        if (all.isNotEmpty || library.folders.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionTitle(
            'Mes mangas',
            trailing: Text(
              '${all.length} manga${all.length > 1 ? 's' : ''} · ${library.pageCount} page${library.pageCount > 1 ? 's' : ''}',
              style: TextStyle(color: c.mute, fontSize: 13),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final (f, label) in const [
                  (_Filter.all, 'Tous'),
                  (_Filter.reading, 'En cours'),
                  (_Filter.done, 'Finis'),
                ])
                  FilterPill(
                    label: label,
                    selected: _filter == f,
                    drawn: true,
                    onTap: () => setState(() => _filter = f),
                  ),
              ],
            ),
          ),
        ],
        Padding(
          // Sans manga, la case « Ajouter un manga » suit l'encadré explicatif :
          // on les écarte bien.
          padding: EdgeInsets.fromLTRB(18, all.isEmpty ? 36 : 0, 18, 0),
          child: BookGrid(
            children: [
              for (final item in shelf)
                if (item is MangaFolder)
                  FolderTile(
                    folder: item,
                    tomes: library.inFolder(item.id),
                    onTap: () => _openFolder(item),
                    onLongPress: () => folderOptions(item),
                  )
                else if (item is Manga)
                  MangaTile(manga: item, onTap: () => openManga(item), onLongPress: () => mangaOptions(item)),
              AddTile(label: 'Ajouter\nun manga', onTap: _add),
            ],
          ),
        ),
      ],
    );
  }
}

/// La carte « On reprend ! » en haut de la bibliothèque.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.manga, required this.folder, required this.onOpen});

  final Manga manga;
  final MangaFolder? folder;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            height: 130,
            child: Book(
              seed: manga.id,
              volumes: [manga.volume],
              face: CoverFace.manga(manga, folder: folder, titleSize: 15),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const InkTag('ON REPREND !'),
                const SizedBox(height: 6),
                Text(
                  manga.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: titleFont,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: c.ink,
                    height: 1.2,
                  ),
                ),
                Text(
                  'Tome ${manga.volume} · page ${manga.lastPage + 1} / ${manga.pages.length}',
                  style: TextStyle(fontSize: 13, color: c.mute),
                ),
                const SizedBox(height: 8),
                CartoonProgress(value: manga.progress),
                const SizedBox(height: 12),
                CartoonButton(label: 'Lire →', onPressed: onOpen, height: 42),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
