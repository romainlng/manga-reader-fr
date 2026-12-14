// Écran des réglages : adresse du serveur et clé d'accès.

import 'package:material_ui/material_ui.dart';

import 'api_client.dart';
import 'settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.initial});

  final ServerSettings initial;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _url = TextEditingController(text: widget.initial.baseUrl);
  late final _key = TextEditingController(text: widget.initial.apiKey);
  String? _status; // résultat du dernier test de connexion
  bool _testing = false;

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  ServerSettings get _current => ServerSettings(
        baseUrl: ServerSettings.normalizeUrl(_url.text),
        apiKey: _key.text.trim(),
      );

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _status = null;
    });
    String status;
    try {
      await ApiClient(_current).check();
      status = 'Connexion réussie ✓';
    } on ApiException catch (e) {
      status = e.message;
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _status = status;
    });
  }

  Future<void> _save() async {
    final s = _current;
    await s.save();
    if (mounted) Navigator.of(context).pop(s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Serveur')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Sur le PC : lance le serveur, puis tape ici son adresse sur le Wi-Fi '
            '(ipconfig → « Adresse IPv4 ») et la clé de data/api_key.txt.',
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Adresse du PC',
              hintText: '192.168.1.20',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _key,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Clé d\'accès',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              OutlinedButton(
                onPressed: _testing ? null : _test,
                child: const Text('Tester'),
              ),
              const SizedBox(width: 16),
              FilledButton(onPressed: _save, child: const Text('Enregistrer')),
            ],
          ),
          if (_testing) const Padding(
            padding: EdgeInsets.only(top: 16),
            child: LinearProgressIndicator(),
          ),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(_status!),
            ),
        ],
      ),
    );
  }
}
