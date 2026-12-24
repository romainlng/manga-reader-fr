// Où lire un manga japonais depuis la France : les sites gratuits officiels
// des éditeurs, puis les boutiques. Choix vérifiés le 23 déc. 2026 (voir le
// doc « trouver, acheter et lire un manga japonais en numérique ») :
//  - chaque grand éditeur a son site de lecture gratuite (premiers chapitres,
//    épisodes en rotation) ; on y cherche le titre ;
//  - BOOK☆WALKER accepte les achats depuis l'étranger (PayPal) ;
//  - Amazon.co.jp demande un compte japonais avec une adresse au Japon.
// Ajout du 24 déc. : deux sites qui donnent un FICHIER à importer dans Yonde.
//  - マンガ図書館Z (mangaz.com) : depuis sa refonte du 20 oct. 2026, PDF
//    téléchargeable après achat, pour une partie des titres ;
//  - BOOTH (booth.pm) : auteurs indépendants, PDF ou images, parfois gratuits.
// Pour les deux, l'achat depuis la France reste à confirmer par un essai.
// Tout se lit dans l'appli de la boutique ou sur son site : aucune protection
// n'est contournée.

import 'wikidata.dart';

/// Un lien de la fiche « Où le lire ».
class ReadLink {
  const ReadLink(this.name, this.url, this.note, {this.free = false, this.file = false});
  final String name;
  final Uri url;
  final String note; // une ligne en français
  final bool free; // lecture gratuite sur le site
  final bool file; // le site donne un fichier à importer dans Yonde
}

/// Site gratuit officiel d'un éditeur : (motifs du nom de l'éditeur, nom du
/// site, domaine).
const _publisherSites = <(List<String>, String, String)>[
  (['集英社', 'shueisha'], '少年ジャンプ+ (Jump+)', 'shonenjumpplus.com'),
  (['講談社', 'kodansha'], 'マガジンポケット (Magazine Pocket)', 'pocket.shonenmagazine.com'),
  (['小学館', 'shogakukan'], 'サンデーうぇぶり (Sunday Webry)', 'www.sunday-webry.com'),
  (['kadokawa', '角川', 'カドカワ', 'アスキー', 'メディアファクトリー'], 'カドコミ (ComicWalker)', 'comic-walker.com'),
  (['スクウェア・エニックス', 'square enix'], 'マンガUP!', 'magazine.jp.square-enix.com'),
  (['白泉社', 'hakusensha'], 'マンガPark', 'manga-park.com'),
  (['秋田書店', 'akita'], 'マンガクロス', 'mangacross.jp'),
  (['少年画報社'], 'ヤングキングLAB', 'younganimal.com'),
];

/// Le titre à chercher dans les sites japonais : le nom japonais, ou le nom
/// trouvé à défaut.
String searchTitle(MangaHit hit) => hit.japanese ?? hit.title;

Uri _siteSearch(String domain, String title) => Uri.https('www.google.com', '/search', {'q': '$title site:$domain'});

List<ReadLink> whereToRead(MangaHit hit) {
  final title = searchTitle(hit);
  final links = <ReadLink>[];
  for (final (patterns, name, domain) in _publisherSites) {
    final match = hit.publishers.any((p) => patterns.any((m) => p.toLowerCase().contains(m.toLowerCase())));
    if (match) {
      links.add(
        ReadLink(
          name,
          _siteSearch(domain, title),
          'Site gratuit de l’éditeur : premiers chapitres offerts.',
          free: true,
        ),
      );
    }
  }
  if (links.isEmpty) {
    // Éditeur inconnu : on cherche sur les plus grands sites gratuits.
    for (final (_, name, domain) in _publisherSites.take(4)) {
      links.add(ReadLink(name, _siteSearch(domain, title), 'Site gratuit d’un grand éditeur.', free: true));
    }
  }
  links.addAll([
    ReadLink(
      'マンガ図書館Z',
      _siteSearch('www.mangaz.com', title),
      'PDF à télécharger après achat, pour une partie des titres. Surtout des mangas anciens ou indépendants.',
      file: true,
    ),
    ReadLink(
      'BOOTH',
      Uri.https('booth.pm', '/ja/search/$title'),
      'Auteurs indépendants : PDF ou images, parfois gratuits. Paiement par carte ou PayPal.',
      file: true,
    ),
    ReadLink(
      'BOOK☆WALKER',
      Uri.https('bookwalker.jp', '/search/', {'word': title}),
      'Achat possible depuis la France, paiement PayPal. Lecture dans l’appli BOOK☆WALKER.',
    ),
    ReadLink(
      'Amazon.co.jp (Kindle)',
      Uri.https('www.amazon.co.jp', '/s', {'k': title, 'i': 'digital-text'}),
      'Demande un compte japonais avec une adresse au Japon.',
    ),
  ]);
  return links;
}
