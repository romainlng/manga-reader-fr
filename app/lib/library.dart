// La bibliothèque : les mangas de l'utilisateur, leurs pages, et les dossiers
// qui regroupent les tomes d'un même manga.
//
// Les images des pages restent sur le téléphone (dossier de l'appli), jamais
// sur GitHub ni sur le serveur (sauf la page envoyée pour la lecture). Ce
// fichier ne garde que la liste, en JSON, dans shared_preferences.
// Dart pur : testé par test/library_test.dart.

class Manga {
  Manga({
    required this.id,
    required this.title,
    this.titleJa,
    this.volume = 1,
    List<String>? pages,
    this.lastPage = 0,
    DateTime? openedAt,
    this.folderId,
    this.cover,
  })  : pages = pages ?? [],
        openedAt = openedAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  final int id;
  String title;

  /// Titre japonais saisi par l'utilisateur ; null = inconnu
  /// (voir japanese_titles.dart).
  String? titleJa;
  int volume;

  /// Chemins des images, dans l'ordre de lecture.
  final List<String> pages;

  /// Dernière page ouverte (index dans [pages]).
  int lastPage;

  /// Dernière ouverture : sert à trier et à choisir « Reprendre ».
  DateTime openedAt;

  /// Dossier qui contient ce tome ; null = hors dossier.
  int? folderId;

  /// Chemin de la photo de couverture ; null = couverture dessinée.
  String? cover;

  /// Couleur de la couverture, stable pour un même manga.
  int get colorIndex => id % 5;

  /// 0 à 1 : où en est la lecture.
  double get progress => pages.isEmpty ? 0 : (lastPage + 1) / pages.length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (titleJa != null) 'titleJa': titleJa,
        'volume': volume,
        'pages': pages,
        'lastPage': lastPage,
        'openedAt': openedAt.toUtc().toIso8601String(),
        if (folderId != null) 'folderId': folderId,
        if (cover != null) 'cover': cover,
      };

  factory Manga.fromJson(Map<String, dynamic> json) => Manga(
        id: json['id'] as int,
        title: json['title'] as String,
        titleJa: json['titleJa'] as String?,
        volume: json['volume'] as int? ?? 1,
        pages: List<String>.from(json['pages'] as List),
        lastPage: json['lastPage'] as int? ?? 0,
        openedAt: DateTime.tryParse(json['openedAt'] as String? ?? ''),
        folderId: json['folderId'] as int?,
        cover: json['cover'] as String?,
      );
}

/// Un dossier : un nom et, au choix, une photo de couverture. Les tomes
/// pointent vers lui (Manga.folderId).
class MangaFolder {
  MangaFolder({required this.id, required this.name, this.nameJa, this.cover});

  final int id;
  String name;
  String? nameJa; // titre japonais, comme Manga.titleJa
  String? cover;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (nameJa != null) 'nameJa': nameJa,
    if (cover != null) 'cover': cover,
  };

  factory MangaFolder.fromJson(Map<String, dynamic> json) =>
      MangaFolder(
        id: json['id'] as int,
        name: json['name'] as String,
        nameJa: json['nameJa'] as String?,
        cover: json['cover'] as String?,
      );
}

class Library {
  Library([List<Manga>? mangas, List<MangaFolder>? folders]) : mangas = mangas ?? [], folders = folders ?? [];

  final List<Manga> mangas;
  final List<MangaFolder> folders;

  /// Les mangas, le dernier ouvert en premier.
  List<Manga> get recent => [...mangas]..sort((a, b) => b.openedAt.compareTo(a.openedAt));

  /// Le manga à reprendre : le dernier ouvert qui a au moins une page.
  Manga? get current {
    for (final m in recent) {
      if (m.pages.isNotEmpty && m.openedAt.millisecondsSinceEpoch > 0) return m;
    }
    return null;
  }

  /// Les tomes d'un dossier, dans l'ordre.
  List<Manga> inFolder(int folderId) =>
      mangas.where((m) => m.folderId == folderId).toList()..sort((a, b) => a.volume.compareTo(b.volume));

  /// Ce que montre l'écran d'accueil : dossiers ([MangaFolder]) et mangas hors
  /// dossier ([Manga]), le dernier ouvert en premier. Un dossier prend la date
  /// de son tome le plus récent ; un dossier vide va à la fin.
  List<Object> get shelf {
    final dates = <Object, DateTime>{
      for (final f in folders) f: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      for (final m in mangas)
        if (folderOf(m) == null) m: m.openedAt,
    };
    for (final m in mangas) {
      final f = folderOf(m);
      if (f != null && m.openedAt.isAfter(dates[f]!)) dates[f] = m.openedAt;
    }
    return dates.keys.toList()..sort((a, b) => dates[b]!.compareTo(dates[a]!));
  }

  MangaFolder? folderOf(Manga m) => folders.where((f) => f.id == m.folderId).firstOrNull;

  MangaFolder addFolder(String name) {
    final id = folders.fold(0, (n, f) => f.id > n ? f.id : n) + 1;
    final f = MangaFolder(id: id, name: name.trim().isEmpty ? 'Sans nom' : name.trim());
    folders.add(f);
    return f;
  }

  /// Supprime le dossier seulement : ses tomes reviennent dans la bibliothèque.
  void removeFolder(int id) {
    for (final m in inFolder(id)) {
      m.folderId = null;
    }
    folders.removeWhere((f) => f.id == id);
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

  Map<String, dynamic> toJson() => {
        'mangas': [for (final m in mangas) m.toJson()],
        'folders': [for (final f in folders) f.toJson()],
      };

  static Library fromJson(Map<String, dynamic> json) => Library([
        for (final m in json['mangas'] as List) Manga.fromJson(m as Map<String, dynamic>),
      ], [
        // Absent des sauvegardes d'avant le 22 déc.
        for (final f in json['folders'] as List? ?? []) MangaFolder.fromJson(f as Map<String, dynamic>),
      ]);
}
