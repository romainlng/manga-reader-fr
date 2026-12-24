// « Trouver un manga » : décodage des réponses de Wikidata et liens « Où le
// lire ». search_titans.json et entities_titans.json sont de vraies réponses
// (24 déc. 2026, entités réduites aux propriétés utiles) ; labels_exemple.json
// est écrit à la main.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kana_app/find/where_to_read.dart';
import 'package:kana_app/find/wikidata.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/screens/find_manga_screen.dart';
import 'package:kana_app/ui/cartoon.dart' show buildTheme;
import 'package:material_ui/material_ui.dart';

import 'screens_test.dart' show emptyData;

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/data/wikidata/$name').readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('la recherche trouve la série de mangas avant l’anime et le film', () {
    final found = searchResults(fixture('search_titans.json'));
    expect(found.first.id, 'Q586025');
    final mangaLike = found.where((r) => looksLikeManga(r.description)).map((r) => r.id).toList();
    // Le manga ; pas l'anime de 2013, le film de 2015 ni les jeux vidéo.
    expect(mangaLike, ['Q586025']);
  });

  test('fiche : titre japonais, nature, auteur, éditeur, année', () {
    final names = labelsOf(fixture('labels_exemple.json'));
    final hit = parseHits(['Q586025'], fixture('entities_titans.json'), names).single;
    expect(hit.japanese, '進撃の巨人');
    expect(hit.title, 'L\'Attaque des Titans');
    expect(hit.isManga, isTrue); // P31 = Q21198342, série de mangas
    expect(hit.authors, ['諫山創']);
    expect(hit.publishers, containsAll(['講談社', 'Pika Édition']));
    expect(hit.year, 2009);
  });

  test('où le lire : site gratuit de l’éditeur, puis boutiques', () {
    const hit = MangaHit(id: 'Q1', title: 'L’Attaque des Titans', japanese: '進撃の巨人', publishers: ['講談社']);
    final links = whereToRead(hit);
    expect(links.where((l) => l.free).map((l) => l.name), ['マガジンポケット (Magazine Pocket)']);
    expect(links.first.url.queryParameters['q'], '進撃の巨人 site:pocket.shonenmagazine.com');
    final files = links.where((l) => l.file).toList();
    expect(files.map((l) => l.name), ['マンガ図書館Z', 'BOOTH']);
    expect(files.last.url.toString(), 'https://booth.pm/ja/search/%E9%80%B2%E6%92%83%E3%81%AE%E5%B7%A8%E4%BA%BA');
    final shops = links.where((l) => !l.free && !l.file).toList();
    expect(shops.first.name, 'BOOK☆WALKER');
    expect(
      shops.first.url.toString(),
      'https://bookwalker.jp/search/?word=%E9%80%B2%E6%92%83%E3%81%AE%E5%B7%A8%E4%BA%BA',
    );
  });

  test('éditeur inconnu : les grands sites gratuits', () {
    const hit = MangaHit(id: 'Q2', title: 'Frieren', japanese: '葬送のフリーレン');
    expect(whereToRead(hit).where((l) => l.free), hasLength(4));
  });

  test('Wikidata.search : 3 requêtes, résultats en cache, erreur 429 lisible', () async {
    final calls = <String>[];
    final client = MockClient((req) async {
      calls.add(req.url.queryParameters['action']!);
      expect(req.headers['User-Agent'], startsWith('Yonde/'));
      final props = req.url.queryParameters['props'];
      final body = switch ((req.url.queryParameters['action'], props)) {
        ('wbsearchentities', _) => fixture('search_titans.json'),
        (_, 'labels') => fixture('labels_exemple.json'),
        _ => fixture('entities_titans.json'),
      };
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    });
    final wd = Wikidata(client: client);
    final hits = await wd.search('L\'Attaque des Titans');
    expect(calls, ['wbsearchentities', 'wbgetentities', 'wbgetentities']);
    expect(hits.first.japanese, '進撃の巨人');
    expect(hits.first.isManga, isTrue);
    expect(hits.skip(1).every((h) => !h.isManga), isTrue);
    await wd.search('l\'attaque des titans');
    expect(calls, hasLength(3)); // en cache

    final busy = Wikidata(client: MockClient((_) async => http.Response('trop', 429)));
    expect(() => busy.search('x'), throwsA(predicate((e) => e.toString().contains('trop de demandes'))));
  });

  testWidgets('la loupe de la Bibliothèque ouvre « Trouver un manga »', (tester) async {
    await tester.pumpWidget(MangaApp(data: emptyData()));
    await tester.tap(find.byTooltip('Trouver un manga'));
    await tester.pumpAndSettle();
    expect(find.text('Trouver un manga'), findsOneWidget);
    expect(find.byType(ActionChip), findsWidgets); // exemples de titres
  });

  testWidgets('chercher puis ouvrir « Où le lire »', (tester) async {
    final client = MockClient((req) async {
      final body = switch ((req.url.queryParameters['action'], req.url.queryParameters['props'])) {
        ('wbsearchentities', _) => fixture('search_titans.json'),
        (_, 'labels') => fixture('labels_exemple.json'),
        _ => fixture('entities_titans.json'),
      };
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: FindMangaScreen(wikidata: Wikidata(client: client)),
      ),
    );
    await tester.enterText(find.byType(TextField), 'L\'Attaque des Titans');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('進撃の巨人'), findsOneWidget);
    expect(find.text('Autres résultats'), findsOneWidget);
    await tester.tap(find.text('進撃の巨人'));
    await tester.pumpAndSettle();
    expect(find.text('Lire gratuitement'), findsOneWidget);
    expect(find.text('マガジンポケット (Magazine Pocket)'), findsOneWidget);
    expect(find.text('Télécharger pour Yonde'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('BOOK☆WALKER'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('BOOK☆WALKER'), findsOneWidget);
  });
}
