// L'écran principal : photographier une page, entourer une bulle, la lire.
//
// Étapes pour l'utilisateur :
//   1. « Photo » (appareil photo) ou « Galerie » (capture d'écran d'un manga numérique) ;
//   2. glisser le doigt pour tracer un cadre autour de la bulle ;
//   3. « Lire » : le serveur renvoie la phrase découpée en mots ;
//   4. appui sur un mot -> fiche avec lecture, sens, bouton « Ajouter ».

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client.dart';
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
  Rect? _box; // cadre de la bulle, en fractions (0 à 1) de la photo
  Offset? _dragStart;
  bool _loading = false;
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
      _box = null;
      _reading = null;
      _error = null;
    });
  }

  Future<void> _run(Future<Reading> Function(ApiClient) call) async {
    final settings = _settings;
    if (settings == null || !settings.isComplete) {
      await _openSettings();
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reading = await call(ApiClient(settings));
      if (mounted) setState(() => _reading = reading);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _read() => _run((api) => api.read(_photo!, _box ?? const Rect.fromLTRB(0, 0, 1, 1)));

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
          if (_error != null || _reading != null)
            Expanded(flex: 2, child: _buildResult()),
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
          'Photographie une page de ton manga,\npuis entoure une bulle avec le doigt.',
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
        onPanStart: (d) => setState(() {
          _dragStart = toFraction(d.localPosition);
          _box = null;
        }),
        onPanUpdate: (d) => setState(() {
          _box = Rect.fromPoints(_dragStart!, toFraction(d.localPosition));
        }),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(_photo!, fit: BoxFit.contain),
            CustomPaint(painter: _BoxPainter(_box, dest)),
          ],
        ),
      );
    });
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
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _photo == null || _loading ? null : _read,
                icon: const Icon(Icons.translate),
                label: Text(_box == null ? 'Lire toute l\'image' : 'Lire la bulle'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dessine le cadre de la bulle par-dessus la photo, et assombrit le reste.
class _BoxPainter extends CustomPainter {
  _BoxPainter(this.box, this.dest);

  final Rect? box; // en fractions de la photo
  final Rect dest; // où la photo est dessinée, en pixels d'écran

  @override
  void paint(Canvas canvas, Size size) {
    final b = box;
    if (b == null) return;
    final r = Rect.fromLTRB(
      dest.left + b.left * dest.width,
      dest.top + b.top * dest.height,
      dest.left + b.right * dest.width,
      dest.top + b.bottom * dest.height,
    );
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

  @override
  bool shouldRepaint(_BoxPainter old) => old.box != box || old.dest != dest;
}

