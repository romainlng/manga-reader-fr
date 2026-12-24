// Écran de lecture : une page d'un manga de la bibliothèque, ses bulles
// détectées, et l'explication de la bulle touchée.
//
// Étapes pour l'utilisateur :
//   1. la page s'ouvre en grand ; les bulles sont détectées (detect) et,
//      si le réglage « Entourer les bulles » est actif, entourées et
//      numérotées dans l'ordre de lecture ;
//   2. on lit la page soi-même ; toucher une bulle la lit (read) : sa fiche
//      glisse du bas de l'écran, par-dessus la page (mots, kanji vert = déjà
//      appris / rouge = nouveau, grammaire). La page remonte pour que la
//      bulle reste visible au-dessus de la fiche. La traduction française
//      (translate) est demandée tout de suite, mais reste cachée jusqu'à ce
//      qu'on la touche ;
//   3. les flèches de la fiche passent à la bulle voisine ; on tire la fiche
//      vers le bas (ou la croix, ou le bouton retour) pour la fermer ;
//   4. on écarte deux doigts pour zoomer. Page entière, un glissement change
//      de page dans le sens japonais : vers la droite = page suivante (les
//      flèches du haut font la même chose).
//
// Le calcul se fait sur le téléphone (LocalEngine, v2) ou sur le serveur du
// PC (ApiClient, v1), selon le réglage « Calcul sur le téléphone ».
//
// Secours : « Choisir la page » (menu ⋮) si la page voisine apparaît sur la
// photo, puis « Taper un texte » si une bulle n'a pas été trouvée. (L'ancien
// « Lire le cadre », tracer une bulle au doigt, a été retiré le 20 déc.)

import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../app_data.dart';
import '../bubbles.dart';
import '../engine.dart';
import '../library.dart';
import '../local/local_engine.dart';
import '../page_files.dart';
import '../reading.dart';
import '../settings.dart';
import '../settings_screen.dart';
import '../sounds.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../ui/text_prompt.dart';
import '../word_view.dart';
import 'bubble_panel.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.data, required this.manga, required this.initialPage, this.engine});

  final AppData data;
  final Manga manga;
  final int initialPage;

  /// Remplace le calcul réel dans les tests.
  final ReadingEngine? engine;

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
  Rect? _box; // page tracée au doigt (« Choisir la page »), en fractions (0 à 1) de la photo
  Rect? _page; // page choisie (fractions), null = toute la photo
  bool _choosingPage = false; // le doigt trace-t-il la page (et non une bulle) ?
  Offset? _dragStart;
  bool _loading = false;
  // Numéro de la demande en cours. Tourner la page ou fermer la fiche le
  // change : un calcul lancé avant est alors ignoré quand il arrive, au lieu
  // d'afficher la bulle d'une autre page.
  int _job = 0;
  final _zoom = TransformationController();
  Offset _swipe = Offset.zero; // chemin du doigt depuis le début du geste
  bool _swiping = false; // un seul doigt, page entière
  bool _detected = false; // la détection a-t-elle déjà tourné sur cette photo ?
  String? _error;
  String? _pageError; // page illisible : le message prend la place de l'image
  Reading? _reading;
  Future<String>? _translation; // traduction de la bulle lue (cachée ou non)
  double? _detectMs; // temps de la détection des bulles (réglage Temps de calcul)
  double? _translateMs;
  // Hauteur de la fiche, en fraction de la zone sous la barre du haut
  // (0 = fermée). Sert à remonter la page pour garder la bulle visible.
  double _sheetExtent = 0;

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

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- pages

  Future<void> _loadPage() async {
    final path = _path;
    _job++;
    _loading = false;
    _zoom.value = Matrix4.identity();
    _manga
      ..lastPage = _pageIndex
      ..openedAt = DateTime.now().toUtc();
    saveLibrary(widget.data.library);
    final Uint8List bytes;
    final Size size;
    try {
      bytes = await File(path).readAsBytes();
      final decoded = await decodeImageFromList(bytes);
      size = Size(decoded.width.toDouble(), decoded.height.toDouble());
      decoded.dispose(); // ~50 Mo pour une photo : on ne garde que la taille
    } catch (e) {
      if (!mounted || path != _path) return;
      setState(() => _pageError = e is FileSystemException
          ? 'Page introuvable sur le téléphone.'
          : 'Cette image est abîmée ou dans un format que je ne sais pas lire. '
              'Tu peux la supprimer avec le menu ⋮.');
      return;
    }
    if (!mounted || path != _path) return; // page changée entre-temps
    final cached = _detectionCache[path];
    setState(() {
      _photo = bytes;
      _photoSize = size;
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
      _clearPage();
    });
    _loadPage();
  }

  /// Oublie tout de la page affichée, fiche comprise.
  void _clearPage() {
    _photo = null;
    _bubbles = const [];
    _page = null;
    _detected = false;
    _selected = null;
    _box = null;
    _choosingPage = false;
    _reading = null;
    _translation = null;
    _error = null;
    _pageError = null;
    _sheetExtent = 0;
  }

  /// Retire la page affichée du manga (photo floue, page en double…).
  Future<void> _deletePage() async {
    final path = _path;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer la page ${_pageIndex + 1} ?'),
        content: const Text('Elle sera effacée du téléphone. Les mots ajoutés à ta collection restent.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _job++;
    _manga.pages.remove(path);
    _manga.lastPage = _pageIndex.clamp(0, _manga.pages.isEmpty ? 0 : _manga.pages.length - 1);
    _detectionCache.remove(path);
    await saveLibrary(widget.data.library);
    await deletePage(path);
    if (!mounted) return;
    if (_manga.pages.isEmpty) return Navigator.pop(context);
    setState(() {
      _pageIndex = _manga.lastPage;
      _clearPage();
    });
    _loadPage();
  }

  // ---------------------------------------------------------------- calcul

  /// Le téléphone (v2) ou le serveur du PC (v1), selon le réglage. null si
  /// le serveur est choisi mais pas encore renseigné.
  ReadingEngine? get _engine {
    if (widget.engine != null) return widget.engine;
    if (widget.data.prefs.onDevice) return LocalEngine.instance;
    final settings = _settings;
    return settings != null && settings.isComplete ? ApiClient(settings) : null;
  }

  /// Lance un calcul avec la barre de chargement ; renvoie null en cas
  /// d'erreur (le message est alors affiché) ou si l'utilisateur est passé à
  /// autre chose entre-temps.
  Future<T?> _call<T>(Future<T> Function(ReadingEngine) call) async {
    final engine = _engine;
    if (engine == null) {
      setState(() => _error = 'Renseigne d\'abord l\'adresse du serveur et la clé (bouton ⚙), '
          'ou active « Calcul sur le téléphone » dans les réglages.');
      return null;
    }
    final job = ++_job;
    bool current() => mounted && job == _job;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await call(engine);
      return current() ? result : null;
    } on ApiException catch (e) {
      if (current()) setState(() => _error = e.message);
      return null;
    } catch (e) {
      // Erreur imprévue d'un modèle sur le téléphone : on l'affiche telle
      // quelle (utile pour la signaler) au lieu de planter.
      if (current()) setState(() => _error = 'Erreur pendant le calcul : $e');
      return null;
    } finally {
      if (current()) setState(() => _loading = false);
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
      if (_sheetExtent == 0) _sheetExtent = _sheetStart;
      _selected = index;
      _box = null;
      _reading = null;
      _translation = null;
    });
    _run((api) => api.read(_photo!, _bubbles[index].box));
  }

  int? get _next {
    final next = _selected == null ? 0 : _selected! + 1;
    return next < _bubbles.length ? next : null;
  }

  int? get _previous => _selected == null || _selected == 0 ? null : _selected! - 1;

  /// Ferme la fiche ; la bulle lue n'est plus surlignée.
  void _closePanel() {
    _job++; // une lecture encore en cours ne rouvrira pas la fiche
    setState(() {
      _loading = false;
      _reading = null;
      _translation = null;
      _error = null;
      _selected = null;
      _sheetExtent = 0;
    });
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
    ).then((_) {
      if (mounted) setState(() {});
    }); // les kanji ajoutés passent au vert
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
    if (added != null) sounds.play(Sfx.learned);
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

  // Tailles de la fiche, en fraction de la zone sous la barre du haut.
  static const _sheetStart = 0.55; // à l'ouverture
  static const _sheetMin = 0.12; // tirée plus bas : elle se ferme
  static const _sheetMax = 0.95; // tirée en haut : presque plein écran

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final prefs = widget.data.prefs;
    final showPanel = !_choosingPage && (_error != null || _reading != null || (_loading && _sheetExtent > 0));
    return PopScope(
      // Bouton (ou geste) retour : ferme d'abord la fiche, puis la page.
      canPop: !showPanel && !_choosingPage,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _choosingPage ? _toggleChoosePage() : _closePanel();
      },
      child: Scaffold(
      body: Halftone(
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(c),
              const SizedBox(height: 6),
              Expanded(
                child: Stack(
                  children: [
                    // La page prend toute la place : rien ne la coupe en deux.
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: c.line, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _photo == null
                              ? Center(
                                  child: _pageError == null
                                      ? const CircularProgressIndicator()
                                      : Padding(
                                          padding: const EdgeInsets.all(24),
                                          child: Text(
                                            _pageError!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(color: Pastel.ink, fontSize: 16),
                                          ),
                                        ),
                                )
                              : _buildPhoto(showPanel ? _sheetExtent : 0),
                        ),
                      ),
                    ),
                    if (_loading)
                      const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(color: Pastel.pink)),
                    // Consigne et bouton seulement quand il y a quelque chose
                    // à faire (page à choisir, aucune bulle…).
                    if (!showPanel) Positioned(left: 16, right: 16, bottom: 18, child: _buildHelp(c)),
                    if (showPanel)
                      NotificationListener<DraggableScrollableNotification>(
                        onNotification: (n) {
                          if (n.extent <= _sheetMin + 0.01) {
                            _closePanel(); // tirée tout en bas : fermée
                          } else if ((n.extent - _sheetExtent).abs() > 0.005) {
                            setState(() => _sheetExtent = n.extent);
                          }
                          return false;
                        },
                        child: DraggableScrollableSheet(
                          initialChildSize: _sheetStart,
                          minChildSize: _sheetMin,
                          maxChildSize: _sheetMax,
                          snap: true,
                          snapSizes: const [_sheetStart],
                          builder: (context, controller) => BubblePanel(
                            scrollController: controller,
                            reading: _reading,
                            error: _error,
                            loading: _loading,
                            furigana: prefs.furigana,
                            translation: _translation,
                            showTranslation: prefs.showTranslation,
                            timings: prefs.showTimings && _reading != null
                                ? timingLine(_reading!, detectMs: _detectMs, translateMs: _translateMs)
                                : null,
                            known: widget.data.knownKanjiSet,
                            number: _selected == null ? null : _selected! + 1,
                            total: _bubbles.length,
                            onWord: _showWord,
                            onAddWords: _addWords,
                            onEdit: _editText,
                            onClose: _closePanel,
                            onPrevious: _previous == null ? null : () => _readBubble(_previous!),
                            onNext: _next == null || _selected == null ? null : () => _readBubble(_next!),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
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
              'delete' => _deletePage(),
              'outline' => setState(() => widget.data.prefs.setShowBubbles(!widget.data.prefs.showBubbles)),
              _ => _openServerSettings(),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'crop', child: Text(_choosingPage ? 'Annuler le choix de page' : 'Choisir la page (page voisine visible)')),
              CheckedPopupMenuItem(
                value: 'outline',
                checked: widget.data.prefs.showBubbles,
                child: const Text('Entourer les bulles'),
              ),
              const PopupMenuItem(value: 'detect', child: Text('Chercher à nouveau les bulles')),
              const PopupMenuItem(value: 'type', child: Text('Taper un texte')),
              const PopupMenuItem(value: 'delete', child: Text('Supprimer cette page')),
              if (serverModeAvailable) const PopupMenuItem(value: 'server', child: Text('Serveur')),
            ],
          ),
        ],
      ),
    );
  }

  /// La page, et par-dessus les bulles. [sheet] = hauteur de la fiche
  /// ouverte (fraction de l'écran, 0 = fermée) : la page remonte alors juste
  /// assez pour que la bulle lue reste visible au-dessus de la fiche.
  Widget _buildPhoto(double sheet) {
    return LayoutBuilder(builder: (context, constraints) {
      final area = Offset.zero & constraints.biggest;
      final fitted = applyBoxFit(BoxFit.contain, _photoSize!, area.size).destination;
      final dest = Alignment.center.inscribe(fitted, area);
      final target = _selected != null ? _bubbles[_selected!].box : null;
      // Page zoomée : où est-elle vraiment à l'écran ?
      final zoomed = MatrixUtils.transformRect(_zoom.value, dest);
      final shift = target == null ? 0.0 : pageShift(target, zoomed, visibleHeight: area.height * (1 - sheet));

      Offset toFraction(Offset p) => Offset(
            ((p.dx - dest.left) / dest.width).clamp(0.0, 1.0),
            ((p.dy - dest.top) / dest.height).clamp(0.0, 1.0),
          );

      return Transform.translate(
        offset: Offset(0, -shift),
        child: InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: 5,
        // Pendant « Choisir la page », le doigt trace un cadre.
        panEnabled: !_choosingPage,
        scaleEnabled: !_choosingPage,
        onInteractionStart: (d) {
          _swipe = Offset.zero;
          _swiping = d.pointerCount == 1 && sheet == 0 && !_choosingPage && _zoom.value.getMaxScaleOnAxis() < 1.05;
        },
        onInteractionUpdate: (d) {
          if (d.pointerCount > 1) _swiping = false; // zoom, pas glissement
          _swipe += d.focalPointDelta;
        },
        onInteractionEnd: (d) {
          if (!_swiping) return;
          _swiping = false;
          final turn = pageTurn(_swipe, d.velocity.pixelsPerSecond.dx, area.width);
          if (turn != 0) _goTo(_pageIndex + turn);
        },
        child: GestureDetector(
        onTapUp: (d) {
          if (_loading || _choosingPage) return;
          final i = bubbleAt(_bubbles, toFraction(d.localPosition));
          if (i != null) _readBubble(i);
        },
        // Tracer au doigt ne sert qu'à choisir la page : le reste du temps,
        // le geste revient à InteractiveViewer (zoom, page suivante).
        onPanStart: !_choosingPage
            ? null
            : (d) => setState(() {
                  _dragStart = toFraction(d.localPosition);
                  _box = null;
                }),
        onPanUpdate: !_choosingPage
            ? null
            : (d) => setState(() {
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
              outlines: widget.data.prefs.showBubbles,
            )),
          ],
        ),
        ),
        ),
      );
    });
  }

  /// Consigne flottante en bas de la page, avec un bouton quand il faut agir.
  /// Rien du tout quand les bulles sont trouvées : la page reste dégagée.
  Widget _buildHelp(Cartoon c) {
    if (_pageError != null) return const SizedBox.shrink();
    final busy = _photo == null || _loading;
    final String? text;
    Widget? button;
    if (_choosingPage) {
      text = 'Entoure du doigt la page à lire.';
      button = CartoonButton(
        label: 'Valider la page',
        icon: Icons.check,
        onPressed: busy || _box == null ? null : () => _detect(page: _box),
      );
    } else if (!_detected) {
      text = _loading ? 'Je cherche les bulles…' : null;
      if (!_loading) {
        button = CartoonButton(label: 'Trouver les bulles', icon: Icons.search, onPressed: busy ? null : () => _detect());
      }
    } else if (_bubbles.isEmpty) {
      text = 'Aucune bulle trouvée sur cette page.';
      button = CartoonButton(label: 'Taper un texte', icon: Icons.keyboard_outlined, onPressed: busy ? null : _editText);
    } else {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (text != null)
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: c.card.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.line, width: 1.5),
              ),
              child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.ink, fontWeight: FontWeight.w700)),
            ),
          ),
        if (text != null && button != null) const SizedBox(height: 10),
        ?button,
      ],
    );
  }
}

/// Le glissement [path] change-t-il de page ? 1 = suivante, -1 = précédente,
/// 0 = non. Sens japonais : la page suivante est à gauche, on la tire vers la
/// droite. Il faut un quart de la [width], ou un geste vif, et plus large que
/// haut.
int pageTurn(Offset path, double velocity, double width) {
  if (path.dx.abs() < 24 || path.dx.abs() < 1.5 * path.dy.abs()) return 0;
  final flick = velocity.abs() > 400 && velocity.sign == path.dx.sign;
  if (path.dx.abs() < width / 4 && !flick) return 0;
  return path.dx > 0 ? 1 : -1;
}

/// De combien remonter la page (en pixels) pour que la bulle [bubble]
/// (fractions de la photo) reste visible au-dessus de la fiche, qui ne laisse
/// voir que les [visibleHeight] premiers pixels de la zone. On ne remonte
/// jamais au point de cacher le haut de la bulle.
double pageShift(Rect bubble, Rect dest, {required double visibleHeight, double margin = 12}) {
  final top = dest.top + bubble.top * dest.height;
  final bottom = dest.top + bubble.bottom * dest.height;
  final needed = bottom + margin - visibleHeight;
  if (needed <= 0) return 0;
  return needed.clamp(0.0, (top - margin).clamp(0.0, double.infinity));
}

/// Dessine par-dessus la photo : la page choisie (le reste est délavé), les
/// bulles détectées (numérotées, si le réglage « Entourer les bulles » est
/// actif), la bulle lue (surlignée en jaune), et la page en train d'être
/// tracée au doigt (« Choisir la page » : le reste est assombri).
class OverlayPainter extends CustomPainter {
  OverlayPainter({
    required this.page,
    required this.bubbles,
    required this.selected,
    required this.box,
    required this.dest,
    this.outlines = true,
  });

  final Rect? page; // en fractions de la photo
  final List<Bubble> bubbles;
  final int? selected;
  final Rect? box; // en fractions de la photo
  final Rect dest; // où la photo est dessinée, en pixels d'écran
  // Entourer toutes les bulles (réglage) ? Sinon seule la bulle lue l'est.
  final bool outlines;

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
      if (!outlines && i != selected) continue;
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
      old.page != page || old.bubbles != bubbles || old.selected != selected || old.box != box || old.dest != dest || old.outlines != outlines;
}
