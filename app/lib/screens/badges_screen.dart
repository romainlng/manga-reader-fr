// Tous les badges, par famille (ouvert depuis le Profil).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../badges.dart';
import '../ui/badge_tile.dart';
import '../ui/cartoon.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key, required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                title: 'Badges',
                color: Pastel.lavender,
                leading: [
                  SquareIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              for (final family in BadgeFamily.values) ...[
                SectionTitle(
                  family.label,
                  trailing: Text(
                    '${_of(family).where((b) => b.earned(data)).length} / ${_of(family).length}',
                    style: TextStyle(color: c.mute, fontWeight: FontWeight.w800),
                  ),
                ),
                BadgeGrid(_of(family), data),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<BadgeDef> _of(BadgeFamily family) => [
    for (final b in allBadges)
      if (b.family == family) b,
  ];
}
