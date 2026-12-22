// Les couvertures de la bibliothèque : la photo choisie par l'utilisateur, ou
// à défaut un petit dessin sur fond de couleur avec le titre en vertical.

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../library.dart';
import 'cartoon.dart';
import 'cover_doodle.dart';

/// Le titre en vertical, comme sur la tranche d'un manga.
class VerticalTitle extends StatelessWidget {
  const VerticalTitle(this.title, {super.key, this.size = 18});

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

/// L'image d'une couverture, sans cadre. Elle remplit la place donnée.
class CoverFace extends StatelessWidget {
  const CoverFace({super.key, required this.seed, required this.title, this.photo, this.titleSize = 16});

  CoverFace.manga(Manga m, {Key? key, double titleSize = 16})
    : this(key: key, seed: m.id, title: m.title, photo: m.cover, titleSize: titleSize);

  final int seed; // choisit la couleur et le dessin
  final String title;
  final String? photo;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final drawn = ColoredBox(
      color: Pastel.covers[seed % Pastel.covers.length],
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: CoverDoodlePainter(doodleFor(seed))),
          Positioned(
            top: 8,
            right: 8,
            bottom: 24,
            child: Align(
              alignment: Alignment.topCenter,
              child: VerticalTitle(title, size: titleSize),
            ),
          ),
        ],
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

/// Une couverture encadrée au trait dessiné, avec son étiquette.
class _FramedCover extends StatelessWidget {
  const _FramedCover({
    required this.face,
    required this.tag,
    required this.seed,
    required this.onTap,
    required this.onLongPress,
  });

  final Widget face;
  final String tag;
  final int seed;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) => CartoonBox(
    padding: EdgeInsets.zero,
    seed: seed,
    onTap: onTap,
    onLongPress: onLongPress,
    child: Stack(
      fit: StackFit.expand,
      children: [
        // Marge : l'image reste à l'intérieur du trait irrégulier.
        Padding(padding: const EdgeInsets.all(2.5), child: face),
        Positioned(left: 6, top: 6, child: CoverTag(tag)),
      ],
    ),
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
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.ink),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.mute),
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

/// Un manga dans la grille. [inFolder] : le nom du dossier donne déjà le
/// titre, on écrit donc « Tome 3 » dessous.
class MangaTile extends StatelessWidget {
  const MangaTile({
    super.key,
    required this.manga,
    required this.onTap,
    required this.onLongPress,
    this.inFolder = false,
  });

  final Manga manga;
  final VoidCallback onTap, onLongPress;
  final bool inFolder;

  @override
  Widget build(BuildContext context) {
    final status = manga.pages.isEmpty ? 'Aucune page' : 'p. ${manga.lastPage + 1} / ${manga.pages.length}';
    return _Tile(
      onTap: onTap,
      onLongPress: onLongPress,
      title: inFolder ? 'Tome ${manga.volume}' : manga.title,
      subtitle: status,
      semantics: '${manga.title}, tome ${manga.volume}, $status',
      cover: Transform.rotate(
        angle: (manga.id.isEven ? 1 : -1) * 0.02,
        child: _FramedCover(
          face: CoverFace.manga(manga),
          tag: 'T${manga.volume}',
          seed: manga.id,
          onTap: onTap,
          onLongPress: onLongPress,
        ),
      ),
    );
  }
}

/// Un dossier dans la grille : une pile de tomes. Sans photo choisie, il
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
    final c = Cartoon.of(context);
    final count = '${tomes.length} tome${tomes.length > 1 ? 's' : ''}';
    final first = tomes.firstOrNull;
    Widget sheet(double angle, Color color, int seed) => Positioned.fill(
      child: Transform.rotate(
        angle: angle,
        child: CustomPaint(
          painter: SketchPainter(line: c.line, fill: color, seed: seed),
        ),
      ),
    );
    return _Tile(
      onTap: onTap,
      onLongPress: onLongPress,
      title: folder.name,
      subtitle: count,
      semantics: 'Dossier ${folder.name}, $count',
      cover: Stack(
        fit: StackFit.expand,
        children: [
          // Les tomes du dessous dépassent en éventail.
          sheet(0.10, Pastel.covers[(folder.id + 2) % Pastel.covers.length], 1),
          sheet(0.05, Pastel.covers[(folder.id + 1) % Pastel.covers.length], 2),
          Padding(
            padding: const EdgeInsets.only(right: 5, top: 3),
            child: Transform.rotate(
              angle: -0.015,
              child: _FramedCover(
                face: CoverFace(seed: first?.id ?? folder.id, title: folder.name, photo: folder.cover ?? first?.cover),
                tag: count,
                seed: folder.id + 50,
                onTap: onTap,
                onLongPress: onLongPress,
              ),
            ),
          ),
        ],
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
