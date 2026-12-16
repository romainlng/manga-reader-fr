// Petite boîte de dialogue de saisie (titre d'un manga, pseudo, texte d'une
// bulle…), réutilisée par tous les écrans.
//
// Pourquoi un widget à part : la boîte se ferme avec une animation, pendant
// laquelle ses champs de texte utilisent encore leur TextEditingController.
// Libérer le controller (dispose) juste après `await showDialog(...)` le
// détruit trop tôt et provoque l'écran rouge « _dependents.isEmpty ». Ici, les
// controllers appartiennent à l'état de la boîte : Flutter les libère dans
// dispose(), une fois la boîte vraiment retirée de l'écran.

import 'package:material_ui/material_ui.dart';

/// Un champ de la boîte : libellé, texte de départ, clavier, nombre de lignes.
typedef PromptField = ({String? label, String initial, TextInputType? keyboard, int? maxLength, int? maxLines});

PromptField promptField({
  String? label,
  String initial = '',
  TextInputType? keyboard,
  int? maxLength,
  int? maxLines = 1,
}) => (label: label, initial: initial, keyboard: keyboard, maxLength: maxLength, maxLines: maxLines);

/// Ouvre la boîte. Renvoie le texte de chaque champ (sans espaces autour),
/// ou null si l'utilisateur annule.
Future<List<String>?> showTextPrompt(
  BuildContext context, {
  required String title,
  required List<PromptField> fields,
  String confirm = 'OK',
}) => showDialog<List<String>>(
  context: context,
  builder: (_) => TextPrompt(title: title, fields: fields, confirm: confirm),
);

class TextPrompt extends StatefulWidget {
  const TextPrompt({super.key, required this.title, required this.fields, this.confirm = 'OK'});

  final String title;
  final List<PromptField> fields;
  final String confirm;

  @override
  State<TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<TextPrompt> {
  late final List<TextEditingController> _controllers = [
    for (final f in widget.fields) TextEditingController(text: f.initial),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => Navigator.pop(context, [for (final c in _controllers) c.text.trim()]);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, f) in widget.fields.indexed)
            TextField(
              controller: _controllers[i],
              autofocus: i == 0,
              keyboardType: f.keyboard,
              maxLength: f.maxLength,
              maxLines: f.maxLines,
              decoration: InputDecoration(labelText: f.label),
              // Entrée sur le dernier champ (une seule ligne) = valider.
              onSubmitted: i == widget.fields.length - 1 && f.maxLines == 1 ? (_) => _submit() : null,
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
