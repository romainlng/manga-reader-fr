// Un badge dans une grille (Profil et liste complète).

import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../badges.dart';
import 'cartoon.dart';
import 'drawings.dart';

/// Grille de badges : 3 par ligne, qui défile avec la page.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid(this.badges, this.data, {super.key});

  final List<BadgeDef> badges;
  final AppData data;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      // Texte agrandi dans les réglages du téléphone : cases plus hautes.
      childAspectRatio: 0.74 / MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0),
      children: [for (final b in badges) BadgeTile(b, data)],
    ),
  );
}

/// Un badge : la médaille dessinée et son nom ; toucher = comment le gagner.
class BadgeTile extends StatelessWidget {
  const BadgeTile(this.badge, this.data, {super.key});

  final BadgeDef badge;
  final AppData data;

  void _details(BuildContext context) {
    final on = badge.earned(data);
    final value = badge.value(data).clamp(0, badge.target);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: _medal(110),
        title: Text(badge.name, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(badge.howTo, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            if (on)
              const Text('Gagné !', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))
            else ...[
              CartoonProgress(value: badge.progress(data), color: badge.color),
              const SizedBox(height: 6),
              Text('$value / ${badge.target}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
      ),
    );
  }

  Widget _medal(double size) => BadgeMedal.of(badge, earned: badge.earned(data), size: size);

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final on = badge.earned(data);
    return Semantics(
      label: '${badge.name}, ${on ? 'gagné' : 'pas encore gagné'}',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _details(context),
        child: Column(
          children: [
            Expanded(child: FittedBox(child: _medal(84))),
            const SizedBox(height: 2),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? c.ink : c.mute),
            ),
          ],
        ),
      ),
    );
  }
}
