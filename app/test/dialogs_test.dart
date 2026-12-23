// Les boîtes de saisie (pseudo, nouveau manga) : valider puis laisser finir
// l'animation de fermeture ne doit lever aucune erreur (bug « _dependents.isEmpty »
// quand le TextEditingController était libéré trop tôt).

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/app_data.dart';
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/library.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/vocab_deck.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppData emptyData() => AppData(deck: Deck(), vocab: VocabDeck(), library: Library(), prefs: AppPrefs());

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('changer de pseudo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = emptyData();
    await tester.pumpWidget(MangaApp(data: data));
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lecteur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Romain ');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(data.prefs.pseudo, 'Romain');
    expect(find.text('Romain'), findsOneWidget);
  });

  testWidgets('créer un manga', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = emptyData();
    await tester.pumpWidget(MangaApp(data: data));
    await tester.tap(find.byTooltip('Importer un manga'));
    await tester.pumpAndSettle();
    expect(find.text('Importer un fichier'), findsOneWidget); // PDF, CBZ, EPUB…
    await tester.tap(find.text('Nouveau manga'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Dandadan');
    await tester.enterText(find.byType(TextField).last, '3');
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    expect(data.library.mangas.single.title, 'Dandadan');
    expect(data.library.mangas.single.volume, 3);
    // La feuille « Appareil photo / Galerie » s'ouvre ensuite : on la ferme.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Dandadan'), findsWidgets);
  });
}
