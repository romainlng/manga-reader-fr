// Les deux lignes « Sauvegarde » des Réglages : enregistrer la progression dans
// un fichier, ou la reprendre. Le sélecteur de fichiers est celui d'Android
// (téléphone, Google Drive…) : aucune permission à demander.

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../backup.dart';

/// Bien plus que des années de révisions : au-delà, ce n'est pas une sauvegarde.
const _maxBytes = 50 * 1024 * 1024;

class BackupTiles extends StatefulWidget {
  const BackupTiles({super.key, required this.data});

  final AppData data;

  @override
  State<BackupTiles> createState() => _BackupTilesState();
}

class _BackupTilesState extends State<BackupTiles> {
  bool _busy = false;

  /// Une action à la fois, et toujours un message si elle échoue.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on BackupException catch (e) {
      _say(e.message);
    } catch (e) {
      debugPrint('Sauvegarde : $e');
      _say('Ça n’a pas marché. Réessaie, ou choisis un autre dossier.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    final now = DateTime.now();
    final uri = await FilePicker.saveFile(
      fileName: backupFileName(now),
      bytes: utf8.encode(await exportBackup(now)),
      mimeType: 'application/json',
    );
    if (uri != null) _say('Progression enregistrée. Garde ce fichier ailleurs que sur ce téléphone.');
  }

  Future<void> _restore() async {
    // Tous les fichiers : selon l'endroit, Android ne reconnaît pas un .json.
    final file = await FilePicker.pickFile();
    if (file == null) return;
    if ((await file.length() ?? 0) > _maxBytes) {
      throw const BackupException('Ce fichier est trop gros pour être une sauvegarde de Yonde.');
    }
    final backup = readBackup(utf8.decode(await file.readAsBytes(), allowMalformed: true));
    if (!mounted || !await _confirm(backup)) return;
    await restoreBackup(backup);
    await widget.data.reload?.call();
  }

  Future<bool> _confirm(Backup b) async {
    final d = b.savedAt.toLocal();
    String s(int n) => n > 1 ? 's' : '';
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${two(d.day)}/${two(d.month)}/${d.year} à ${two(d.hour)} h ${two(d.minute)}';
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reprendre cette sauvegarde ?'),
            content: Text(
              'Elle date du $date : ${b.words} mot${s(b.words)}, '
              '${b.reviews} révision${s(b.reviews)}.\n\n'
              'Elle remplace la progression et les réglages de ce téléphone. Tes mangas ne changent pas.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remplacer')),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        enabled: !_busy,
        leading: const Icon(Icons.save_alt),
        title: const Text('Enregistrer ma progression', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Cartes, mots, cours, badges, série et réglages, dans un fichier. Sans les pages de tes mangas'),
        onTap: () => _run(_save),
      ),
      ListTile(
        enabled: !_busy,
        leading: const Icon(Icons.restore),
        title: const Text('Reprendre une sauvegarde', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Sur un nouveau téléphone, ou après avoir réinstallé Yonde'),
        onTap: () => _run(_restore),
      ),
    ],
  );
}
