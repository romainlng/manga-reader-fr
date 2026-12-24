// Tests de la sauvegarde (storage.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:kana_app/deck.dart';
import 'package:kana_app/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('premier lancement : paquet vide', () async {
    SharedPreferences.setMockInitialValues({});
    final deck = await loadDeck();
    expect(deck.rowsIntroduced, 0);
  });

  test('sauvegarde illisible : pas de plantage, paquet vide', () async {
    // C'est ce qu'écrivait la version à trous (toJson renvoyait {}).
    SharedPreferences.setMockInitialValues({'deck_v1': '{}'});
    final deck = await loadDeck();
    expect(deck.rowsIntroduced, 0);
    // L'original est mis de côté : le prochain enregistrement ne le perd pas.
    await saveDeck(deck);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('deck_v1_illisible'), '{}');
  });

  test('sauvegarder puis recharger', () async {
    SharedPreferences.setMockInitialValues({});
    final deck = Deck()..maybeIntroduceNewRow(DateTime.now().toUtc());
    await saveDeck(deck);
    final loaded = await loadDeck();
    expect(loaded.rowsIntroduced, 1);
    expect(loaded.cards, deck.cards);
  });
}
