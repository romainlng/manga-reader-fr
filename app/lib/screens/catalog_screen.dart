// Catalogue de contenus gratuits : histoires à lire tout de suite, dans
// l'appli, et contenus à venir.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../catalog/catalog.dart';
import '../ui/cartoon.dart';
import 'story_screen.dart';

/// Le catalogue, lu une fois puis gardé en mémoire.
Catalog? catalogCache;

Future<Catalog> loadCatalog() async => catalogCache ??= Catalog.fromJson(
  jsonDecode(await rootBundle.loadString('assets/catalog/catalog.json')) as Map<String, dynamic>,
);

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.data});

  final AppData data;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final Future<Catalog> _catalog = loadCatalog();
  Level? _filter; // null = tout

  void _openStory(CatalogStory s) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StoryScreen(data: widget.data, entry: s),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: FutureBuilder<Catalog>(
            future: _catalog,
            initialData: catalogCache,
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Text('Catalogue illisible : ${snap.error}'));
              final catalog = snap.data;
              if (catalog == null) return const Center(child: CircularProgressIndicator());
              // Seulement les niveaux qui ont du contenu ; pas de filtre s'il n'y en a qu'un.
              final levels = Level.values
                  .where((l) => catalog.stories.any((s) => s.level == l) || catalog.comics.any((s) => s.level == l))
                  .toList();
              bool keep(Level l) => _filter == null || l == _filter;
              final stories = catalog.stories.where((s) => keep(s.level)).toList();
              final comics = catalog.comics.where((s) => keep(s.level)).toList();
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  ScreenHeader(
                    title: 'Catalogue',
                    color: Pastel.mint,
                    actions: [
                      SquareIconButton(
                        icon: Icons.close,
                        tooltip: 'Fermer',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                    child: Text('Des histoires gratuites, choisies pour débuter.', style: TextStyle(color: c.mute)),
                  ),
                  if (levels.length > 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final l in <Level?>[null, ...levels])
                            ChoiceChip(
                              label: Text(l?.label ?? 'Tout'),
                              selected: _filter == l,
                              onSelected: (_) => setState(() => _filter = l),
                            ),
                        ],
                      ),
                    ),
                  if (stories.isNotEmpty)
                    SectionTitle(
                      'Histoires',
                      trailing: Text('${stories.length}', style: TextStyle(color: c.mute, fontSize: 13)),
                    ),
                  for (final s in stories)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: _StoryCard(story: s, onTap: () => _openStory(s)),
                    ),
                  if (comics.isNotEmpty) const SectionTitle('Bientôt'),
                  for (final comic in comics)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: _ComicCard(comic: comic),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Color _levelColor(Level l) => switch (l) {
  Level.debutant => Pastel.mint,
  Level.debutantAvance => Pastel.sky,
  Level.avance => Pastel.lavender,
};

class _LevelBadge extends StatelessWidget {
  const _LevelBadge(this.level);

  final Level level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _levelColor(level),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Cartoon.of(context).line, width: 1.5),
    ),
    child: Text(
      level.label,
      style: const TextStyle(fontSize: 12, color: Pastel.ink, fontWeight: FontWeight.w700),
    ),
  );
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.onTap});

  final CatalogStory story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.title,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.ink),
                ),
                const SizedBox(height: 2),
                Text(story.titleFr, style: TextStyle(color: c.ink)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _LevelBadge(story.level),
                    Text('~${story.minutes} min', style: TextStyle(color: c.mute, fontSize: 12)),
                    Text(story.ai ? 'Écrite par IA' : story.author, style: TextStyle(color: c.mute, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: c.mute),
        ],
      ),
    );
  }
}

class _ComicCard extends StatelessWidget {
  const _ComicCard({required this.comic});

  final CatalogComic comic;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      dashed: true, // pas encore disponible
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comic.title,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink),
                ),
                Text(comic.titleFr, style: TextStyle(color: c.ink)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _LevelBadge(comic.level),
                    Text('${comic.author} · ${comic.license}', style: TextStyle(color: c.mute, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.schedule, color: c.mute),
        ],
      ),
    );
  }
}
