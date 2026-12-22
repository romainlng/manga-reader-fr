// Petits calculs de progression, en Dart pur (testés par test/progress_test.dart) :
// série de jours d'affilée, kanji d'un texte, kanji déjà connus.

import 'package:fsrs/fsrs.dart';

/// Le jour local (sans l'heure) d'un instant.
DateTime localDay(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Les jours (locaux) où au moins une carte a été révisée.
Set<DateTime> activeDays(Iterable<ReviewLog> logs) =>
    {for (final l in logs) localDay(l.reviewDateTime)};

/// Nombre de révisions faites chaque jour (local). Les jours sans rien n'y
/// sont pas.
Map<DateTime, int> reviewsPerDay(Iterable<ReviewLog> logs) {
  final out = <DateTime, int>{};
  for (final l in logs) {
    out.update(localDay(l.reviewDateTime), (n) => n + 1, ifAbsent: () => 1);
  }
  return out;
}

/// Seuils (en cartes par jour) des niveaux 2 et 3 du calendrier.
const mediumDay = 15, bigDay = 40;

/// Intensité d'une journée : 0 (rien), 1 (léger), 2 (moyen) ou 3 (intense).
int intensity(int reviews) => switch (reviews) {
  <= 0 => 0,
  < mediumDay => 1,
  < bigDay => 2,
  _ => 3,
};

/// Série en cours : nombre de jours d'affilée avec au moins une révision,
/// en finissant aujourd'hui ou hier (la série n'est pas perdue tant que la
/// journée n'est pas finie).
int currentStreak(Set<DateTime> days, DateTime today) {
  var day = localDay(today);
  if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(day)) {
    n++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return n;
}

/// Plus longue série jamais faite.
int bestStreak(Set<DateTime> days) {
  final sorted = days.toList()..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final d in sorted) {
    final next = prev == null ? null : DateTime(prev.year, prev.month, prev.day + 1);
    run = (next != null && d == next) ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}

/// Les 7 jours de la semaine en cours (lundi à dimanche), avec pour chacun :
/// fait (true), pas fait (false), ou à venir (null).
List<bool?> weekStatus(Set<DateTime> days, DateTime today) {
  final t = localDay(today);
  final monday = DateTime(t.year, t.month, t.day - (t.weekday - 1));
  return [
    for (var i = 0; i < 7; i++)
      () {
        final d = DateTime(monday.year, monday.month, monday.day + i);
        if (d.isAfter(t)) return null;
        return days.contains(d);
      }(),
  ];
}

/// Nombre de révisions faites aujourd'hui (jour local).
int reviewsToday(Iterable<ReviewLog> logs, DateTime now) {
  final today = localDay(now);
  return logs.where((l) => localDay(l.reviewDateTime) == today).length;
}

/// Un caractère est-il un kanji ? (bloc CJK principal et extension A, plus 々)
bool isKanji(String ch) {
  if (ch.isEmpty) return false;
  final c = ch.runes.first;
  return (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0x3400 && c <= 0x4DBF) || c == 0x3005;
}

/// Les kanji d'un texte, sans doublon, dans l'ordre d'apparition.
List<String> kanjiIn(String text) {
  final seen = <String>{};
  return [
    for (final r in text.runes)
      if (isKanji(String.fromCharCode(r)) && seen.add(String.fromCharCode(r)))
        String.fromCharCode(r),
  ];
}

/// Les kanji « connus » : ceux qui apparaissent dans un mot de la collection.
Set<String> knownKanji(Iterable<String> words) => {for (final w in words) ...kanjiIn(w)};
