// Catalogue de contenus gratuits : histoires à lire tout de suite (dans
// l'appli) et BD à télécharger depuis leur site officiel.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../catalog/catalog.dart';
import '../catalog/pepper_carrot.dart';
import '../page_files.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import 'reader_screen.dart';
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

  Future<void> _openComic(CatalogComic comic) async {
    if (!comic.available) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${comic.titleFr} : bientôt disponible (${comic.license}).')));
      return;
    }
    final ep = await showModalBottomSheet<PepperEpisode>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EpisodePicker(credit: comic.credit),
    );
    if (ep == null || !mounted) return;
    await _downloadEpisode(ep);
  }

  /// Télécharge l'épisode, le range dans la Bibliothèque et l'ouvre.
  Future<void> _downloadEpisode(PepperEpisode ep) async {
    final title = 'Pepper&Carrot';
    final library = widget.data.library;
    final existing = library.mangas.where((m) => m.title == title && m.volume == ep.number).firstOrNull;
    if (existing != null && existing.pages.isNotEmpty) {
      await _read(existing.id);
      return;
    }
    final progress = ValueNotifier(0);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Épisode ${ep.number}'),
        content: ValueListenableBuilder(
          valueListenable: progress,
          builder: (context, done, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: done / ep.pages),
              const SizedBox(height: 10),
              Text('Téléchargement : $done / ${ep.pages} pages'),
            ],
          ),
        ),
      ),
    );
    try {
      final pages = await PepperCarrot().download(ep, onPage: (d) => progress.value = d);
      final manga = library.add(title, volume: ep.number, now: DateTime.now().toUtc());
      for (final bytes in pages) {
        manga.pages.add(await savePage(manga.id, bytes));
      }
      await saveLibrary(library);
      if (!mounted) return;
      Navigator.of(context).pop(); // la fenêtre de progression
      await _read(manga.id);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Téléchargement impossible : $e')));
    }
  }

  Future<void> _read(int mangaId) async {
    final manga = widget.data.library.byId(mangaId)!;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(data: widget.data, manga: manga, initialPage: manga.lastPage),
      ),
    );
  }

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
                    child: Text(
                      'Des histoires et des BD gratuites et légales, choisies pour débuter.',
                      style: TextStyle(color: c.mute),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final l in <Level?>[null, Level.debutant, Level.debutantAvance])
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
                  if (comics.isNotEmpty) const SectionTitle('BD et mangas'),
                  for (final comic in comics)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                      child: _ComicCard(comic: comic, onTap: () => _openComic(comic)),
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
  const _ComicCard({required this.comic, required this.onTap});

  final CatalogComic comic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      onTap: onTap,
      dashed: !comic.available,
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
                    Text(
                      comic.available ? '${comic.author} · ${comic.license}' : 'Bientôt',
                      style: TextStyle(color: c.mute, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(comic.available ? Icons.download_outlined : Icons.schedule, color: c.mute),
        ],
      ),
    );
  }
}

/// Liste des épisodes de Pepper&Carrot traduits en japonais.
class _EpisodePicker extends StatefulWidget {
  const _EpisodePicker({required this.credit});

  final String credit;

  @override
  State<_EpisodePicker> createState() => _EpisodePickerState();
}

class _EpisodePickerState extends State<_EpisodePicker> {
  late final Future<List<PepperEpisode>> _episodes = PepperCarrot().episodes();

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: FutureBuilder<List<PepperEpisode>>(
          future: _episodes,
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Liste indisponible (connexion internet ?) : ${snap.error}'),
              );
            }
            final eps = snap.data;
            if (eps == null) return const Center(child: CircularProgressIndicator());
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              children: [
                Text(
                  'Pepper&Carrot',
                  style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 20, color: c.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'BD en couleur, lue de gauche à droite. ${widget.credit}',
                  style: TextStyle(color: c.mute, fontSize: 12),
                ),
                const SizedBox(height: 8),
                for (final ep in eps)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: Pastel.yellow, child: Text('${ep.number}')),
                    title: Text(ep.englishTitle),
                    subtitle: Text('${ep.pages} pages'),
                    onTap: () => Navigator.pop(context, ep),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
