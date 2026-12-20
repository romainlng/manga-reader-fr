// Avancée dans les cours de kanji : les leçons terminées (numéros à partir de
// 0). Gardée sur le téléphone par storage.dart (clé kanji_lessons_v1).
//
// Dart pur (testé par test/course_test.dart).

import 'kanji_lessons.dart';

class CourseProgress {
  CourseProgress([Set<int>? done]) : done = done ?? {};

  final Set<int> done;

  /// Kanji appris dans les leçons terminées.
  Set<String> get learnedKanji => kanjiOfLessons(done);

  /// Une leçon s'ouvre quand la précédente est terminée.
  bool isUnlocked(int lesson) => lesson == 0 || done.contains(lesson - 1);

  /// La prochaine leçon à faire (null : toutes sont terminées).
  int? get nextLesson {
    for (var i = 0; i < kanjiLessons.length; i++) {
      if (!done.contains(i)) return i;
    }
    return null;
  }

  List<int> toJson() => done.toList()..sort();

  static CourseProgress fromJson(List<dynamic> json) => CourseProgress({for (final i in json) i as int});
}
