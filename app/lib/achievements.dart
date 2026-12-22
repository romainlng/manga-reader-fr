// Ce que l'élève a déjà gagné : ses badges et ses kanji, dans l'ordre où ils
// sont arrivés, et le dernier jour où sa série a été fêtée. Comparé à l'état
// présent, il dit ce qu'il y a de nouveau à fêter (ui/celebration.dart).
//
// Dart pur (testé par test/collection_test.dart). Gardé sur le téléphone par
// storage.dart (clé achievements_v1).

import 'app_data.dart';
import 'badges.dart';
import 'progress.dart';

/// Ce qu'il y a à fêter : la série prolongée aujourd'hui, de nouveaux badges,
/// ou les deux.
class News {
  const News({this.streak = 0, this.badges = const []});

  final int streak; // 0 : pas de série à fêter
  final List<BadgeDef> badges;

  bool get isEmpty => streak == 0 && badges.isEmpty;
}

class Achievements {
  Achievements({List<String>? badges, List<String>? kanji, this.streakDay, this.started = false})
    : badges = badges ?? [],
      kanji = kanji ?? [];

  /// Identifiants des badges gagnés, du plus ancien au plus récent. Un badge
  /// gagné le reste, même si on retire ensuite des mots ou des pages.
  final List<String> badges;

  /// Kanji rencontrés, du plus ancien au plus récent.
  final List<String> kanji;

  DateTime? streakDay;

  /// false : jamais comparé. La première fois, ce qui est déjà gagné est noté
  /// sans le fêter (sinon une mise à jour de l'appli lancerait dix fêtes).
  bool started;

  /// Note ce qui est nouveau et le renvoie.
  News sync(AppData data, DateTime now) {
    final fresh = [
      for (final b in allBadges)
        if (!badges.contains(b.id) && b.value(data) >= b.target) b,
    ];
    badges.addAll(fresh.map((b) => b.id));

    // Les mots sont numérotés dans l'ordre où ils ont été ajoutés : leurs
    // kanji arrivent donc dans le bon ordre.
    final seen = kanji.toSet();
    final words = data.vocab.words.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    for (final k in [
      ...data.course.learnedKanji.difference(knownKanji(words.map((w) => w.word))),
      for (final w in words) ...kanjiIn(w.word),
    ]) {
      if (seen.add(k)) kanji.add(k);
    }

    final today = localDay(now);
    var streak = 0;
    if (streakDay != today && data.days.contains(today)) {
      streakDay = today;
      streak = data.streak(now);
    }
    final first = !started;
    started = true;
    return first ? const News() : News(streak: streak, badges: fresh);
  }

  Map<String, dynamic> toJson() => {
    'badges': badges,
    'kanji': kanji,
    'streakDay': streakDay?.toIso8601String(),
    'started': started,
  };

  static Achievements fromJson(Map<String, dynamic> json) => Achievements(
    badges: List<String>.from(json['badges'] as List),
    kanji: List<String>.from(json['kanji'] as List),
    streakDay: DateTime.tryParse(json['streakDay'] as String? ?? ''),
    started: json['started'] as bool? ?? false,
  );
}
