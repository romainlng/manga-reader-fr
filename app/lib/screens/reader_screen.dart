// Écran de lecture : une page d'un manga de la bibliothèque, ses bulles
// détectées, et l'explication de la bulle touchée.
//
// Étapes pour l'utilisateur :
//   1. la page s'ouvre ; les bulles sont détectées (detect), elles
//      s'affichent numérotées dans l'ordre de lecture ;
//   2. toucher une bulle la lit (read) : le panneau du bas explique ses
//      mots, ses kanji (vert = déjà appris, rouge = nouveau) et sa grammaire ;
//      la traduction française (translate) est demandée tout de suite,
//      mais reste cachée jusqu'à ce qu'on la touche ;
//
// Le calcul se fait sur le téléphone (LocalEngine, v2) ou sur le serveur du
// PC (ApiClient, v1), selon le réglage « Calcul sur le téléphone ».
//   3. « Bulle suivante » lit la suivante ; les flèches du haut changent de page.
//
// Secours (repris de l'ancien écran « Lire ») : entourer du doigt une bulle
// manquée puis « Lire le cadre » ; « Choisir la page » (icône de recadrage)
// si la page voisine apparaît sur la photo.

import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../app_data.dart';
import '../bubbles.dart';
import '../engine.dart';
import '../library.dart';
import '../local/local_engine.dart';
import '../reading.dart';
import '../settings.dart';
import '../settings_screen.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../ui/text_prompt.dart';
import '../word_view.dart';
import 'bubble_panel.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.data, required this.manga, required this.initialPage});

  final AppData data;
  final Manga manga;
  final int initialPage;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

/// Bulles déjà détectées, par chemin de page : revenir sur une page ne
/// redemande rien au serveur (tant que l'appli reste ouverte).
final Map<String, (List<Bubble>, Rect?)> _detectionCache = {};

class _ReaderScreenState extends State<ReaderScreen> {
  ServerSettings? _settings;
  late int _pageIndex;
  Uint8List? _photo;
  Size? _photoSize; // taille de la photo en pixels
  List<Bubble> _bubbles = const []; // bulles détectées, dans l'ordre de lecture
  int? _selected; // numéro de la bulle lue (index dans _bubbles)
  Rect? _box; // cadre tracé à la main, en fractions (0 à 1) de la photo
  Rect? _page; // page choisie (fractions), null = toute la photo
  bool _choosingPage = false; // le doigt trace-t-il la page (et non une bulle) ?
  Offset? _dragStart;
  bool _loading = false;
  bool _detected = false; // la détection a-t-elle déjà tourné sur cette photo ?
  String? _error;
  Reading? _reading;
  Future<String>? _translation; // traduction de la bulle lue (cachée ou non)
  double? _detectMs; // temps de la détection des bulles (réglage Temps de calcul)
  double? _translateMs;

  Manga get _manga => widget.manga;
  String get _path => _manga.pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    _pageIndex = widget.initialPage.clamp(0, _manga.pages.length - 1);
    ServerSettings.load().then((s) {
      if (!mounted) return;
      setState(() => _settings = s);
      _loadPage();
    });
  }

  // ---------------------------------------------------------------- pages

  Future<void> _loadPage() async {
    final path = _path;
    _manga
      ..lastPage = _pageIndex
      ..openedAt = DateTime.now().toUtc();
    saveLibrary(widget.data.library);
    final Uint8List bytes;
    try {
      bytes = await File(path).readAsBytes();
    } on FileSystemException {
      setState(() => _error = 'Page introuvable sur le téléphone.');
      return;
    }
    final decoded = await decodeImageFromList(bytes);
    if (!mounted || path != _path) return; // page changée entre-temps
    final cached = _detectionCache[path];
    setState(() {
      _photo = bytes;
      _photoSize = Size(decoded.width.toDouble(), decoded.height.toDouble());
      _bubbles = cached?.$1 ?? const [];
      _page = cached?.$2;
      _detected = cached != null;
      _selected = null;
      _box = null;
      _choosingPage = false;
      _reading = null;
      _translation = null;
      _error = null;
    });
    if (cached == null) await _detect();
  }

  void _goTo(int index) {
    if (index < 0 || index >= _manga.pages.length || index == _pageIndex) return;
    setState(() {
      _pageIndex = index;
      _photo = null;
    });
    _loadPage();
  }

  // ---------------------------------------------------------------- calcul

  /// Le téléphone (v2) ou le serveur du PC (v1), selon le réglage. null si
  /// le serveur est choisi mais pas encore renseigné.
  ReadingEngine? get _engine {
    if (widget.data.prefs.onDevice) return LocalEngine.instance;
    final settings = _settings;
    return settings != null && settings.isComplete ? ApiClient(settings) : null;
  }

  /// Lance un calcul avec la barre de chargement ; renvoie null en cas
  /// d'erreur (le message est alors affiché).
  Future<T?> _call<T>(Future<T> Function(ReadingEngine) call) async {
    final engine = _engine;
    if (engine == null) {
      setState(() => _error = 'Renseigne d\'abord l\'adresse du serveur et la clé (bouton ⚙), '
          'ou active « Calcul sur le téléphone » dans les réglages.');
      return null;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      return await call(engine);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      return null;
    } catch (e) {
      // Erreur imprévue d'un modèle sur le téléphone : on l'affiche telle
      // quelle (utile pour la signaler) au lieu de planter.
      if (mounted) setState(() => _error = 'Erreur pendant le calcul : $e');
      return null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<Reading> Function(ReadingEngine) call) async {
    setState(() => _translation = null);
    final reading = await _call(call);
    if (reading != null && mounted) {
      setState(() {
        _reading = reading;
        _translation = _translate(reading);
      });
    }
  }

  /// Demande la traduction dès la lecture : elle est prête quand on la révèle.
  Future<String>? _translate(Reading reading) {
    final engine = _engine;
    if (engine == null || reading.words.isEmpty) return null;
    // ..ignore() : une erreur (serveur coupé…) ne plante pas l'appli si la
    // traduction n'est jamais révélée ; la carte l'affiche sinon.
    final watch = Stopwatch()..start();
    _translateMs = null;
    final future = engine.translate(reading.text);
    future.then((_) {
      if (mounted && identical(_translation, future)) {
        setState(() => _translateMs = watch.elapsedMicroseconds / 1000);
      }
    }).ignore();
    return future..ignore();
  }

  /// Cherche les bulles, dans toute la photo ou dans la [page] choisie.
  Future<void> _detect({Rect? page}) async {
    final photo = _photo;
    if (photo == null) return;
    final path = _path;
    final detection = await _call((api) => api.detect(photo, page: page));
    if (detection == null || !mounted || photo != _photo) return; // autre page entre-temps
    _detectionCache[path] = (detection.bubbles, page);
    _detectMs = detection.timingsMs['total'];
    setState(() {
      _bubbles = detection.bubbles;
      _detected = true;
      _page = page;
      _choosingPage = false;
      _box = null;
      _selected = null;
      _reading = null;
      _translation = null;
    });
  }

  void _toggleChoosePage() {
    setState(() {
      _choosingPage = !_choosingPage;
      _box = null;
      _error = null;
    });
  }

  /// Lit la bulle numéro [index] (0 = la première dans l'ordre de lecture).
  void _readBubble(int index) {
    setState(() {
      _selected = index;
      _box = null;
      _reading = null;
      _translation = null;
    });
    _run((api) => api.read(_photo!, _bubbles[index].box));
  }

  void _readBox() {
    setState(() => _selected = null);
    _run((api) => api.read(_photo!, _box!));
  }

  int? get _next {
    final next = _selected == null ? 0 : _selected! + 1;
    return next < _bubbles.length ? next : null;
  }

  Future<void> _editText() async {
    final text = (await showTextPrompt(
      context,
      title: 'Corriger le texte',
      confirm: 'Analyser',
      fields: [promptField(initial: _reading?.text ?? '', maxLines: null)],
    ))?.single;
    if (text != null && text.isNotEmpty) await _run((api) => api.analyze(text));
  }

  Future<void> _openServerSettings() async {
    final s = await Navigator.of(context).push<ServerSettings>(MaterialPageRoute(
      builder: (_) => SettingsScreen(initial: _settings ?? const ServerSettings(baseUrl: '', apiKey: '')),
    ));
    if (s != null) {
      setState(() => _settings = s);
      if (!_detected) _detect();
    }
  }

  void _showWord(Word word) {
    final vocab = widget.data.vocab;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final entry = word.found ? word.entries.first : null;
          final reading = entry?.kana.first ?? word.reading;
          final headword = entry?.headword ?? word.base;
          return WordSheet(
            word: word,
            alreadyAdded: vocab.contains(headword, reading),
            onAdd: entry == null
                ? null
                : () {
                    _addWord(word);
                    setSheetState(() {}); // le bouton passe à « Déjà ajouté »
                  },
          );
        },
      ),
    ).then((_) => setState(() {})); // les kanji ajoutés passent au vert
  }

  /// Ajoute un mot à la collection (révision FSRS). Renvoie false s'il y était.
  bool _addWord(Word word) {
    final entry = word.found ? word.entries.first : null;
    if (entry == null) return false;
    final added = widget.data.vocab.add(
      word: entry.headword,
      reading: entry.kana.first,
      meanings: [for (final s in entry.senses) s.glosses.join(' ; ')],
      lang: entry.lang,
      sentence: _reading?.text ?? '',
      now: DateTime.now().toUtc(),
    );
    saveVocab(widget.data.vocab);
    return added != null;
  }

  void _addWords(List<Word> words) {
    final n = words.where(_addWord).length;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(n == 0 ? 'Déjà dans ta collection.' : '$n mot${n > 1 ? 's' : ''} ajouté${n > 1 ? 's' : ''} à ta collection.'),
    ));
  }

  // ---------------------------------------------------------------- affichage

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final showPanel = _error != null || (_reading != null && !_choosingPage) || (_loading && _selected != null);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(c),
              const SizedBox(height: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: c.line, width: 2.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _photo == null
                        ? const Center(child: CircularProgressIndicator())
                        : _buildPhoto(),
                  ),
                ),
              ),
              if (_loading) const LinearProgressIndicator(color: Pastel.pink),
              if (showPanel)
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.46,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    child: BubblePanel(
                      reading: _reading,
                      error: _error,
                      loading: _loading,
                      furigana: widget.data.prefs.furigana,
                      translation: _translation,
                      showTranslation: widget.data.prefs.showTranslation,
                      timings: widget.data.prefs.showTimings && _reading != null
                          ? timingLine(_reading!, detectMs: _detectMs, translateMs: _translateMs)
                          : null,
                      known: widget.data.knownKanjiSet,
                      number: _selected == null ? null : _selected! + 1,
                      total: _bubbles.length,
                      onWord: _showWord,
                      onAddWords: _addWords,
                      onEdit: _editText,
                      onClose: () => setState(() {
                        _reading = null;
                        _translation = null;
                        _error = null;
                      }),
                      bottom: _buildActions(),
                    ),
                  ),
                )
              else ...[
                _buildHint(c),
                Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: _buildActions()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(Cartoon c) {
    final n = _manga.pages.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Row(
        children: [
          SquareIconButton(
            icon: Icons.arrow_back,
            tooltip: 'Retour à la bibliothèque',
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Text(_manga.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 16, color: c.ink)),
                Text('Tome ${_manga.volume} · page ${_pageIndex + 1} / $n',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: c.mute)),
              ],
            ),
          ),
          // Sens de lecture japonais : la page suivante est à gauche.
          IconButton(
            tooltip: 'Page suivante',
            icon: const Icon(Icons.chevron_left, size: 30),
            onPressed: _pageIndex + 1 < n ? () => _goTo(_pageIndex + 1) : null,
          ),
          IconButton(
            tooltip: 'Page précédente',
            icon: const Icon(Icons.chevron_right, size: 30),
            onPressed: _pageIndex > 0 ? () => _goTo(_pageIndex - 1) : null,
          ),
          PopupMenuButton<String>(
            tooltip: 'Plus',
            icon: const Icon(Icons.more_vert),
            onSelected: (v) => switch (v) {
              'crop' => _toggleChoosePage(),
              'type' => _editText(),
              'detect' => _detect(page: _page),
              _ => _openServerSettings(),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'crop', child: Text(_choosingPage ? 'Annuler le choix de page' : 'Choisir la page (page voisine visible)')),
              const PopupMenuItem(value: 'detect', child: Text('Chercher à nouveau les bulles')),
              const PopupMenuItem(value: 'type', child: Text('Taper un texte')),
              const PopupMenuItem(value: 'server', child: Text('Serveur')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    return LayoutBuilder(builder: (context, constraints) {
      final area = Offset.zero & constraints.biggest;
      final fitted = applyBoxFit(BoxFit.contain, _photoSize!, area.size).destination;
      final dest = Alignment.center.inscribe(fitted, area);

      Offset toFraction(Offset p) => Offset(
            ((p.dx - dest.left) / dest.width).clamp(0.0, 1.0),
            ((p.dy - dest.top) / dest.height).clamp(0.0, 1.0),
          );

      return GestureDetector(
        onTapUp: (d) {
          if (_loading || _choosingPage) return;
          final i = bubbleAt(_bubbles, toFraction(d.localPosition));
          if (i != null) _readBubble(i);
        },
        onPanStart: (d) => setState(() {
          _dragStart = toFraction(d.localPosition);
          _box = null;
          _selected = null;
        }),
        onPanUpdate: (d) => setState(() {
          _box = Rect.fromPoints(_dragStart!, toFraction(d.localPosition));
        }),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(_photo!, fit: BoxFit.contain),
            CustomPaint(painter: OverlayPainter(
              page: _page,
              bubbles: _bubbles,
              selected: _selected,
              box: _box,
              dest: dest,
            )),
          ],
        ),
      );
    });
  }

  Widget _buildHint(Cartoon c) {
    final n = _bubbles.length;
    final String text;
    if (_choosingPage) {
      text = 'Entoure du doigt la page à lire, puis « Valider la page ».';
    } else if (!_detected) {
      text = _loading ? 'Je cherche les bulles…' : 'Touche « Trouver les bulles ».';
    } else if (n == 0) {
      text = 'Aucune bulle trouvée. Entoure un texte du doigt, puis « Lire le cadre ».';
    } else {
      text = '$n bulle${n > 1 ? 's' : ''}. Touche une bulle pour la lire.';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
    );
  }

  /// Le gros bouton change selon la situation, comme dans l'ancien écran.
  Widget _buildActions() {
    final busy = _photo == null || _loading;
    final Widget main;
    if (_choosingPage) {
      main = CartoonButton(
        label: 'Valider la page',
        icon: Icons.check,
        onPressed: busy || _box == null ? null : () => _detect(page: _box),
      );
    } else if (_box != null) {
      main = CartoonButton(label: 'Lire le cadre', icon: Icons.crop_free, onPressed: busy ? null : _readBox);
    } else if (_bubbles.isNotEmpty) {
      final next = _next;
      main = CartoonButton(
        label: next == null
            ? 'Dernière bulle'
            : _selected == null
                ? 'Lire la bulle 1'
                : 'Bulle suivante →',
        onPressed: busy || next == null ? null : () => _readBubble(next),
      );
    } else {
      main = CartoonButton(
        label: 'Trouver les bulles',
        icon: Icons.search,
        onPressed: busy || _detected ? null : () => _detect(),
      );
    }
    final prev = _selected == null || _selected == 0 ? null : _selected! - 1;
    return Row(
      children: [
        SquareIconButton(
          icon: Icons.arrow_back,
          tooltip: 'Bulle précédente',
          onPressed: busy || prev == null ? null : () => _readBubble(prev),
        ),
        const SizedBox(width: 10),
        Expanded(child: main),
      ],
    );
  }
}

/// Dessine par-dessus la photo : la page choisie (le reste est délavé), les
/// bulles détectées (numérotées), la bulle lue (surlignée en jaune), et le
/// cadre tracé à la main (le reste est assombri).
class OverlayPainter extends CustomPainter {
  OverlayPainter({
    required this.page,
    required this.bubbles,
    required this.selected,
    required this.box,
    required this.dest,
  });

  final Rect? page; // en fractions de la photo
  final List<Bubble> bubbles;
  final int? selected;
  final Rect? box; // en fractions de la photo
  final Rect dest; // où la photo est dessinée, en pixels d'écran

  Rect _toScreen(Rect b) => Rect.fromLTRB(
        dest.left + b.left * dest.width,
        dest.top + b.top * dest.height,
        dest.left + b.right * dest.width,
        dest.top + b.bottom * dest.height,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final p = page;
    if (p != null) {
      final r = _toScreen(p);
      canvas.drawPath(
        Path()
          ..addRect(Offset.zero & size)
          ..addRect(r)
          ..fillType = PathFillType.evenOdd,
        Paint()..color = const Color(0x66FFFFFF),
      );
      canvas.drawRect(r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Pastel.ink);
    }
    for (var i = 0; i < bubbles.length; i++) {
      _paintBubble(canvas, _toScreen(bubbles[i].box), i + 1, i == selected);
    }
    final b = box;
    if (b == null) return;
    final r = _toScreen(b);
    canvas.drawPath(
      Path()
        ..addRect(Offset.zero & size)
        ..addRect(r)
        ..fillType = PathFillType.evenOdd,
      Paint()..color = const Color(0x88000000),
    );
    canvas.drawRect(r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Pastel.yellow);
  }

  void _paintBubble(Canvas canvas, Rect r, int number, bool isSelected) {
    final rr = RRect.fromRectAndRadius(r.inflate(isSelected ? 3 : 0), const Radius.circular(10));
    if (isSelected) {
      // Halo jaune cerné de noir, comme dans la maquette.
      canvas.drawRRect(rr.inflate(4), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Pastel.yellow);
    }
    canvas.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSelected ? 3 : 2
      ..color = isSelected ? Pastel.ink : Pastel.ink.withValues(alpha: 0.55));
    const radius = 11.0;
    final center = Offset(r.right, r.top);
    canvas.drawCircle(center, radius, Paint()..color = isSelected ? Pastel.pink : Pastel.yellow);
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Pastel.ink);
    final label = TextPainter(
      text: TextSpan(
        text: '$number',
        style: const TextStyle(color: Pastel.ink, fontSize: 11, fontWeight: FontWeight.w800, fontFamily: bodyFont),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
  }

  @override
  bool shouldRepaint(OverlayPainter old) =>
      old.page != page || old.bubbles != bubbles || old.selected != selected || old.box != box || old.dest != dest;
}
