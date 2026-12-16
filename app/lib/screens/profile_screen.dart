// Onglet Profil : pseudo, chiffres clés et badges.

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../ui/cartoon.dart';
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
    final ctrl = TextEditingController(text: widget.data.prefs.pseudo);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ton pseudo'),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 24),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) widget.data.prefs.setPseudo(ctrl.text);
    ctrl.dispose();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final data = widget.data;
    final pseudo = data.prefs.pseudo.isEmpty ? 'Lecteur' : data.prefs.pseudo;
    final badges = badgesFor(data);
    return ListView(
      padding: const EdgeInsets.only(bottom: FloatingTabBar.reservedHeight),
      children: [
        ScreenHeader(
          title: 'Profil',
          color: Pastel.sky,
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
                    border: Border.all(color: c.line, width: 2.5),
                  ),
                  child: Text(
                    pseudo.characters.first.toUpperCase(),
                    style: const TextStyle(fontFamily: titleFont, fontSize: 28, color: Pastel.ink),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pseudo, style: TextStyle(fontFamily: titleFont, fontSize: 22, color: c.ink)),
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
            childAspectRatio: 1.7,
            children: [
              _Stat('${data.cardCount}', 'cartes', Pastel.yellow),
              _Stat('${data.streak(DateTime.now())} 🔥', 'jours de série', Pastel.flame),
              _Stat('${data.knownKanjiSet.length}', 'kanji connus', Pastel.mint),
              _Stat('${data.library.pageCount}', 'pages importées', Pastel.lavender),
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
            childAspectRatio: 0.9,
            children: [for (final b in badges) _BadgeTile(b)],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);

  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CartoonBox(
      color: color,
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(child: Text(value, style: const TextStyle(fontFamily: titleFont, fontSize: 26, color: Pastel.ink))),
          Text(label, style: const TextStyle(color: Pastel.ink, fontWeight: FontWeight.w700)),
        ],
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
        shadow: on ? 4 : 0,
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
