// Onglet Bibliothèque : tes mangas en couvertures. Toucher un manga ouvre la
// lecture ; le « + » photographie ou importe des pages.
//
// Les pages restent sur le téléphone (voir page_files.dart).

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../library.dart';
import '../page_files.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../ui/cover_doodle.dart';
import '../ui/text_prompt.dart';
import 'app_settings_screen.dart';
import 'catalog_screen.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.data});

  final AppData data;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

/// Filtres de la bibliothèque : tous, en cours (pas encore à la dernière
/// page), finis (dernière page atteinte).
enum _Filter { all, reading, done }

class _LibraryScreenState extends State<LibraryScreen> {
  Library get _library => widget.data.library;
  _Filter _filter = _Filter.all;

  bool _keep(Manga m) => switch (_filter) {
    _Filter.all => true,
    _Filter.reading => m.progress < 1,
    _Filter.done => m.pages.isNotEmpty && m.progress >= 1,
  };

  Future<void> _open(Manga manga, {int? page}) async {
    if (manga.pages.isEmpty) {
      await _addPages(manga);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(data: widget.data, manga: manga, initialPage: page ?? manga.lastPage),
      ),
    );
    if (mounted) setState(() {}); // la page lue a pu changer
  }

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
              label: 'Nouveau manga',
              icon: Icons.add,
              color: Pastel.pink,
              onPressed: () => Navigator.pop(context, _new),
            ),
            if (_library.mangas.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('… ou à un manga de ta bibliothèque :', style: TextStyle(color: c.mute)),
              const SizedBox(height: 8),
              for (final m in _library.recent)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _MiniCover(manga: m),
                  title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Tome ${m.volume} · ${m.pages.length} pages'),
                  onTap: () => Navigator.pop(context, m),
                ),
            ],
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice is Manga) {
      await _addPages(choice);
    } else if (choice == _new) {
      final m = await _newManga();
      if (m != null) await _addPages(m);
    }
  }

  static const _new = 'nouveau';

  Future<Manga?> _newManga() async {
    final values = await showTextPrompt(
      context,
      title: 'Nouveau manga',
      confirm: 'Créer',
      fields: [
        promptField(label: 'Titre'),
        promptField(label: 'Tome', initial: '1', keyboard: TextInputType.number),
      ],
    );
    if (values == null) return null;
    final t = values[0], v = int.tryParse(values[1]) ?? 1;
    final m = _library.add(t, volume: v, now: DateTime.now().toUtc());
    await saveLibrary(_library);
    if (mounted) setState(() {});
    return m;
  }

  /// Photo (une page) ou galerie (plusieurs pages d'un coup).
  Future<void> _addPages(Manga manga) async {
    final source = await showModalBottomSheet<ImageSource>(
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
                label: 'Photographier une page',
                icon: Icons.photo_camera_outlined,
                color: Pastel.sky,
                onPressed: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 12),
              CartoonButton(
                label: 'Importer des pages',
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
    await saveLibrary(_library);
    if (!mounted) return;
    setState(() {});
    await _open(manga, page: firstNew);
  }

  Future<void> _options(Manga manga) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: const Text('Ajouter des pages'),
              onTap: () => Navigator.pop(context, 'add'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Renommer'),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Supprimer de la bibliothèque'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'add':
        await _addPages(manga);
      case 'rename':
        final title = (await showTextPrompt(
          context,
          title: 'Renommer',
          fields: [promptField(initial: manga.title)],
        ))?.single;
        if (title != null && title.isNotEmpty) {
          setState(() => manga.title = title);
          await saveLibrary(_library);
        }
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Supprimer « ${manga.title} » ?'),
            content: Text(
              'Les ${manga.pages.length} pages enregistrées sur le téléphone seront effacées. '
              'Les mots ajoutés à ta collection restent.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
            ],
          ),
        );
        if (ok == true) {
          await deletePages(manga.id);
          setState(() => _library.remove(manga.id));
          await saveLibrary(_library);
        }
    }
  }

  Future<void> _openCatalog() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CatalogScreen(data: widget.data)));
    if (mounted) setState(() {}); // une BD téléchargée apparaît dans la bibliothèque
  }

  void _openSettings() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppSettingsScreen(data: widget.data)));

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final current = _library.current;
    final all = _library.recent;
    final mangas = all.where(_keep).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Bibliothèque',
          color: Pastel.yellow,
          leading: [
            SquareIconButton(
              icon: Icons.add,
              tooltip: 'Importer ou scanner une page',
              color: Pastel.pink,
              onPressed: _add,
            ),
            SquareIconButton(
              icon: Icons.auto_stories_outlined,
              tooltip: 'Catalogue gratuit',
              color: Pastel.mint,
              onPressed: _openCatalog,
            ),
          ],
          actions: [SquareIconButton(icon: Icons.settings_outlined, tooltip: 'Réglages', onPressed: _openSettings)],
        ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
            child: _ResumeCard(manga: current, onOpen: () => _open(current)),
          ),
        if (all.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
            child: CartoonBox(
              child: Text(
                'Ta bibliothèque est vide.\nTouche « + » pour photographier une page de ton manga '
                'ou importer des captures. Les pages restent sur ton téléphone.\n'
                'Pour commencer sans ton manga : touche le livre vert, le catalogue gratuit.',
                style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
              ),
            ),
          ),
        if (all.isNotEmpty) ...[
          SectionTitle(
            'Mes mangas',
            trailing: Text(
              '${all.length} manga${all.length > 1 ? 's' : ''} · ${_library.pageCount} page${_library.pageCount > 1 ? 's' : ''}',
              style: TextStyle(color: c.mute, fontSize: 13),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (f, label) in const [
                  (_Filter.all, 'Tous'),
                  (_Filter.reading, 'En cours'),
                  (_Filter.done, 'Finis'),
                ])
                  FilterPill(label: label, selected: _filter == f, onTap: () => setState(() => _filter = f)),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 18,
            crossAxisSpacing: 14,
            childAspectRatio: 0.56,
            children: [
              for (final m in mangas) _CoverTile(manga: m, onTap: () => _open(m), onLongPress: () => _options(m)),
              _AddTile(onTap: _add),
            ],
          ),
        ),
      ],
    );
  }
}

/// Le titre en vertical, comme sur la tranche d'un manga.
class _VerticalTitle extends StatelessWidget {
  const _VerticalTitle(this.title, {this.size = 18});

  final String title;
  final double size;

  @override
  Widget build(BuildContext context) {
    final chars = title.characters.where((ch) => ch.trim().isNotEmpty).take(8).toList();
    // FittedBox : un titre long rapetisse au lieu de déborder de la couverture.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final ch in chars)
            Text(
              ch,
              style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: Pastel.ink, height: 1.05),
            ),
        ],
      ),
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({required this.manga, required this.onTap, required this.onLongPress});

  final Manga manga;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final status = manga.pages.isEmpty ? 'Aucune page' : 'p. ${manga.lastPage + 1} / ${manga.pages.length}';
    return Semantics(
      button: true,
      label: '${manga.title}, tome ${manga.volume}, $status',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Transform.rotate(
              angle: (manga.id.isEven ? 1 : -1) * 0.02,
              child: CartoonBox(
                color: Pastel.covers[manga.colorIndex],
                radius: 12,
                padding: EdgeInsets.zero,
                onTap: onTap,
                onLongPress: onLongPress,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: CoverDoodlePainter(doodleFor(manga.id)))),
                    Positioned(
                      top: 8,
                      right: 8,
                      bottom: 30,
                      child: Align(alignment: Alignment.topCenter, child: _VerticalTitle(manga.title, size: 16)),
                    ),
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Pastel.ink, width: 1.3),
                        ),
                        child: Text(
                          'T${manga.volume}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Pastel.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            manga.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.ink),
          ),
          Text(status, style: TextStyle(fontSize: 12, color: c.mute)),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Column(
      children: [
        Expanded(
          child: CartoonBox(
            dashed: true,
            radius: 12,
            padding: EdgeInsets.zero,
            color: Colors.transparent,
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 28, color: c.ink),
                    Text(
                      'Scanner\nune page',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}

class _MiniCover extends StatelessWidget {
  const _MiniCover({required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Pastel.covers[manga.colorIndex],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Pastel.ink, width: 1.3),
      ),
      child: Text(
        manga.title.characters.firstOrNull ?? '?',
        style: const TextStyle(fontWeight: FontWeight.w800, color: Pastel.ink),
      ),
    );
  }
}

/// La carte « On reprend ! » en haut de la bibliothèque.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.manga, required this.onOpen});

  final Manga manga;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 84,
            height: 118,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Pastel.covers[manga.colorIndex],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Pastel.ink, width: 1.5),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: CoverDoodlePainter(doodleFor(manga.id)))),
                Positioned(
                  top: 6,
                  right: 6,
                  bottom: 6,
                  child: Align(alignment: Alignment.topCenter, child: _VerticalTitle(manga.title, size: 15)),
                ),
              ],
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
