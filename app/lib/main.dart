// Point d'entrée de l'appli : trois onglets (Lire, Mots, Kana).

import 'package:material_ui/material_ui.dart';

import 'deck.dart';
import 'read_screen.dart';
import 'review_screen.dart';
import 'storage.dart';
import 'vocab_deck.dart';
import 'vocab_screen.dart';

Future<void> main() async {
  // Nécessaire avant d'utiliser un plugin (ici shared_preferences) dans main.
  WidgetsFlutterBinding.ensureInitialized();

  final deck = await loadDeck();
  deck.maybeIntroduceNewRow(DateTime.now().toUtc());
  await saveDeck(deck);
  final vocab = await loadVocab();

  runApp(MangaApp(deck: deck, vocab: vocab));
}

class MangaApp extends StatelessWidget {
  const MangaApp({super.key, required this.deck, required this.vocab});

  final Deck deck;
  final VocabDeck vocab;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Manga',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: HomeShell(deck: deck, vocab: vocab),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.deck, required this.vocab});

  final Deck deck;
  final VocabDeck vocab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // Chaque onglet est reconstruit quand on y revient : la file des mots à
    // réviser tient ainsi compte des mots ajoutés depuis l'onglet « Lire ».
    final body = switch (_tab) {
      0 => ReadScreen(vocab: widget.vocab),
      1 => VocabScreen(vocab: widget.vocab),
      _ => ReviewScreen(deck: widget.deck),
    };
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Lire'),
          NavigationDestination(icon: Icon(Icons.style), label: 'Mots'),
          NavigationDestination(icon: Icon(Icons.abc), label: 'Kana'),
        ],
      ),
    );
  }
}
