// Écran Réglages (la roue du Profil) : thème clair / sombre / auto, fond d'écran, animations,
// fêtes, vibrations, bruitages, volumes et vitesse de la voix, rythme des kana,
// furigana, traduction cachée ou visible, bulles entourées ou non, calcul sur le téléphone ou sur le
// PC, fichiers de lecture, sauvegarde, confidentialité et crédits.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../app_prefs.dart';
import '../local/model_files.dart';
import '../settings.dart';
import '../settings_screen.dart';
import '../sounds.dart';
import '../speech.dart';
import '../ui/backdrop.dart';
import '../ui/cartoon.dart';
import 'backup_tiles.dart';
import 'legal_screens.dart';
import 'models_screen.dart';
import 'tutorial_screen.dart';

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

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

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
                  const SectionTitle('Fond d’écran'),
                  _BackdropPicker(prefs),
                  const SectionTitle('Sons et animations'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Animations', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Les boutons s’enfoncent et se redessinent'),
                            value: prefs.animations,
                            onChanged: (v) {
                              sounds.play(v ? Sfx.on : Sfx.off);
                              prefs.setAnimations(v);
                            },
                          ),
                          SwitchListTile(
                            title: const Text('Fêtes plein écran', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Quand tu gagnes un badge ou prolonges ta série'),
                            value: prefs.celebrations,
                            onChanged: prefs.setCelebrations,
                          ),
                          SwitchListTile(
                            title: const Text('Vibrations', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Une courte vibration à chaque réponse'),
                            value: prefs.haptics,
                            onChanged: prefs.setHaptics,
                          ),
                          SwitchListTile(
                            title: const Text('Bruitages', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Un petit son de bois quand tu touches un bouton'),
                            value: prefs.sfx,
                            onChanged: (v) {
                              if (!v) sounds.play(Sfx.off); // avant de couper
                              prefs.setSfx(v);
                              if (v) sounds.play(Sfx.on);
                            },
                          ),
                          _VolumeRow(
                            label: 'Volume des bruitages',
                            value: prefs.sfxVolume,
                            onChanged: prefs.sfx ? (v) => prefs.setSfxVolume(v, save: false) : null,
                            onChangeEnd: (v) {
                              prefs.setSfxVolume(v);
                              sounds.play(Sfx.good); // pour entendre le réglage
                            },
                          ),
                          _VolumeRow(
                            label: 'Volume de la voix des cours',
                            value: prefs.voiceVolume,
                            onChanged: (v) => prefs.setVoiceVolume(v, save: false),
                            onChangeEnd: (v) {
                              prefs.setVoiceVolume(v);
                              speech.say('こんにちは');
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text('Vitesse de la voix', style: TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final s in VoiceSpeed.values)
                                      FilterPill(
                                        label: s.label,
                                        selected: prefs.voiceSpeed == s,
                                        color: Pastel.yellow,
                                        onTap: () {
                                          prefs.setVoiceSpeed(s);
                                          speech.say('はじめまして');
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SectionTitle('Apprentissage'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: SwitchListTile(
                        title: const Text('Nouveaux kana chaque jour', style: TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: const Text(
                          'Une rangée arrive toute seule dans tes révisions. Sinon, tu les ajoutes '
                          'depuis l’onglet Cours, à ton rythme',
                        ),
                        value: prefs.dailyKana,
                        onChanged: prefs.setDailyKana,
                      ),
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
                          if (serverModeAvailable)
                            SwitchListTile(
                              title: const Text('Calcul sur le téléphone',
                                  style: TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: const Text('Sans le PC. Sinon, le serveur du PC lit les bulles (v1)'),
                              value: prefs.onDevice,
                              onChanged: prefs.setOnDevice,
                            ),
                          if (prefs.onDevice) const _ModelsTile(),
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
                  if (serverModeAvailable) ...[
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
                  ],
                  const SectionTitle('Sauvegarde'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: BackupTiles(data: data),
                    ),
                  ),
                  const SectionTitle('À propos'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: CartoonBox(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Column(
                        children: [
                          ListTile(
                            title: const Text('Revoir le tutoriel', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Les 4 pages de la première ouverture'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _push(context, const TutorialScreen()),
                          ),
                          ListTile(
                            title: const Text('Confidentialité', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Ce que Yonde fait de tes pages et de tes données'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _push(context, const PrivacyScreen()),
                          ),
                          ListTile(
                            title: const Text('Crédits et licences', style: TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: const Text('Dictionnaires, modèles, polices, histoires'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _push(context, const CreditsScreen()),
                          ),
                        ],
                      ),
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

/// Un volume : son nom, sa valeur en % et un curseur. [onChanged] null = grisé.
class _VolumeRow extends StatelessWidget {
  const _VolumeRow({required this.label, required this.value, required this.onChanged, required this.onChangeEnd});

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final percent = '${(value * 100).round()} %';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
              Text(percent, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
            ],
          ),
          Slider(
            value: value,
            divisions: 20,
            semanticFormatterCallback: (v) => '$label, ${(v * 100).round()} %',
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ],
      ),
    );
  }
}

/// Ligne « Fichiers de lecture » : dit s'il en manque, et ouvre leur écran.
class _ModelsTile extends StatefulWidget {
  const _ModelsTile();

  @override
  State<_ModelsTile> createState() => _ModelsTileState();
}

class _ModelsTileState extends State<_ModelsTile> {
  Future<ModelDir> _dir = ModelDir.find();

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ModelsScreen()));
    if (mounted) setState(() => _dir = ModelDir.find());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ModelDir>(
      future: _dir,
      builder: (context, snap) {
        final missing = snap.data?.missing();
        return ListTile(
          title: const Text('Fichiers de lecture', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(switch (missing) {
            null => 'Modèles et dictionnaire',
            [] => 'Présents : Yonde lit les bulles sans internet',
            _ => 'Il manque : ${missing.join(', ')}',
          }),
          trailing: const Icon(Icons.chevron_right),
          onTap: _open,
        );
      },
    );
  }
}

/// Le motif et la couleur du fond. Toucher une vignette change tout de suite
/// l'écran : on voit le résultat sur place.
class _BackdropPicker extends StatelessWidget {
  const _BackdropPicker(this.prefs);

  final AppPrefs prefs;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    const bold = TextStyle(fontWeight: FontWeight.w800);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: CartoonBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Motif', style: bold),
            const SizedBox(height: 10),
            _SwatchGrid(
              children: [
                for (final m in Motif.values)
                  _Swatch(
                    label: m.label,
                    color: c.bg,
                    motif: m,
                    selected: prefs.motif == m,
                    onTap: () => prefs.setMotif(m),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(dark ? 'Couleur du mode sombre' : 'Couleur du mode clair', style: bold),
            const SizedBox(height: 10),
            _SwatchGrid(
              children: [
                if (dark)
                  for (final s in DarkShade.values)
                    _Swatch(
                      label: s.label,
                      color: s.color,
                      selected: prefs.darkShade == s,
                      onTap: () => prefs.setDarkShade(s),
                    )
                else
                  for (final s in LightShade.values)
                    _Swatch(
                      label: s.label,
                      color: s.color,
                      selected: prefs.lightShade == s,
                      onTap: () => prefs.setLightShade(s),
                    ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              dark ? 'Passe en clair pour choisir sa couleur.' : 'Passe en sombre pour choisir sa couleur.',
              style: TextStyle(fontSize: 13, color: c.mute),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trois vignettes par rangée, sur toute la largeur de la carte.
class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = ((box.maxWidth - 20) / 3).floorToDouble();
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final w in children) SizedBox(width: width, child: w)],
      );
    },
  );
}

/// Une vignette du fond, avec son nom dessous.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.motif = Motif.plain,
  });

  final String label;
  final Color color;
  final Motif motif;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                height: 58,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: selected ? c.line : c.mute.withValues(alpha: 0.5), width: selected ? 3 : 1),
                ),
                child: CustomPaint(
                  size: Size.infinite,
                  // Un peu plus marqué que le vrai fond : la vignette est petite.
                  painter: BackdropPainter(
                    motif,
                    grain: c.dot,
                    ink: c.pattern.withValues(alpha: 0.32),
                    scale: 0.8,
                  ),
                  child: selected
                      ? const Center(
                          child: CircleAvatar(
                            radius: 11,
                            backgroundColor: Pastel.yellow,
                            child: Icon(Icons.check, size: 16, color: Pastel.ink),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
