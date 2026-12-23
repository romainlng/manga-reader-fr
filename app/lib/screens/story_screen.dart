// Lecture d'une histoire du catalogue (texte, pas d'image ni d'OCR).
//
// Quatre écritures au choix (かな / Mes 漢字 / 漢字 1 / 原文), voir catalog.dart.
// « Mes 漢字 » (par défaut) n'écrit en kanji que ceux appris dans les leçons
// de l'onglet Cours : l'histoire grandit avec l'élève. Toucher
// une phrase l'analyse comme une bulle de manga : mots, lectures, sens,
// traduction, ajout à la collection. Le découpage et la traduction passent par
// le même moteur que la lecture des mangas (téléphone ou serveur du PC).

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../app_data.dart';
import '../catalog/catalog.dart';
import '../engine.dart';
import '../local/local_engine.dart';
import '../reading.dart';
import '../settings.dart';
import '../sounds.dart';
import '../storage.dart';
import '../ui/cartoon.dart';
import '../word_view.dart';

/// Histoires déjà ouvertes, gardées en mémoire.
final storyCache = <String, Story>{};

Future<Story> loadStory(String id) async => storyCache[id] ??= Story.fromJson(
  jsonDecode(await rootBundle.loadString('assets/catalog/stories/$id.json')) as Map<String, dynamic>,
);

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.data, required this.entry});

  final AppData data;
  final CatalogStory entry;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  late Story? _story = storyCache[widget.entry.id];
  String? _error;
  Script _script = Script.mine;
  (int, int)? _selected; // (paragraphe, phrase) touchée
  ServerSettings? _settings;

  @override
  void initState() {
    super.initState();
    if (_story == null) {
      loadStory(widget.entry.id).then(
        (s) => mounted ? setState(() => _story = s) : null,
        onError: (Object e) => mounted ? setState(() => _error = 'Histoire illisible : $e') : null,
      );
    }
    ServerSettings.load().then((s) => _settings = s);
  }

  ReadingEngine? get _engine {
    if (widget.data.prefs.onDevice) return LocalEngine.instance;
    final s = _settings;
    return s != null && s.isComplete ? ApiClient(s) : null;
  }

  Future<void> _openSentence(int p, int i) async {
    final sentence = _story!.paragraphs[p][i];
    setState(() => _selected = (p, i));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SentenceSheet(text: sentenceText(sentence), engine: _engine, data: widget.data),
    );
    if (mounted) setState(() => _selected = null);
  }

  void _showCredits() {
    final e = widget.entry;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crédits'),
        content: SingleChildScrollView(
          child: Text(
            [
              e.credit,
              'Licence : ${e.license}.',
              if (e.sourceUrl != null) 'Source : ${e.sourceUrl}',
              if (_story?.notice case final n?) '\n$n',
            ].join('\n'),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
      ),
    );
  }

  /// « Tu connais 5 des 12 kanji de cette histoire. »
  String _knownLine(Story story) {
    final all = storyKanji(story);
    final known = all.intersection(widget.data.course.learnedKanji).length;
    if (all.isEmpty) return 'Cette histoire est tout en kana.';
    if (known == 0) return 'Aucun kanji appris pour l’instant : tout est en kana (leçons dans l’onglet Cours).';
    return 'Tu connais $known des ${all.length} kanji de cette histoire.';
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final story = _story;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry.title),
        actions: [IconButton(onPressed: _showCredits, icon: const Icon(Icons.info_outline), tooltip: 'Crédits')],
      ),
      body: Halftone(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: SegmentedButton<Script>(
                  segments: [
                    for (final s in Script.values) ButtonSegment(value: s, label: Text(s.short), tooltip: s.label),
                  ],
                  selected: {_script},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _script = v.first),
                ),
              ),
              Text(
                [
                  if (story != null && _script == Script.mine) _knownLine(story),
                  'Touche une phrase pour la lire en détail.',
                ].join('\n'),
                textAlign: TextAlign.center,
                style: TextStyle(color: c.mute, fontSize: 13),
              ),
              Expanded(
                child: _error != null
                    ? Center(child: Text(_error!))
                    : story == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                        children: [
                          if (widget.entry.ai)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Histoire écrite par une IA pour débutants.',
                                style: TextStyle(color: c.mute, fontSize: 13, fontStyle: FontStyle.italic),
                              ),
                            ),
                          CartoonBox(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var p = 0; p < story.paragraphs.length; p++)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.end,
                                      children: [
                                        for (var i = 0; i < story.paragraphs[p].length; i++)
                                          _SentenceText(
                                            sentence: story.paragraphs[p][i],
                                            script: _script,
                                            learned: widget.data.course.learnedKanji,
                                            furigana: widget.data.prefs.furigana,
                                            selected: _selected == (p, i),
                                            onTap: () => _openSentence(p, i),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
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

/// Une phrase, mot par mot. En kana et en kanji de 1re année, un petit espace
/// sépare les mots (comme dans les livres pour enfants japonais) : sans kanji,
/// on ne voit pas sinon où un mot finit.
class _SentenceText extends StatelessWidget {
  const _SentenceText({
    required this.sentence,
    required this.script,
    required this.learned,
    required this.furigana,
    required this.selected,
    required this.onTap,
  });

  final Sentence sentence;
  final Script script;
  final Set<String> learned;
  final bool furigana;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final gap = script == Script.original ? 0.0 : 5.0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        color: selected ? Pastel.yellow.withValues(alpha: 0.7) : null,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            for (final t in sentence)
              Padding(
                padding: EdgeInsets.only(right: gap),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (text, ruby) in displayToken(t, script, learned: learned))
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            furigana && ruby != null ? ruby : '',
                            style: TextStyle(fontSize: 11, height: 1.1, color: c.mute),
                          ),
                          Text(text, style: TextStyle(fontSize: 22, height: 1.35, color: c.ink)),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La phrase touchée, analysée : mots (touchables), traduction, ajout.
class _SentenceSheet extends StatefulWidget {
  const _SentenceSheet({required this.text, required this.engine, required this.data});

  final String text;
  final ReadingEngine? engine;
  final AppData data;

  @override
  State<_SentenceSheet> createState() => _SentenceSheetState();
}

class _SentenceSheetState extends State<_SentenceSheet> {
  late final Future<Reading>? _reading = widget.engine?.analyze(widget.text);
  late final Future<String>? _translation = widget.engine?.translate(widget.text)?..ignore();
  bool _revealed = false;

  void _showWord(Word word) {
    final vocab = widget.data.vocab;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final entry = word.found ? word.entries.first : null;
          return WordSheet(
            word: word,
            alreadyAdded: entry != null && vocab.contains(entry.headword, entry.kana.first),
            onAdd: entry == null
                ? null
                : () {
                    vocab.add(
                      word: entry.headword,
                      reading: entry.kana.first,
                      meanings: [for (final s in entry.senses) s.glosses.join(' ; ')],
                      lang: entry.lang,
                      sentence: widget.text,
                      now: DateTime.now().toUtc(),
                    );
                    saveVocab(vocab);
                    sounds.play(Sfx.learned);
                    setSheetState(() {});
                  },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    if (widget.engine == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Active « Calcul sur le téléphone » dans les réglages, '
          'ou renseigne le serveur du PC, pour analyser la phrase.',
        ),
      );
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ListView(
          shrinkWrap: true,
          children: [
            FutureBuilder<Reading>(
              future: _reading,
              builder: (context, snap) {
                if (snap.hasError) return Text('Erreur : ${snap.error}');
                if (!snap.hasData) return const LinearProgressIndicator();
                return SentenceView(
                  words: snap.data!.words,
                  onTap: _showWord,
                  showReadings: widget.data.prefs.furigana,
                );
              },
            ),
            const SizedBox(height: 16),
            CartoonBox(
              color: Pastel.sky,
              onTap: () => setState(() => _revealed = true),
              child: _revealed
                  ? FutureBuilder<String>(
                      future: _translation,
                      builder: (context, snap) => Text(
                        snap.hasError ? 'Traduction indisponible : ${snap.error}' : snap.data ?? 'Traduction…',
                        style: const TextStyle(color: Pastel.ink, fontSize: 16),
                      ),
                    )
                  : Text('Toucher pour voir la traduction', style: TextStyle(color: c.ink.withValues(alpha: 0.7))),
            ),
          ],
        ),
      ),
    );
  }
}
