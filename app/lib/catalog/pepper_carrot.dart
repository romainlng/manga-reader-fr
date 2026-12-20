// Pepper&Carrot (David Revoy, licence CC BY 4.0) : BD libre, traduite en
// japonais par des bénévoles. Les pages sont téléchargées depuis le site
// officiel quand on choisit un épisode, puis rangées dans la Bibliothèque
// comme un manga importé (elles restent sur le téléphone).
//
// Le site publie la liste des épisodes : 0_sources/episodes.json, une entrée
// par épisode : {"name": "ep01_Potion-of-Flight", "total_pages": 4,
// "translated_languages": ["ar", …, "ja", …]}. Page P de l'épisode N en
// japonais : 0_sources/<name>/<hi-res|low-res>/ja_Pepper-and-Carrot_by-David-Revoy_E<NN>P<PP>.jpg
// (P00 = la bannière de titre, qu'on saute).

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

const _base = 'https://www.peppercarrot.com/0_sources';

class PepperEpisode {
  const PepperEpisode({required this.name, required this.number, required this.pages});

  final String name; // ep01_Potion-of-Flight
  final int number; // 1
  final int pages; // sans la bannière

  /// « Potion-of-Flight » -> « Potion of Flight ».
  String get englishTitle => name.replaceFirst(RegExp(r'^ep\d+_'), '').replaceAll('-', ' ');

  Uri pageUrl(int page, {bool hiRes = false}) {
    final n = number.toString().padLeft(2, '0'), p = page.toString().padLeft(2, '0');
    return Uri.parse('$_base/$name/${hiRes ? 'hi-res' : 'low-res'}/ja_Pepper-and-Carrot_by-David-Revoy_E${n}P$p.jpg');
  }
}

/// Les épisodes traduits en japonais, dans l'ordre (Dart pur, testé).
List<PepperEpisode> parseEpisodes(String body) {
  final out = <PepperEpisode>[];
  for (final e in jsonDecode(body) as List) {
    final m = e as Map<String, dynamic>;
    final langs = (m['translated_languages'] as List?) ?? const [];
    final number = int.tryParse(RegExp(r'^ep(\d+)').firstMatch(m['name'] as String)?.group(1) ?? '');
    if (!langs.contains('ja') || number == null) continue;
    out.add(PepperEpisode(name: m['name'] as String, number: number, pages: m['total_pages'] as int));
  }
  return out..sort((a, b) => a.number.compareTo(b.number));
}

class PepperCarrot {
  PepperCarrot({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<PepperEpisode>> episodes() async {
    final r = await _client.get(Uri.parse('$_base/episodes.json'));
    if (r.statusCode != 200) throw Exception('liste des épisodes indisponible (HTTP ${r.statusCode})');
    return parseEpisodes(utf8.decode(r.bodyBytes));
  }

  /// Télécharge les pages 1..N. Haute définition (meilleure pour l'OCR), sinon
  /// basse définition. [onPage] reçoit le nombre de pages déjà prêtes.
  Future<List<Uint8List>> download(PepperEpisode ep, {void Function(int done)? onPage}) async {
    final pages = <Uint8List>[];
    for (var p = 1; p <= ep.pages; p++) {
      var r = await _client.get(ep.pageUrl(p, hiRes: true));
      if (r.statusCode != 200) r = await _client.get(ep.pageUrl(p));
      if (r.statusCode != 200) throw Exception('page $p introuvable (HTTP ${r.statusCode})');
      pages.add(r.bodyBytes);
      onPage?.call(p);
    }
    return pages;
  }
}
