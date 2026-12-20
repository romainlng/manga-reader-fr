// Onglet Profil : pseudo, chiffres clés et badges.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../ui/cartoon.dart';
import '../ui/text_prompt.dart';
import 'app_settings_screen.dart';

/// Un badge : nom, emoji, et s'il est gagné.
typedef Badge = ({String emoji, String name, bool earned});

List<Badge> badgesFor(AppData d) => [
      (emoji: '📖', name: 'Premier manga', earned: d.library.mangas.isNotEmpty),
      (emoji: 'あ', name: 'Hiragana', earned: d.hiraganaIntroduced == AppData.hiraganaTotal),
      (emoji: '🔥', name: '7 jours d’affilée', earned: d.record >= 7),
      (emoji: '💯', name: '100 mots', earned: d.vocab.words.length >= 100),
      (emoji: 'ア', name: 'Katakana', earned: d.katakanaIntroduced == AppData.katakanaTotal),
      (emoji: '字', name: '80 kanji', earned: d.knownKanjiSet.length >= 80),
    ];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.data});

  final AppData data;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _editPseudo() async {
    final values = await showTextPrompt(
      context,
      title: 'Ton pseudo',
      fields: [promptField(initial: widget.data.prefs.pseudo, maxLength: 24)],
    );
    if (values != null) widget.data.prefs.setPseudo(values.single);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final pseudo = data.prefs.pseudo.isEmpty ? 'Lecteur' : data.prefs.pseudo;
    final badges = badgesFor(data);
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
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => AppSettingsScreen(data: data)),
                );
                if (mounted) setState(() {});
              },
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
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Pastel.pink,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.line, width: 1.5),
                  ),
                  child: Text(
                    pseudo.characters.first.toUpperCase(),
                    style: const TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 28, color: Pastel.ink),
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
            childAspectRatio: 1.7 / textScale,
            children: [
              _Stat('${data.cardCount}', 'cartes', Icons.style_outlined, Pastel.yellow),
              _Stat('${data.streak(DateTime.now())}', 'jours de série', Icons.local_fire_department_outlined, Pastel.flame),
              _Stat('${data.knownKanjiSet.length}', 'kanji connus', Icons.translate, Pastel.mint),
              _Stat('${data.library.pageCount}', 'pages importées', Icons.photo_library_outlined, Pastel.lavender),
            ],
          ),
        ),
        SectionTitle(
          'Badges',
          trailing: Text(
            '${badges.where((b) => b.earned).length} / ${badges.length}',
            style: TextStyle(color: c.mute, fontWeight: FontWeight.w800),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.9 / textScale,
            children: [for (final b in badges) _BadgeTile(b)],
          ),
        ),
      ],
    );
  }
}

/// Un chiffre du profil : carte blanche, la couleur seulement dans le
/// petit rond de l'icône (règle de la maquette v9).
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.icon, this.color);

  final String value, label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return CartoonBox(
      padding: const EdgeInsets.all(10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: c.line, width: 1.3),
              ),
              child: Icon(icon, size: 22, color: Pastel.ink),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w800, fontSize: 26, color: c.ink)),
                Text(label, style: TextStyle(color: c.mute, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile(this.badge);

  final Badge badge;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final on = badge.earned;
    return Semantics(
      label: '${badge.name}, ${on ? 'gagné' : 'pas encore gagné'}',
      excludeSemantics: true,
      child: CartoonBox(
        dashed: !on,
        color: on ? Pastel.yellow : null,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: on ? 1 : 0.35,
              child: Text(badge.emoji, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: on ? Pastel.ink : c.ink)),
            ),
            const SizedBox(height: 4),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? Pastel.ink : c.mute),
            ),
          ],
        ),
      ),
    );
  }
}
