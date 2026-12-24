// « Trouver un manga » : on tape le titre français, Yonde donne le titre
// japonais (Wikidata) et les endroits où le lire, gratuitement ou en payant.
// Les liens s'ouvrent dans le navigateur intégré.

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../find/where_to_read.dart';
import '../find/wikidata.dart';
import '../ui/cartoon.dart';
import 'browser_screen.dart';

class FindMangaScreen extends StatefulWidget {
  const FindMangaScreen({super.key, this.wikidata});

  /// Remplacé dans les tests par une fausse API.
  final Wikidata? wikidata;

  @override
  State<FindMangaScreen> createState() => _FindMangaScreenState();
}

class _FindMangaScreenState extends State<FindMangaScreen> {
  late final _wikidata = widget.wikidata ?? Wikidata();
  final _query = TextEditingController();
  List<MangaHit>? _hits;
  String? _error;
  bool _busy = false;
  int _searchId = 0;

  static const _examples = ['One Piece', 'L’Attaque des Titans', 'Frieren', 'Yotsuba', 'Chi, une vie de chat'];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search([String? text]) async {
    if (text != null) _query.text = text;
    final q = _query.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    final id = ++_searchId;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hits = await _wikidata.search(q);
      if (!mounted || id != _searchId) return;
      setState(() => _hits = hits);
    } on WikidataException catch (e) {
      if (mounted && id == _searchId) setState(() => _error = e.message);
    } finally {
      if (mounted && id == _searchId) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final hits = _hits;
    final manga = hits?.where((h) => h.isManga).toList() ?? const [];
    final others = hits?.where((h) => !h.isManga).toList() ?? const [];
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              ScreenHeader(
                title: 'Trouver un manga',
                color: Pastel.sky,
                leading: [
                  SquareIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Titre en français, en japonais ou en romaji',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      tooltip: 'Chercher',
                      onPressed: _search,
                    ),
                    filled: true,
                    fillColor: c.card,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: CartoonBox(
                    child: Text(_error!, style: TextStyle(color: c.ink)),
                  ),
                ),
              if (hits == null && !_busy) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                  child: Text(
                    'Tape le titre que tu connais. Yonde trouve son nom japonais et te montre où lire les '
                    'premiers chapitres gratuitement, puis où acheter la suite.',
                    style: TextStyle(color: c.mute, height: 1.4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final e in _examples) ActionChip(label: Text(e), onPressed: () => _search(e))],
                  ),
                ),
              ],
              if (hits != null && !_busy && hits.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: CartoonBox(
                    child: Text(
                      'Rien trouvé. Essaie le titre original, ou une autre orthographe (« Shingeki no Kyojin »).',
                      style: TextStyle(color: c.ink),
                    ),
                  ),
                ),
              if (!_busy)
                for (final h in manga) _HitCard(hit: h, onTap: () => _showWhere(h)),
              if (!_busy && others.isNotEmpty) ...[
                const Padding(padding: EdgeInsets.fromLTRB(18, 22, 18, 0), child: SectionTitle('Autres résultats')),
                for (final h in others) _HitCard(hit: h, dim: true, onTap: () => _showWhere(h)),
              ],
              if (hits != null && hits.isNotEmpty && !_busy)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                  child: Text('Données : Wikidata (CC0).', style: TextStyle(color: c.mute, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showWhere(MangaHit hit) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _WhereSheet(hit: hit),
  );
}

class _HitCard extends StatelessWidget {
  const _HitCard({required this.hit, required this.onTap, this.dim = false});

  final MangaHit hit;
  final VoidCallback onTap;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final details = [
      if (hit.authors.isNotEmpty) hit.authors.take(2).join(', '),
      if (hit.year != null) '${hit.year}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Opacity(
        opacity: dim ? 0.7 : 1,
        child: CartoonBox(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hit.japanese ?? hit.title,
                style: TextStyle(fontFamily: 'Rounded', fontWeight: FontWeight.w800, fontSize: 22, color: c.ink),
              ),
              if (hit.japanese != null && hit.japanese != hit.title)
                Text(
                  hit.title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
                ),
              if (details.isNotEmpty) Text(details, style: TextStyle(color: c.mute, fontSize: 13)),
              if (hit.description.isNotEmpty)
                Text(
                  hit.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.mute, fontSize: 13),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WhereSheet extends StatelessWidget {
  const _WhereSheet({required this.hit});

  final MangaHit hit;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final links = whereToRead(hit);
    final title = searchTitle(hit);
    Widget link(ReadLink l) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: CartoonBox(
        color: l.free ? Pastel.mint : (l.file ? Pastel.yellow : Pastel.sky),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BrowserScreen(url: l.url, title: l.name),
            ),
          );
        },
        child: Row(
          children: [
            Icon(
              l.free ? Icons.menu_book_outlined : (l.file ? Icons.download_outlined : Icons.shopping_bag_outlined),
              color: Pastel.ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Pastel.ink),
                  ),
                  Text(l.note, style: const TextStyle(fontSize: 13, color: Pastel.ink)),
                ],
              ),
            ),
            const Icon(Icons.open_in_new, size: 18, color: Pastel.ink),
          ],
        ),
      ),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontFamily: 'Rounded', fontWeight: FontWeight.w800, fontSize: 24, color: c.ink),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copier le titre japonais',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: title));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titre copié.')));
                    }
                  },
                ),
              ],
            ),
            if (hit.reading != null) Text(hit.reading!, style: TextStyle(color: c.mute)),
            if (hit.publishers.isNotEmpty)
              Text('Éditeur : ${hit.publishers.join(', ')}', style: TextStyle(color: c.mute)),
            const SizedBox(height: 12),
            const SectionTitle('Lire gratuitement'),
            for (final l in links.where((l) => l.free)) link(l),
            const SizedBox(height: 16),
            const SectionTitle('Télécharger pour Yonde'),
            for (final l in links.where((l) => l.file)) link(l),
            const SizedBox(height: 16),
            const SectionTitle('Acheter (lecture dans l’appli de la boutique)'),
            for (final l in links.where((l) => !l.free && !l.file)) link(l),
            const SizedBox(height: 16),
            Text(
              'Les boutiques japonaises protègent leurs mangas : on les lit dans leur appli ou sur leur site. '
              'Si un site te donne un fichier sans protection (PDF, CBZ, EPUB, ZIP), ouvre-le avec Yonde ou partage-le pour l’importer.',
              style: TextStyle(color: c.mute, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
