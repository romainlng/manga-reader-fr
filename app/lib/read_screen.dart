// L'écran principal : photographier une page, toucher une bulle, la lire.
//
// Étapes pour l'utilisateur :
//   1. « Photo » (appareil photo) ou « Galerie » (capture d'écran d'un manga numérique) ;
//   2. le serveur détecte les bulles (POST /detect) : elles s'affichent
//      encadrées et numérotées dans l'ordre de lecture ;
//   3. toucher une bulle la lit (POST /read sur son cadre) ; « Bulle suivante »
//      lit la suivante dans l'ordre ;
//   4. appui sur un mot -> fiche avec lecture, sens, bouton « Ajouter ».
//
// Secours : si une bulle est manquée, on l'entoure du doigt puis « Lire le cadre ».
// Page voisine visible sur la photo : bouton « Choisir la page » (icône de
// recadrage), on entoure la page voulue, puis « Valider la page ». Les bulles
// sont alors cherchées dans cette page seulement.
// Il n'y a plus de « Lire toute l'image » : manga-ocr ne lit qu'un bloc de
// texte à la fois et invente une phrase face à une page entière.

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client.dart';
import 'bubbles.dart';
import 'reading.dart';
import 'settings.dart';
import 'settings_screen.dart';
import 'storage.dart';
import 'vocab_deck.dart';
import 'word_view.dart';

class ReadScreen extends StatefulWidget {
  const ReadScreen({super.key, required this.vocab});

  final VocabDeck vocab;

  @override
  State<ReadScreen> createState() => _ReadScreenState();
}

class _ReadScreenState extends State<ReadScreen> {
  ServerSettings? _settings;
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

  @override
  void initState() {
    super.initState();
    ServerSettings.load().then((s) => setState(() => _settings = s));
  }

  // ---------------------------------------------------------------- actions

  Future<void> _pick(ImageSource source) async {
    // maxWidth : une photo de 12 Mpx est réduite à 2400 px de large, assez
    // pour l'OCR et 5 fois plus rapide à envoyer.
    final file = await ImagePicker().pickImage(source: source, maxWidth: 2400, imageQuality: 90);
    if (file == null) return; // annulé
    final bytes = await file.readAsBytes();
    final decoded = await decodeImageFromList(bytes);
    setState(() {
      _photo = bytes;
      _photoSize = Size(decoded.width.toDouble(), decoded.height.toDouble());
      _bubbles = const [];
      _selected = null;
      _detected = false;
      _box = null;
      _page = null;
      _choosingPage = false;
      _reading = null;
      _error = null;
    });
    await _detect();
  }

  /// Appelle le serveur avec la barre de chargement ; renvoie null en cas d'erreur
  /// (le message est alors affiché).
  Future<T?> _call<T>(Future<T> Function(ApiClient) call) async {
    final settings = _settings;
    if (settings == null || !settings.isComplete) {
      await _openSettings();
      return null;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      return await call(ApiClient(settings));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      return null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<Reading> Function(ApiClient) call) async {
    final reading = await _call(call);
    if (reading != null && mounted) setState(() => _reading = reading);
  }

  /// Cherche les bulles, dans toute la photo ou dans la [page] choisie.
  Future<void> _detect({Rect? page}) async {
    final photo = _photo!;
    final detection = await _call((api) => api.detect(photo, page: page));
    if (detection == null || !mounted || photo != _photo) return; // autre photo entre-temps
    setState(() {
      _bubbles = detection.bubbles;
      _detected = true;
      _page = page;
      _choosingPage = false;
      _box = null;
      _selected = null;
      _reading = null;
    });
  }

  /// Bouton « Choisir la page » : le prochain cadre tracé au doigt sera la page.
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
    });
    _run((api) => api.read(_photo!, _bubbles[index].box));
  }

  /// Lit le cadre tracé à la main.
  void _readBox() {
    setState(() => _selected = null);
    _run((api) => api.read(_photo!, _box!));
  }

  /// Prochaine bulle à lire dans l'ordre, ou null si on est à la dernière.
  int? get _next {
    final next = _selected == null ? 0 : _selected! + 1;
    return next < _bubbles.length ? next : null;
  }

  Future<void> _editText() async {
    final controller = TextEditingController(text: _reading?.text ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Corriger le texte'),
        content: TextField(controller: controller, autofocus: true, maxLines: null),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Analyser'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text != null && text.isNotEmpty) await _run((api) => api.analyze(text));
  }

  Future<void> _openSettings() async {
    final s = await Navigator.of(context).push<ServerSettings>(MaterialPageRoute(
      builder: (_) => SettingsScreen(initial: _settings ?? const ServerSettings(baseUrl: '', apiKey: '')),
    ));
    if (s != null) setState(() => _settings = s);
  }

  void _showWord(Word word) {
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
            alreadyAdded: widget.vocab.contains(headword, reading),
            onAdd: entry == null
                ? null
                : () {
                    widget.vocab.add(
                      word: headword,
                      reading: reading,
                      meanings: [for (final s in entry.senses) s.glosses.join(' ; ')],
                      lang: entry.lang,
                      sentence: _reading?.text ?? '',
                      now: DateTime.now().toUtc(),
                    );
                    saveVocab(widget.vocab);
                    setSheetState(() {}); // le bouton passe à « Déjà ajouté »
                  },
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- affichage

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lire une bulle'),
        actions: [
          IconButton(
            tooltip: 'Taper un texte',
            icon: const Icon(Icons.keyboard),
            onPressed: _loading ? null : _editText,
          ),
          IconButton(
            tooltip: 'Serveur',
            icon: const Icon(Icons.settings),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(flex: 3, child: _photo == null ? _buildEmpty() : _buildPhoto()),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null || (_reading != null && !_choosingPage))
            Expanded(flex: 2, child: _buildResult())
          else if (_choosingPage || (_detected && !_loading))
            _buildHint(),
        ],
      ),
      bottomNavigationBar: _buildActions(),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'Photographie une page de ton manga :\nles bulles sont trouvées toutes seules,\ntouche celle que tu veux lire.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  Widget _buildPhoto() {
    return LayoutBuilder(builder: (context, constraints) {
      // Où la photo est-elle dessinée dans la zone disponible (BoxFit.contain) ?
      final area = Offset.zero & constraints.biggest;
      final fitted = applyBoxFit(BoxFit.contain, _photoSize!, area.size).destination;
      final dest = Alignment.center.inscribe(fitted, area);

      Offset toFraction(Offset p) => Offset(
            ((p.dx - dest.left) / dest.width).clamp(0.0, 1.0),
            ((p.dy - dest.top) / dest.height).clamp(0.0, 1.0),
          );

      return GestureDetector(
        // Toucher : lit la bulle sous le doigt.
        onTapUp: (d) {
          if (_loading || _choosingPage) return;
          final i = bubbleAt(_bubbles, toFraction(d.localPosition));
          if (i != null) _readBubble(i);
        },
        // Glisser : trace un cadre à la main (secours si une bulle est manquée).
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
            CustomPaint(painter: _OverlayPainter(
              page: _page,
              bubbles: _bubbles,
              selected: _selected,
              box: _box,
              dest: dest,
              color: Theme.of(context).colorScheme.primary,
            )),
          ],
        ),
      );
    });
  }

  /// Après la détection, avant toute lecture : combien de bulles, et quoi faire.
  Widget _buildHint() {
    final n = _bubbles.length;
    final text = _choosingPage
        ? 'Entoure du doigt la page à lire, puis « Valider la page ».'
        : n == 0
        ? 'Aucune bulle trouvée. Entoure un texte du doigt, puis « Lire le cadre ».'
        : '$n bulle${n > 1 ? 's' : ''} trouvée${n > 1 ? 's' : ''}. Touche une bulle pour la lire, '
            'ou entoure du doigt un texte oublié.';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(text, textAlign: TextAlign.center),
    );
  }

  Widget _buildResult() {
    final reading = _reading;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (reading != null) ...[
            Row(
              children: [
                Expanded(child: Text(reading.text, style: const TextStyle(fontSize: 16))),
                IconButton(
                  tooltip: 'Corriger le texte',
                  icon: const Icon(Icons.edit),
                  onPressed: _editText,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (reading.words.isEmpty)
              const Text('Aucun mot trouvé dans cette zone.')
            else
              SentenceView(words: reading.words, onTap: _showWord),
            const SizedBox(height: 12),
            Text(
              'Réponse en ${(reading.timingsMs['total'] ?? 0).round()} ms',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  /// Le gros bouton change selon la situation :
  /// cadre tracé à la main -> « Lire le cadre » ; bulles détectées -> « Bulle
  /// suivante » ; détection pas encore faite ou ratée -> « Trouver les bulles ».
  Widget _buildMainButton() {
    final busy = _photo == null || _loading;
    if (_choosingPage) {
      return FilledButton.icon(
        onPressed: busy || _box == null ? null : () => _detect(page: _box),
        icon: const Icon(Icons.check),
        label: const Text('Valider la page'),
      );
    }
    if (_box != null) {
      return FilledButton.icon(
        onPressed: busy ? null : _readBox,
        icon: const Icon(Icons.crop_free),
        label: const Text('Lire le cadre'),
      );
    }
    if (_bubbles.isNotEmpty) {
      final next = _next;
      return FilledButton.icon(
        onPressed: busy || next == null ? null : () => _readBubble(next),
        icon: const Icon(Icons.translate),
        label: Text(next == null
            ? 'Dernière bulle'
            : _selected == null
                ? 'Lire la bulle 1'
                : 'Bulle suivante (${next + 1}/${_bubbles.length})'),
      );
    }
    return FilledButton.icon(
      onPressed: busy || _detected ? null : _detect,
      icon: const Icon(Icons.search),
      label: const Text('Trouver les bulles'),
    );
  }

  Widget _buildActions() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Photo',
              icon: const Icon(Icons.photo_camera),
              onPressed: _loading ? null : () => _pick(ImageSource.camera),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Galerie',
              icon: const Icon(Icons.photo_library),
              onPressed: _loading ? null : () => _pick(ImageSource.gallery),
            ),
            const SizedBox(width: 8),
            // Rempli quand le mode « choisir la page » est actif.
            (_choosingPage ? IconButton.filled : IconButton.filledTonal)(
              tooltip: 'Choisir la page',
              icon: const Icon(Icons.crop),
              onPressed: _photo == null || _loading ? null : _toggleChoosePage,
            ),
            const SizedBox(width: 12),
            Expanded(child: _buildMainButton()),
          ],
        ),
      ),
    );
  }
}

/// Dessine par-dessus la photo : la page choisie (le reste est grisé), les
/// bulles détectées (numérotées), la bulle en cours de lecture, et le cadre
/// tracé à la main (le reste est assombri).
class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.page,
    required this.bubbles,
    required this.selected,
    required this.box,
    required this.dest,
    required this.color,
  });

  final Rect? page; // en fractions de la photo
  final List<Bubble> bubbles;
  final int? selected;
  final Rect? box; // en fractions de la photo
  final Rect dest; // où la photo est dessinée, en pixels d'écran
  final Color color;

  /// Fractions de la photo -> pixels de l'écran.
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
        Paint()..color = const Color(0x66FFFFFF), // page voisine délavée
      );
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
    }
    for (var i = 0; i < bubbles.length; i++) {
      _paintBubble(canvas, _toScreen(bubbles[i].box), i + 1, i == selected);
    }
    final b = box;
    if (b == null) return;
    final r = _toScreen(b);
    final shade = Path()
      ..addRect(Offset.zero & size)
      ..addRect(r)
      ..fillType = PathFillType.evenOdd; // tout sauf le cadre
    canvas.drawPath(shade, Paint()..color = const Color(0x88000000));
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.amber,
    );
  }

  /// Un cadre arrondi et une pastille numérotée en haut à droite (on lit
  /// de droite à gauche, l'œil arrive par là).
  void _paintBubble(Canvas canvas, Rect r, int number, bool isSelected) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(6));
    if (isSelected) canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 3 : 1.5
        ..color = isSelected ? color : color.withValues(alpha: 0.7),
    );
    const radius = 10.0;
    final center = Offset(r.right, r.top);
    canvas.drawCircle(center, radius, Paint()..color = color);
    final label = TextPainter(
      text: TextSpan(
        text: '$number',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.page != page ||
      old.bubbles != bubbles ||
      old.selected != selected ||
      old.box != box ||
      old.dest != dest ||
      old.color != color;
}

