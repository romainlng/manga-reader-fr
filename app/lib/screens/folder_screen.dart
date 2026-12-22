// L'intérieur d'un dossier : les tomes d'un même manga, dans l'ordre.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../library.dart';
import '../ui/cartoon.dart';
import '../ui/covers.dart';
import 'manga_actions.dart';

class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.data, required this.folder});

  final AppData data;
  final MangaFolder folder;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> with MangaActions {
  @override
  AppData get data => widget.data;

  Future<void> _options() async {
    final deleted = await folderOptions(widget.folder);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  Future<void> _addTome() async {
    final m = await newManga(folder: widget.folder);
    if (m != null) await addPages(m);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final tomes = library.inFolder(widget.folder.id);
    final pages = tomes.fold(0, (n, m) => n + m.pages.length);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                title: widget.folder.name,
                color: Pastel.yellow,
                leading: [
                  SquareIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
                actions: [SquareIconButton(icon: Icons.more_horiz, tooltip: 'Options du dossier', onPressed: _options)],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                child: Text(
                  '${tomes.length} tome${tomes.length > 1 ? 's' : ''} · $pages page${pages > 1 ? 's' : ''}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.mute),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.56,
                  children: [
                    for (final m in tomes)
                      MangaTile(
                        manga: m,
                        inFolder: true,
                        onTap: () => openManga(m),
                        onLongPress: () => mangaOptions(m),
                      ),
                    AddTile(label: 'Ajouter\nun tome', onTap: _addTome),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
