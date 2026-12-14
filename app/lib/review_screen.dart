// L'écran de révision : un kana, un champ de saisie, la correction.
//
// En Flutter, tout ce qu'on voit est un « widget ». Un StatefulWidget a un
// état (ici : la file de kana, la dernière réponse) ; quand l'état change, on
// l'écrit dans setState(() { ... }) et Flutter redessine l'écran en rappelant
// build().

import 'package:material_ui/material_ui.dart';

import 'answer_check.dart';
import 'deck.dart';
import 'kana_data.dart';
import 'storage.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.deck});

  final Deck deck;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _controller = TextEditingController();

  /// Les kana qui restent à faire dans cette série. Le premier est affiché.
  List<Kana> _queue = [];

  /// null : pas encore répondu au kana affiché. true / false : résultat.
  bool? _lastAnswerCorrect;

  DateTime _now() => DateTime.now().toUtc();

  Kana? get _current => _queue.isEmpty ? null : _queue.first;

  @override
  void initState() {
    super.initState();
    _refreshQueue();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _refreshQueue() {
    // List.of fait une copie : on peut retirer des éléments sans toucher au paquet.
    _queue = List.of(widget.deck.dueNow(_now()));
  }

  /// Appelée quand tu valides ta réponse (touche Entrée du clavier).
  void _onSubmit(String typed) {
    // TODO 2 :
    //  a) Vérifie la réponse : isCorrect(_current!, typed).
    //  b) Enregistre-la : widget.deck.review(_current!, ..., _now());
    //     (ne fait rien tant que TODO 4 n'est pas écrit).
    //  c) Range le résultat dans _lastAnswerCorrect, DANS un setState :
    //       setState(() { _lastAnswerCorrect = ...; });
    //     Sans setState, la variable change mais l'écran ne se redessine pas.
    //  d) Sauvegarde : saveDeck(widget.deck);
    //     (ne sauve rien tant que TODO 7 n'est pas écrit).
  }

  void _onNext() {
    setState(() {
      _queue.removeAt(0);
      if (_queue.isEmpty) _refreshQueue();
      _lastAnswerCorrect = null;
      _controller.clear();
    });
  }

  void _onTypo() {
    if (widget.deck.fixTypo(_now())) {
      setState(() => _lastAnswerCorrect = true);
      saveDeck(widget.deck);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kana = _current;
    return Scaffold(
      appBar: AppBar(title: Text('Kana : ${_queue.length} à réviser')),
      body: kana == null ? _buildNothingDue() : _buildCard(kana),
    );
  }

  Widget _buildNothingDue() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Rien à réviser pour l\'instant.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => setState(_refreshQueue),
            child: const Text('Rafraîchir'),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Kana kana) {
    final answered = _lastAnswerCorrect != null;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),
          Text(kana.char, style: const TextStyle(fontSize: 120)),
          const SizedBox(height: 32),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !answered,
            autocorrect: false,
            enableSuggestions: false,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28),
            decoration: const InputDecoration(hintText: 'romaji'),
            onSubmitted: _onSubmit,
          ),
          const SizedBox(height: 24),
          if (answered) _buildFeedback(kana),
        ],
      ),
    );
  }

  Widget _buildFeedback(Kana kana) {
    final correct = _lastAnswerCorrect!;
    return Column(
      children: [
        Text(
          correct ? 'Correct !' : 'Réponse : ${kana.romaji.first}',
          style: TextStyle(
            fontSize: 24,
            color: correct ? Colors.green : Colors.red,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!correct)
              TextButton(
                onPressed: _onTypo,
                child: const Text('Faute de frappe'),
              ),
            const SizedBox(width: 16),
            FilledButton(
              autofocus: true,
              onPressed: _onNext,
              child: const Text('Suivant'),
            ),
          ],
        ),
      ],
    );
  }
}
