// Écrans ajoutés pour Google Play : confidentialité, crédits, fichiers de lecture.

import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/local/model_download.dart';
import 'package:kana_app/screens/legal_screens.dart';
import 'package:kana_app/screens/models_screen.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:material_ui/material_ui.dart';

/// Un téléchargeur immobile, placé dans l'état à afficher.
class StillDownloader extends ModelDownloader {
  @override
  Future<void> check() async {}
}

Future<void> pumpScreen(WidgetTester tester, Widget screen, {double textScale = 1}) async {
  await tester.binding.setSurfaceSize(const Size(360, 780));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(Brightness.light),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: screen,
      ),
    ),
  ));
}

void main() {
  testWidgets('la politique de confidentialité s’affiche', (tester) async {
    await tester.runAsync(() => pumpScreen(tester, const PrivacyScreen()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(find.text('Politique de confidentialité de Yonde'), findsOneWidget);
    expect(find.text('En bref'), findsOneWidget);
  });

  testWidgets('les crédits citent l’EDRDG, comme sa licence l’exige', (tester) async {
    await pumpScreen(tester, const CreditsScreen(), textScale: 1.6);
    expect(find.textContaining('Electronic Dictionary Research and Development Group'), findsOneWidget);
    expect(find.textContaining('https://www.edrdg.org/edrdg/license.html'), findsOneWidget);
  });

  testWidgets('les textes de licence ajoutés à la main se chargent', (tester) async {
    registerLicenses();
    final packages = await tester.runAsync(
      () async => [await for (final l in LicenseRegistry.licenses) ...l.packages],
    );
    expect(packages, containsAll(['manga-ocr', 'ONNX Runtime', 'Dela Gothic One (police)']));
  });

  testWidgets('fichiers de lecture : à télécharger, en cours, terminé, en erreur', (tester) async {
    const file = ModelFile(name: 'dict.sqlite', size: 92000000, sha256: '');
    final d = StillDownloader()..pending = [file];
    await pumpScreen(tester, ModelsScreen(downloader: d), textScale: 1.6);
    expect(find.text('92 Mo à télécharger'), findsOneWidget);

    Future<void> show(void Function() change) async {
      change();
      d.notifyListeners();
      await tester.pump();
    }

    await show(() => d
      ..downloading = true
      ..done = 46000000
      ..total = 92000000);
    expect(find.text('46 Mo sur 92 Mo'), findsOneWidget);
    expect(find.text('Mettre en pause'), findsOneWidget);

    await show(() => d
      ..downloading = false
      ..error = 'Connexion perdue.');
    expect(find.text('Connexion perdue.'), findsOneWidget);
    expect(find.text('Reprendre'), findsOneWidget);

    await show(() => d
      ..error = null
      ..pending = []);
    expect(find.text('Tout est là et à jour.'), findsOneWidget);
  });
}
