// La bibliothèque : les mangas de l'utilisateur et leurs pages.
//
// Les images des pages restent sur le téléphone (dossier de l'appli), jamais
// sur GitHub ni sur le serveur (sauf la page envoyée pour la lecture). Ce
// fichier ne garde que la liste, en JSON, dans shared_preferences.
// Dart pur : testé par test/library_test.dart.

class Manga {
  Manga({
    required this.id,
    required this.title,
    this.volume = 1,
    List<String>? pages,
    this.lastPage = 0,
    DateTime? openedAt,
  })  : pages = pages ?? [],
        openedAt = openedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  final int id;
  String title;
  int volume;

  /// Chemins des images, dans l'ordre de lecture.
  final List<String> pages;

  /// Dernière page ouverte (index dans [pages]).
  int lastPage;

  /// Dernière ouverture : sert à trier et à choisir « Reprendre ».
  DateTime openedAt;

  /// Couleur de la couverture, stable pour un même manga.
  int get colorIndex => id % 5;

  /// 0 à 1 : où en est la lecture.
  double get progress => pages.isEmpty ? 0 : (lastPage + 1) / pages.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'volume': volume,
        'pages': pages,
        'lastPage': lastPage,
        'openedAt': openedAt.toUtc().toIso8601String(),
      };

  factory Manga.fromJson(Map<String, dynamic> json) => Manga(
        id: json['id'] as int,
        title: json['title'] as String,
        volume: json['volume'] as int? ?? 1,
        pages: List<String>.from(json['pages'] as List),
        lastPage: json['lastPage'] as int? ?? 0,
        openedAt: DateTime.tryParse(json['openedAt'] as String? ?? ''),
      );
}

class Library {
  Library([List<Manga>? mangas]) : mangas = mangas ?? [];

  final List<Manga> mangas;

  /// Les mangas, le dernier ouvert en premier.
  List<Manga> get recent => [...mangas]..sort((a, b) => b.openedAt.compareTo(a.openedAt));

  /// Le manga à reprendre : le dernier ouvert qui a au moins une page.
  Manga? get current {
    for (final m in recent) {
      if (m.pages.isNotEmpty && m.openedAt.millisecondsSinceEpoch > 0) return m;
    }
    return null;
  }

  int get pageCount => mangas.fold(0, (n, m) => n + m.pages.length);

  Manga add(String title, {int volume = 1, required DateTime now}) {
    final id = mangas.isEmpty ? 1 : mangas.map((m) => m.id).reduce((a, b) => a > b ? a : b) + 1;
    final m = Manga(id: id, title: title.trim().isEmpty ? 'Sans titre' : title.trim(), volume: volume, openedAt: now);
    mangas.add(m);
    return m;
  }

  void remove(int id) => mangas.removeWhere((m) => m.id == id);

  Manga? byId(int id) {
    for (final m in mangas) {
      if (m.id == id) return m;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {'mangas': [for (final m in mangas) m.toJson()]};

  static Library fromJson(Map<String, dynamic> json) => Library([
        for (final m in json['mangas'] as List) Manga.fromJson(m as Map<String, dynamic>),
      ]);
}
