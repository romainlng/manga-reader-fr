// Les couvertures de la bibliothèque : la photo choisie par l'utilisateur, ou
// à défaut un petit dessin en couleurs sur fond blanc avec le titre japonais.

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../japanese_titles.dart';
import '../library.dart';
import 'book.dart';
import 'cartoon.dart';
import 'cover_doodle.dart';

/// Un titre japonais en vertical, comme sur un vrai manga : de haut en bas,
/// et les colonnes de droite à gauche s'il est long.
class VerticalTitle extends StatelessWidget {
  const VerticalTitle(this.title, {super.key, this.size = 18});

  final String title;
  final double size;

  /// Caractères par colonne.
  static const _perColumn = 7;

  /// Ces signes se couchent dans un texte vertical (ー devient un trait debout).
  static const _turned = {'ー', '〜', '～', '-', '(', ')', '（', '）', '「', '」'};

  @override
  Widget build(BuildContext context) {
    final chars = title.characters.where((ch) => ch.trim().isNotEmpty).take(2 * _perColumn).toList();
    // Deux colonnes équilibrées plutôt qu'une pleine et une presque vide.
    final rows = chars.length <= _perColumn ? chars.length : (chars.length / 2).ceil();
    Widget glyph(String ch) => Text(
      ch,
      // Le titre fait partie du dessin : il suit la taille de la couverture,
      // pas celle du texte du téléphone.
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: japaneseFont,
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: Pastel.ink,
        height: 1.1,
      ),
    );
    // FittedBox : un titre long rapetisse au lieu de déborder de la couverture.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: TextDirection.rtl,
        children: [
          for (var i = 0; i < chars.length; i += rows)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final ch in chars.skip(i).take(rows))
                  _turned.contains(ch) ? RotatedBox(quarterTurns: 1, child: glyph(ch)) : glyph(ch),
              ],
            ),
        ],
      ),
    );
  }
}

/// L'image d'une couverture, sans cadre : la photo choisie, ou un dessin en
/// couleurs sur fond blanc avec le titre japonais. Elle remplit la place donnée.
class CoverFace extends StatelessWidget {
  const CoverFace({super.key, required this.seed, required this.title, this.photo, this.titleSize = 24});

  CoverFace.manga(Manga m, {Key? key, MangaFolder? folder, double titleSize = 24})
    : this(
        key: key,
        seed: m.id,
        title: japaneseTitle(m, folder: folder) ?? volumeInJapanese(m.volume),
        photo: m.cover,
        titleSize: titleSize,
      );

  final int seed; // choisit le dessin
  final String title; // en japonais
  final String? photo;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final drawn = ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: CoverDoodlePainter(doodleFor(seed))),
            Positioned(
              top: box.maxHeight * 0.05,
              right: box.maxWidth * 0.07,
              width: box.maxWidth * 0.42,
              height: box.maxHeight * 0.57,
              child: Align(
                alignment: Alignment.topRight,
                child: VerticalTitle(title, size: titleSize),
              ),
            ),
          ],
        ),
      ),
    );
    if (photo == null) return drawn;
    return Image.file(
      File(photo!),
      fit: BoxFit.cover,
      cacheWidth: 500, // une vignette n'a pas besoin de la photo entière en mémoire
      errorBuilder: (_, _, _) => drawn, // photo effacée : on retombe sur le dessin
    );
  }
}

/// Petite étiquette blanche posée sur une couverture (« T3 », « 5 tomes »).
class CoverTag extends StatelessWidget {
  const CoverTag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Pastel.ink, width: 1.3),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Pastel.ink),
    ),
  );
}

/// La grille des mangas : deux par ligne, bien espacés.
class BookGrid extends StatelessWidget {
  const BookGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 34,
    crossAxisSpacing: 26,
    childAspectRatio: 0.58,
    children: children,
  );
}

/// Une couverture et son étiquette en haut à gauche.
class _TaggedFace extends StatelessWidget {
  const _TaggedFace({required this.face, required this.tag});

  final Widget face;
  final String tag;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [face, Positioned(left: 7, top: 7, child: CoverTag(tag))],
  );
}

/// Une case de la grille : couverture, puis deux lignes de texte.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.cover,
    required this.title,
    required this.subtitle,
    required this.semantics,
    required this.onTap,
    required this.onLongPress,
  });

  final VoidCallback onTap, onLongPress; // aussi sur le texte, pas seulement sur l'image
  final Widget cover;
  final String title, subtitle, semantics;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: cover),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.ink),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un manga dans la grille. Dans un [folder], dont le nom donne déjà le
/// titre, on écrit « Tome 3 » dessous.
class MangaTile extends StatelessWidget {
  const MangaTile({super.key, required this.manga, required this.onTap, required this.onLongPress, this.folder});

  final Manga manga;
  final VoidCallback onTap, onLongPress;
  final MangaFolder? folder;

  @override
  Widget build(BuildContext context) {
    final status = manga.pages.isEmpty ? 'Aucune page' : 'p. ${manga.lastPage + 1} / ${manga.pages.length}';
    return _Tile(
      onTap: onTap,
      onLongPress: onLongPress,
      title: folder != null ? 'Tome ${manga.volume}' : manga.title,
      subtitle: status,
      semantics: '${manga.title}, tome ${manga.volume}, $status',
      cover: Book(
        seed: manga.id,
        volumes: [manga.volume],
        onTap: onTap,
        onLongPress: onLongPress,
        face: _TaggedFace(
          tag: 'T${manga.volume}',
          face: CoverFace.manga(manga, folder: folder),
        ),
      ),
    );
  }
}

/// Un dossier dans la grille : plusieurs livres. Sans photo choisie, il
/// montre la couverture de son premier tome.
class FolderTile extends StatelessWidget {
  const FolderTile({
    super.key,
    required this.folder,
    required this.tomes,
    required this.onTap,
    required this.onLongPress,
  });

  final MangaFolder folder;
  final List<Manga> tomes;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final count = '${tomes.length} tome${tomes.length > 1 ? 's' : ''}';
    final first = tomes.firstOrNull;
    return _Tile(
      onTap: onTap,
      onLongPress: onLongPress,
      title: folder.name,
      subtitle: count,
      semantics: 'Dossier ${folder.name}, $count',
      cover: Book(
        seed: first?.id ?? folder.id,
        series: true,
        volumes: [for (final m in tomes) m.volume],
        onTap: onTap,
        onLongPress: onLongPress,
        face: _TaggedFace(
          tag: count,
          face: CoverFace(
            seed: first?.id ?? folder.id,
            title: folderJapaneseTitle(folder, tomes) ?? '漫画', // « manga »
            photo: folder.cover ?? first?.cover,
          ),
        ),
      ),
    );
  }
}

/// Petite couverture pour les listes.
class MiniCover extends StatelessWidget {
  const MiniCover({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 48,
    clipBehavior: Clip.antiAlias,
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: Cartoon.of(context).line, width: 1.3),
    ),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(6)),
    child: child,
  );
}

/// La case pointillée « + » en fin de grille.
class AddTile extends StatelessWidget {
  const AddTile({super.key, required this.label, required this.onTap});

  final String label;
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
                      label,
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
