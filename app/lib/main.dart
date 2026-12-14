// Point d'entrée de l'appli (fourni).

import 'package:material_ui/material_ui.dart';

import 'deck.dart';
import 'review_screen.dart';
import 'storage.dart';

Future<void> main() async {
  // Nécessaire avant d'utiliser un plugin (ici shared_preferences) dans main.
  WidgetsFlutterBinding.ensureInitialized();

  final deck = await loadDeck();
  deck.maybeIntroduceNewRow(DateTime.now().toUtc());
  await saveDeck(deck);

  runApp(KanaApp(deck: deck));
}

class KanaApp extends StatelessWidget {
  const KanaApp({super.key, required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kana',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: ReviewScreen(deck: deck),
    );
  }
}
