// Navigateur intégré : les sites de lecture gratuite des éditeurs et les
// boutiques s'ouvrent dans Yonde, sans quitter l'appli. Le site s'affiche tel
// quel (WebView d'Android, paquet webview_flutter) : connexion, achats et
// lecture se font chez lui, avec ses propres règles.

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../ui/cartoon.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key, required this.url, required this.title});

  final Uri url;
  final String title;

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  late final WebViewController _web;
  int _progress = 0;
  String? _pageTitle;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => mounted ? setState(() => _progress = p) : null,
          onPageFinished: (_) async {
            final t = await _web.getTitle();
            if (mounted) setState(() => _pageTitle = t);
          },
          // Liens d'applis (intent://, market://…) : la WebView ne sait pas
          // les ouvrir, on reste sur la page.
          onNavigationRequest: (r) =>
              r.url.startsWith('http') ? NavigationDecision.navigate : NavigationDecision.prevent,
        ),
      )
      ..loadRequest(widget.url);
  }

  Future<void> _back() async {
    if (await _web.canGoBack()) {
      await _web.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _copyAddress() async {
    final url = await _web.currentUrl();
    if (url == null) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Adresse copiée.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _back(),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Row(
                  children: [
                    SquareIconButton(
                      icon: Icons.close,
                      tooltip: 'Fermer',
                      size: 40,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 6),
                    SquareIconButton(icon: Icons.arrow_back, tooltip: 'Page précédente', size: 40, onPressed: _back),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _pageTitle?.isNotEmpty == true ? _pageTitle! : widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, color: c.ink),
                      ),
                    ),
                    SquareIconButton(icon: Icons.refresh, tooltip: 'Recharger', size: 40, onPressed: _web.reload),
                    const SizedBox(width: 6),
                    SquareIconButton(icon: Icons.link, tooltip: 'Copier l’adresse', size: 40, onPressed: _copyAddress),
                  ],
                ),
              ),
              if (_progress < 100) LinearProgressIndicator(value: _progress / 100, minHeight: 2),
              Expanded(child: WebViewWidget(controller: _web)),
            ],
          ),
        ),
      ),
    );
  }
}
