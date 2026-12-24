// « Trouver un manga » : du titre français au titre japonais, grâce à
// Wikidata (base de connaissances libre, données sous CC0). Deux ou trois
// requêtes à l'API publique, rien n'est embarqué dans l'appli :
//  1. wbsearchentities : les éléments dont le nom ressemble à la recherche,
//     en français (« L'Attaque des Titans » trouve Q1113990) ;
//  2. wbgetentities : leurs noms en japonais, leur nature (série de mangas ou
//     autre chose), l'auteur, l'éditeur et la date ;
//  3. wbgetentities encore : les noms des auteurs et des éditeurs.
// Le décodage est en Dart pur : testé par test/find_test.dart sur de vraies
// réponses enregistrées.

import 'dart:convert';

import 'package:http/http.dart' as http;

/// Une série trouvée sur Wikidata.
class MangaHit {
  const MangaHit({
    required this.id,
    required this.title,
    required this.japanese,
    this.reading,
    this.description = '',
    this.authors = const [],
    this.publishers = const [],
    this.year,
    this.isManga = true,
  });

  final String id; // Q1113990
  final String title; // nom français (ou anglais à défaut)
  final String? japanese; // 進撃の巨人 ; null si Wikidata ne le connaît pas
  final String? reading; // lecture en kana si connue (P1814)
  final String description;
  final List<String> authors;
  final List<String> publishers; // noms japonais si possible : 講談社
  final int? year;
  final bool isManga;
}

/// Natures Wikidata (P31) qui désignent un manga : série de mangas, manga,
/// série de bandes dessinées, webtoon, yonkoma.
const mangaClasses = {'Q21198342', 'Q8274', 'Q14406742', 'Q74262765', 'Q1760610', 'Q1004', 'Q1056722', 'Q74262769'};

class WikidataException implements Exception {
  const WikidataException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Wikidata {
  Wikidata({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // Wikimedia demande un nom d'appli et un moyen de contact : le dépôt public.
  static const _headers = {'User-Agent': 'Yonde/1.5 (https://github.com/romainlng/manga-reader-fr)'};

  Future<Map<String, dynamic>> _get(Map<String, String> params) async {
    final uri = Uri.https('www.wikidata.org', '/w/api.php', {...params, 'format': 'json'});
    final http.Response res;
    try {
      res = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const WikidataException('Pas de connexion à Internet, ou Wikidata ne répond pas.');
    }
    if (res.statusCode == 429) {
      throw const WikidataException('Wikidata reçoit trop de demandes en ce moment. Réessaie dans une minute.');
    }
    if (res.statusCode != 200) throw WikidataException('Wikidata a répondu ${res.statusCode}.');
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Cherche [query] (en français, en japonais ou en romaji) et renvoie les
  /// mangas d'abord, puis le reste (adaptations, romans…).
  ///
  /// Pour rester léger (Wikidata limite le nombre de requêtes), seuls les
  /// résultats qui ressemblent à un manga d'après leur description (au plus
  /// [details]) sont lus en entier ; les autres gardent leur nom et leur
  /// description.
  Future<List<MangaHit>> search(String query, {int limit = 10, int details = 4}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final cached = _cache[q.toLowerCase()];
    if (cached != null) return cached;
    final lang = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff]').hasMatch(q) ? 'ja' : 'fr';
    final found = searchResults(
      await _get({
        'action': 'wbsearchentities',
        'search': q,
        'language': lang,
        'uselang': 'fr',
        'type': 'item',
        'limit': '$limit',
      }),
    );
    if (found.isEmpty) return const [];
    var pick = found.where((r) => looksLikeManga(r.description)).take(details).toList();
    if (pick.isEmpty) pick = found.take(3).toList();
    final entities = await _get({
      'action': 'wbgetentities',
      'ids': [for (final r in pick) r.id].join('|'),
      'props': 'labels|descriptions|claims',
      'languages': 'fr|ja|en',
    });
    final linked = linkedIds(entities);
    final names = linked.isEmpty
        ? const <String, String>{}
        : labelsOf(
            await _get({
              'action': 'wbgetentities',
              'ids': linked.take(50).join('|'),
              'props': 'labels',
              'languages': 'ja|fr|en',
            }),
          );
    final detailed = parseHits([for (final r in pick) r.id], entities, names);
    final rest = [
      for (final r in found)
        if (!pick.contains(r))
          MangaHit(id: r.id, title: r.label, japanese: null, description: r.description, isManga: false),
    ];
    final hits = [...detailed.where((h) => h.isManga), ...detailed.where((h) => !h.isManga), ...rest];
    _cache[q.toLowerCase()] = hits;
    return hits;
  }

  final _cache = <String, List<MangaHit>>{};
}

// --------------------------------------------------------------- décodage

/// Les résultats de wbsearchentities, dans l'ordre : (id, nom, description).
List<({String id, String label, String description})> searchResults(Map<String, dynamic> json) => [
  for (final r in (json['search'] as List? ?? const []))
    (
      id: (r as Map)['id'] as String,
      label: r['label'] as String? ?? r['id'] as String,
      description: r['description'] as String? ?? '',
    ),
];

/// La description parle d'un manga (pas de son anime, de son film ou de son
/// jeu vidéo).
bool looksLikeManga(String description) =>
    RegExp(
      r'\bmangas?\b|\bmanhwa\b|\bwebtoon|bande dessinée|\bcomics?\b',
      caseSensitive: false,
    ).hasMatch(description) &&
    !RegExp(
      r'anime|animation|animé|film|jeu vidéo|jeux vidéo|série télévisée|personnage|franchise',
      caseSensitive: false,
    ).hasMatch(description);

Map<String, dynamic> _entities(Map<String, dynamic> json) => (json['entities'] as Map?)?.cast<String, dynamic>() ?? {};

String? _label(Map<String, dynamic> e, String lang) => ((e['labels'] as Map?)?[lang] as Map?)?['value'] as String?;

/// Valeurs « élément » d'une propriété : P50 → [Q123, …].
List<String> _itemClaims(Map<String, dynamic> e, String property) => [
  for (final c in ((e['claims'] as Map?)?[property] as List? ?? const []))
    if ((((c as Map)['mainsnak'] as Map?)?['datavalue'] as Map?)?['value'] case {'id': final String id}) id,
];

/// Valeurs « texte » d'une propriété : P1814 (lecture en kana).
List<String> _stringClaims(Map<String, dynamic> e, String property) => [
  for (final c in ((e['claims'] as Map?)?[property] as List? ?? const []))
    if ((((c as Map)['mainsnak'] as Map?)?['datavalue'] as Map?)?['value'] case final String s) s,
];

int? _year(Map<String, dynamic> e) {
  for (final p in ['P577', 'P580']) {
    for (final c in ((e['claims'] as Map?)?[p] as List? ?? const [])) {
      final v = (((c as Map)['mainsnak'] as Map?)?['datavalue'] as Map?)?['value'];
      if (v case {'time': final String t}) return int.tryParse(RegExp(r'[+-](\d{4})').firstMatch(t)?[1] ?? '');
    }
  }
  return null;
}

/// Auteurs (P50) et éditeurs (P123) à nommer, sans doublon.
List<String> linkedIds(Map<String, dynamic> json) => {
  for (final e in _entities(json).values) ...[
    ..._itemClaims(e as Map<String, dynamic>, 'P50'),
    ..._itemClaims(e, 'P123'),
  ],
}.toList();

/// id → nom : japonais d'abord pour les éditeurs (講談社 se reconnaît mieux),
/// puis français, puis anglais.
Map<String, String> labelsOf(Map<String, dynamic> json) => {
  for (final MapEntry(:key, :value) in _entities(json).entries)
    if (_label(value as Map<String, dynamic>, 'ja') ?? _label(value, 'fr') ?? _label(value, 'en') case final String l)
      key: l,
};

List<MangaHit> parseHits(List<String> ids, Map<String, dynamic> entitiesJson, Map<String, String> names) {
  final entities = _entities(entitiesJson);
  final hits = <MangaHit>[];
  for (final id in ids) {
    final e = entities[id] as Map<String, dynamic>?;
    if (e == null) continue;
    final title = _label(e, 'fr') ?? _label(e, 'en') ?? _label(e, 'ja');
    if (title == null) continue;
    final description =
        ((e['descriptions'] as Map?)?['fr'] as Map?)?['value'] as String? ??
        ((e['descriptions'] as Map?)?['en'] as Map?)?['value'] as String? ??
        '';
    final classes = _itemClaims(e, 'P31');
    final isManga = classes.any(mangaClasses.contains) || looksLikeManga(description);
    hits.add(
      MangaHit(
        id: id,
        title: title,
        japanese: _label(e, 'ja'),
        reading: _stringClaims(e, 'P1814').firstOrNull,
        description: description,
        authors: [for (final a in _itemClaims(e, 'P50')) ?names[a]],
        publishers: [for (final p in _itemClaims(e, 'P123')) ?names[p]],
        year: _year(e),
        isManga: isManga,
      ),
    );
  }
  return hits;
}
