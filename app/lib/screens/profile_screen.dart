// Onglet Profil : avatar (voir ui/avatars.dart), pseudo, chiffres
// clés, derniers kanji appris et derniers badges (dessinés, voir badges.dart).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../badges.dart';
import '../ui/avatars.dart';
import '../ui/badge_tile.dart';
import '../ui/cartoon.dart';
import '../ui/drawings.dart';
import '../ui/kanji_stamp.dart';
import '../ui/pressable.dart';
import '../ui/text_prompt.dart';
import 'app_settings_screen.dart';
import 'badges_screen.dart';
import 'collection_screen.dart';
import 'kanji_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.data});

  final AppData data;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  Future<void> _editPseudo() async {
    final values = await showTextPrompt(
      context,
      title: 'Ton pseudo',
      fields: [promptField(initial: widget.data.prefs.pseudo, maxLength: 24)],
    );
    if (values != null) widget.data.prefs.setPseudo(values.single);
    if (mounted) setState(() {});
  }

  /// La grille des personnages ; le premier rond remet la lettre du pseudo.
  Future<void> _chooseAvatar() async {
    final prefs = widget.data.prefs;
    final current = Avatar.byName(prefs.avatar);
    final letter = prefs.pseudo.isEmpty ? 'L' : prefs.pseudo.characters.first.toUpperCase();
    final name = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Choisis ton personnage',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 20),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final a in <Avatar?>[null, ...Avatar.values])
                    Semantics(
                      button: true,
                      selected: a == current,
                      label: a?.label ?? 'Première lettre du pseudo',
                      excludeSemantics: true,
                      child: Pressable(
                        depth: 0.1,
                        builder: (_, _, onHighlight) => InkWell(
                          customBorder: const CircleBorder(),
                          enableFeedback: false,
                          onHighlightChanged: onHighlight,
                          onTap: () => Navigator.pop(context, a?.name ?? ''),
                          child: AvatarCircle(avatar: a, letter: letter, size: 92, selected: a == current),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (name != null) prefs.setAvatar(name);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final pseudo = data.prefs.pseudo.isEmpty ? 'Lecteur' : data.prefs.pseudo;
    final earned = data.earnedBadges;
    // Les 6 derniers gagnés ; s'il en manque, les plus proches d'être gagnés.
    final next = allBadges.where((b) => !b.earned(data)).toList()
      ..sort((a, b) => b.progress(data).compareTo(a.progress(data)));
    final shown = [...earned, ...next].take(6).toList();
    final kanji = data.recentKanji.take(8).toList();
    // Texte agrandi dans les réglages du téléphone : cases plus hautes.
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Profil',
          color: Pastel.lavender,
          actions: [
            SquareIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Réglages',
              onPressed: () => _push(AppSettingsScreen(data: data)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: CartoonBox(
            onTap: _editPseudo,
            child: Row(
              children: [
                // Toucher le dessin = changer d'avatar ; le reste = le pseudo.
                Semantics(
                  button: true,
                  label: 'Choisir un avatar',
                  excludeSemantics: true,
                  child: Tooltip(
                    message: 'Choisir un avatar',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      enableFeedback: false,
                      onTap: _chooseAvatar,
                      child: AvatarCircle(
                        avatar: Avatar.byName(data.prefs.avatar),
                        letter: pseudo.characters.first.toUpperCase(),
                        size: 76,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pseudo, style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 22, color: c.ink)),
                      Text('${data.reviewCount} révisions en tout', style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Icon(Icons.edit_outlined, color: c.mute),
              ],
            ),
          ),
        ),
        const SectionTitle('Mes chiffres'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.9 / textScale,
            children: [
              _Stat('${data.cardCount}', 'cartes', const Icon(Icons.style_outlined, size: 22, color: Pastel.ink), Pastel.yellow),
              _Stat('${data.streak(DateTime.now())}', 'jours de série', const FlameIcon(size: 24), Pastel.flame.withValues(alpha: 0.45)),
              _Stat('${data.knownKanjiSet.length}', 'kanji connus', const Text('字', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Pastel.ink)), Pastel.mint),
              _Stat('${data.library.pageCount}', 'pages importées', const Icon(Icons.photo_library_outlined, size: 22, color: Pastel.ink), Pastel.lavender),
            ],
          ),
        ),
        if (kanji.isNotEmpty) ...[
          SectionTitle(
            'Derniers kanji appris',
            trailing: TextButton(
              onPressed: () => _push(CollectionScreen(data: data)),
              child: const Text('Tout voir →'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final (i, k) in kanji.indexed)
                  KanjiStamp(
                    k,
                    delay: i,
                    onTap: () => _push(KanjiScreen(data: data, kanji: k)),
                  ),
              ],
            ),
          ),
        ],
        SectionTitle(
          'Badges · ${earned.length} / ${allBadges.length}',
          trailing: TextButton(
            onPressed: () => _push(BadgesScreen(data: data)),
            child: const Text('Tout voir →'),
          ),
        ),
        BadgeGrid(shown, data),
      ],
    );
  }
}

/// Un chiffre du profil : carte blanche, la couleur seulement dans le
/// petit rond du dessin (règle de la maquette v9). Le dessin est toujours au
/// même endroit (à gauche, centré en hauteur), quelle que soit la longueur du
/// chiffre ou du texte : seul le texte rétrécit s'il manque de place.
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.drawing, this.color);

  final String value, label;
  final Widget drawing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: c.line, width: 1.3),
            ),
            child: drawing,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 26, height: 1.1, color: c.ink)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(label, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
