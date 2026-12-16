// Série de jours, semaine en cours, kanji d'un texte.

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart';
import 'package:kana_app/progress.dart';

DateTime d(int day) => DateTime(2026, 12, day);

void main() {
  test('activeDays regroupe les révisions par jour local', () {
    final logs = [
      for (final t in [DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 22), DateTime(2026, 12, 15, 8)])
        ReviewLog(cardId: 1, rating: Rating.good, reviewDateTime: t.toUtc()),
    ];
    expect(activeDays(logs), {d(14), d(15)});
  });

  test('la série finit aujourd’hui ou hier', () {
    final days = {d(12), d(13), d(14), d(15)};
    expect(currentStreak(days, DateTime(2026, 12, 15, 20)), 4);
    expect(currentStreak(days, DateTime(2026, 12, 16, 8)), 4); // pas encore révisé aujourd'hui
    expect(currentStreak(days, DateTime(2026, 12, 17, 8)), 0); // un jour sauté
  });

  test('la série traverse un changement de mois', () {
    final days = {DateTime(2026, 11, 30), DateTime(2026, 12, 1)};
    expect(currentStreak(days, DateTime(2026, 12, 1)), 2);
  });

  test('bestStreak trouve la plus longue série', () {
    expect(bestStreak({}), 0);
    expect(bestStreak({d(1), d(2), d(3), d(10), d(11)}), 3);
  });

  test('weekStatus : lundi à dimanche, null pour les jours à venir', () {
    // 16 déc. 2026 est un mercredi.
    expect(weekStatus({d(14), d(16)}, d(16)), [true, false, true, null, null, null, null]);
  });

  test('kanjiIn garde les kanji, sans doublon, dans l’ordre', () {
    expect(kanjiIn('日本の日々、食べる！'), ['日', '本', '々', '食']);
    expect(kanjiIn('ひらがなとカタカナ'), isEmpty);
    expect(knownKanji(['食べる', '日本']), {'食', '日', '本'});
  });
}
