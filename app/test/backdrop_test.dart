import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/ui/backdrop.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  test('le fond choisi est gardé, une valeur inconnue retombe sur le défaut', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPrefs.load();
    expect((prefs.motif, prefs.lightShade, prefs.darkShade), (Motif.plain, LightShade.ivory, DarkShade.night));
    prefs
      ..setMotif(Motif.stars)
      ..setLightShade(LightShade.sand)
      ..setDarkShade(DarkShade.navy);
    await pumpEventQueue();
    final again = await AppPrefs.load();
    expect((again.motif, again.lightShade, again.darkShade), (Motif.stars, LightShade.sand, DarkShade.navy));

    SharedPreferences.setMockInitialValues({'motif': 'inconnu'});
    expect((await AppPrefs.load()).motif, Motif.plain);
  });

  test('le fond par défaut garde les couleurs d’origine', () {
    final light = Cartoon.withBackdrop(Brightness.light, LightShade.ivory.color, Motif.plain);
    final dark = Cartoon.withBackdrop(Brightness.dark, DarkShade.night.color, Motif.plain);
    expect((light.bg, light.card), (Cartoon.light.bg, Cartoon.light.card));
    expect((dark.bg, dark.card, dark.button), (Cartoon.dark.bg, Cartoon.dark.card, Cartoon.dark.button));
  });

  test('les textes restent lisibles sur toutes les couleurs (contraste 4,5)', () {
    for (final c in [
      for (final s in LightShade.values) Cartoon.withBackdrop(Brightness.light, s.color, Motif.grid),
      for (final s in DarkShade.values) Cartoon.withBackdrop(Brightness.dark, s.color, Motif.grid),
    ]) {
      for (final back in [c.bg, c.card, Color.alphaBlend(c.pattern, c.bg)]) {
        expect(_contrast(c.ink, back), greaterThan(4.5), reason: '${c.bg} encre');
        expect(_contrast(c.mute, back), greaterThan(4.5), reason: '${c.bg} texte discret');
      }
    }
  });

  testWidgets('chaque motif se dessine', (tester) async {
    for (final m in Motif.values) {
      await tester.pumpWidget(
        CustomPaint(
          size: const Size(411, 891),
          painter: BackdropPainter(m, grain: const Color(0x12000000), ink: const Color(0x1C000000)),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
