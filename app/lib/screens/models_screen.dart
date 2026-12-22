// Écran « Fichiers de lecture » : télécharge les modèles et le dictionnaire
// (voir local/model_download.dart), et la carte qui y mène depuis la
// Bibliothèque tant qu'ils manquent.

import 'package:material_ui/material_ui.dart';

import '../local/model_download.dart';
import '../local/model_files.dart';
import '../ui/cartoon.dart';

class ModelsScreen extends StatefulWidget {
  const ModelsScreen({super.key, this.downloader});

  final ModelDownloader? downloader; // remplacé dans les tests

  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  late final ModelDownloader _downloader = widget.downloader ?? ModelDownloader.instance;
  bool _updated = false; // un téléchargement s'est terminé depuis l'ouverture

  @override
  void initState() {
    super.initState();
    // Après la première image : check() prévient aussitôt ses écouteurs.
    WidgetsBinding.instance.addPostFrameCallback((_) => _downloader.check());
  }

  Future<void> _download() async {
    await _downloader.download();
    if (mounted && (_downloader.pending?.isEmpty ?? false)) setState(() => _updated = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _downloader,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                ScreenHeader(
                  title: 'Fichiers de lecture',
                  color: Pastel.mint,
                  leading: [
                    SquareIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Retour',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
                  child: Text(
                    'Pour lire les bulles sans internet, Yonde garde sur le téléphone de quoi les trouver, '
                    'lire le japonais, chercher les mots et traduire. À télécharger une seule fois.',
                    style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: CartoonBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _status(c),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _status(Cartoon c) {
    final d = _downloader;
    final bold = TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w800);
    final note = TextStyle(color: c.mute, fontSize: 13, height: 1.4);
    if (d.downloading) {
      return [
        Text('${formatMb(d.done)} sur ${formatMb(d.total)}', style: bold),
        const SizedBox(height: 10),
        CartoonProgress(value: d.progress, color: Pastel.mint),
        const SizedBox(height: 10),
        Text('Garde Yonde ouvert. Si ça coupe, le téléchargement reprendra où il en était.', style: note),
        const SizedBox(height: 14),
        CartoonButton(label: 'Mettre en pause', icon: Icons.pause, color: Pastel.sky, onPressed: d.cancel),
      ];
    }
    if (d.checking) return [Text('Vérification…', style: bold)];
    final pending = d.pending;
    final error = d.error;
    return [
      if (error != null) ...[
        Text(error, style: bold),
        const SizedBox(height: 14),
      ],
      if (pending == null)
        CartoonButton(label: 'Réessayer', icon: Icons.refresh, onPressed: d.check)
      else if (pending.isEmpty) ...[
        Text('Tout est là et à jour.', style: bold),
        if (_updated) ...[
          const SizedBox(height: 6),
          Text('Si tu avais déjà lu une bulle, ferme puis rouvre Yonde pour utiliser les nouveaux fichiers.', style: note),
        ],
        const SizedBox(height: 14),
        CartoonButton(
          label: 'Vérifier les mises à jour',
          icon: Icons.refresh,
          color: Pastel.sky,
          onPressed: d.check,
        ),
      ] else ...[
        if (error == null) ...[
          Text('${formatMb(totalSize(pending))} à télécharger', style: bold),
          const SizedBox(height: 6),
          Text('Mieux vaut être en Wi-Fi.', style: note),
          const SizedBox(height: 14),
        ],
        CartoonButton(
          label: d.done > 0 ? 'Reprendre' : 'Télécharger',
          icon: Icons.download_outlined,
          onPressed: _download,
        ),
      ],
    ];
  }
}

/// Carte de la Bibliothèque, visible seulement tant que des fichiers manquent.
class MissingModelsCard extends StatefulWidget {
  const MissingModelsCard({super.key});

  @override
  State<MissingModelsCard> createState() => _MissingModelsCardState();
}

class _MissingModelsCardState extends State<MissingModelsCard> {
  Future<ModelDir> _dir = ModelDir.find();

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ModelsScreen()));
    if (mounted) setState(() => _dir = ModelDir.find());
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return FutureBuilder<ModelDir>(
      future: _dir,
      builder: (context, snap) {
        if (snap.data?.missing().isEmpty ?? true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
          child: CartoonBox(
            color: Pastel.panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Pour que Yonde lise les bulles, il lui faut encore ses fichiers de lecture (environ 520 Mo).',
                  style: TextStyle(color: Pastel.ink, fontSize: 15, height: 1.4, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                CartoonButton(label: 'Les télécharger', icon: Icons.download_outlined, onPressed: _open),
                const SizedBox(height: 8),
                Text(
                  'Les cours, les kana et le texte des histoires marchent déjà sans eux.',
                  style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Pastel.ink : c.mute, fontSize: 13),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
