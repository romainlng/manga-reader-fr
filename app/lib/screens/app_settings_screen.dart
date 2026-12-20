// Écran Réglages (la roue en haut des onglets) : thème clair / sombre / auto,
// furigana, traduction cachée ou visible, bulles entourées ou non, calcul sur le téléphone ou sur le
// PC, et l'accès à l'écran du serveur.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../local/model_files.dart';
import '../settings.dart';
import '../settings_screen.dart';
import '../ui/cartoon.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key, required this.data});

  final AppData data;

  Future<void> _openServer(BuildContext context) async {
    final current = await ServerSettings.load();
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(initial: current),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = data.prefs;
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: prefs,
            builder: (context, _) {
              final c = Cartoon.of(context);
              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  ScreenHeader(
                    title: 'Réglages',
                    color: Pastel.sky,
                    leading: [
                      SquareIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Retour',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SectionTitle('Apparence'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        for (final (mode, label, icon) in [
                          (ThemeMode.light, 'Clair', Icons.light_mode_outlined),
                          (ThemeMode.dark, 'Sombre', Icons.dark_mode_outlined),
                          (ThemeMode.system, 'Auto', Icons.brightness_auto_outlined),
                        ]) ...[
                          if (mode != ThemeMode.light) const SizedBox(width: 10),
                          Expanded(
                            child: Semantics(
                              selected: prefs.themeMode == mode,
                              child: CartoonBox(
                                color: prefs.themeMode == mode ? Pastel.yellow : null,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                onTap: () => prefs.setThemeMode(mode),
                                child: Column(
                                  children: [
                                    Icon(icon, color: prefs.themeMode == mode ? Pastel.ink : c.ink),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: prefs.themeMode == mode ? Pastel.ink : c.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SectionTitle('Lecture'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: SwitchListTile(
                        title: const Text('Furigana', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text('La lecture en kana au-dessus des kanji'),
                        value: prefs.furigana,
                        onChanged: prefs.setFurigana,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: SwitchListTile(
                        title: const Text('Traduction visible', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text('Sinon, elle reste cachée : touche-la pour vérifier ce que tu as compris'),
                        value: prefs.showTranslation,
                        onChanged: prefs.setShowTranslation,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: SwitchListTile(
                        title: const Text('Entourer les bulles', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text('Montre les bulles trouvées sur la page. Sans cadre, '
                            'toucher une bulle l’explique quand même'),
                        value: prefs.showBubbles,
                        onChanged: prefs.setShowBubbles,
                      ),
                    ),
                  ),
                  const SectionTitle('Calcul'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Calcul sur le téléphone',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Sans le PC. Sinon, le serveur du PC lit les bulles (v1)'),
                            value: prefs.onDevice,
                            onChanged: prefs.setOnDevice,
                          ),
                          if (prefs.onDevice) const _ModelStatus(),
                          SwitchListTile(
                            title: const Text('Temps de calcul', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Affiché sous chaque bulle, pour mesurer la vitesse'),
                            value: prefs.showTimings,
                            onChanged: prefs.setShowTimings,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SectionTitle('Serveur'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      onTap: () => _openServer(context),
                      child: const ListTile(
                        leading: Icon(Icons.dns_outlined),
                        title: Text('Adresse et clé d’accès', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('Le PC qui lit les bulles'),
                        trailing: Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
                    child: Text(
                      'Polices : M PLUS Rounded 1c et Dela Gothic One (licence SIL OFL 1.1).',
                      style: TextStyle(color: c.mute, fontSize: 12),
                    ),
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

/// Quels modèles sont présents sur le téléphone, et où les copier.
class _ModelStatus extends StatelessWidget {
  const _ModelStatus();

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return FutureBuilder<ModelDir>(
      future: ModelDir.find(),
      builder: (context, snap) {
        final dir = snap.data;
        if (dir == null) return const SizedBox.shrink();
        final missing = dir.missing();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            missing.isEmpty
                ? 'Modèles présents : tout tourne sur le téléphone.'
                : 'Manquant : ${missing.join(', ')}. Sur le PC : python scripts/export_mobile.py '
                    'puis scripts\\push_models.ps1 (dossier ${dir.path}).',
            style: TextStyle(color: missing.isEmpty ? c.ink : c.mute, fontSize: 13),
          ),
        );
      },
    );
  }
}
