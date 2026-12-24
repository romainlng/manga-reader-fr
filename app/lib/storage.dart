// Sauvegarde du paquet sur le téléphone (fourni).
//
// shared_preferences stocke des petites valeurs (texte, nombres) qui survivent
// à la fermeture de l'appli. On y range tout le paquet sous forme de texte
// JSON (voir Deck.toJson et Deck.fromJson).

import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import 'achievements.dart';
import 'confusions.dart';
import 'course/course_progress.dart';
import 'course/grammar.dart';
import 'deck.dart';
import 'library.dart';
import 'vocab_deck.dart';

const String _key = 'deck_v1';

/// Met de côté une sauvegarde illisible. Sans cela, le prochain
/// enregistrement l'écraserait, et une progression réparable serait perdue.
Future<void> _keepBroken(SharedPreferences prefs, String key, String text) =>
    prefs.setString('${key}_illisible', text);

Future<Deck> loadDeck() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_key);
  if (text == null) return Deck(); // premier lancement
  try {
    return Deck.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    // Sauvegarde illisible (par exemple « {} » écrit par une ancienne
    // version) : plutôt que de planter au démarrage, on repart de zéro.
    debugPrint('Sauvegarde illisible, nouveau paquet : $e');
    await _keepBroken(prefs, _key, text);
    return Deck();
  }
}

Future<void> saveDeck(Deck deck) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, jsonEncode(deck.toJson()));
}

const String _vocabKey = 'vocab_v1';

Future<VocabDeck> loadVocab() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_vocabKey);
  if (text == null) return VocabDeck();
  try {
    return VocabDeck.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('Vocabulaire illisible, nouveau paquet : $e');
    await _keepBroken(prefs, _vocabKey, text);
    return VocabDeck();
  }
}

Future<void> saveVocab(VocabDeck deck) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_vocabKey, jsonEncode(deck.toJson()));
}

const String _libraryKey = 'library_v1';

Future<Library> loadLibrary() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_libraryKey);
  if (text == null) return Library();
  try {
    return Library.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('Bibliothèque illisible, nouvelle liste : $e');
    await _keepBroken(prefs, _libraryKey, text);
    return Library();
  }
}

Future<void> saveLibrary(Library library) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_libraryKey, jsonEncode(library.toJson()));
}

const String _courseKey = 'kanji_lessons_v1';

Future<CourseProgress> loadCourse() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_courseKey);
  if (text == null) return CourseProgress();
  try {
    return CourseProgress.fromJson(jsonDecode(text) as List<dynamic>);
  } catch (e) {
    debugPrint('Avancée des cours illisible, on repart de zéro : $e');
    await _keepBroken(prefs, _courseKey, text);
    return CourseProgress();
  }
}

Future<void> saveCourse(CourseProgress course) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_courseKey, jsonEncode(course.toJson()));
}

const String _grammarKey = 'grammar_v1';

Future<GrammarProgress> loadGrammar() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_grammarKey);
  if (text == null) return GrammarProgress();
  try {
    return GrammarProgress.fromJson(jsonDecode(text) as List<dynamic>);
  } catch (e) {
    debugPrint('Avancée en grammaire illisible, on repart de zéro : $e');
    await _keepBroken(prefs, _grammarKey, text);
    return GrammarProgress();
  }
}

Future<void> saveGrammar(GrammarProgress grammar) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_grammarKey, jsonEncode(grammar.toJson()));
}

const String _achievementsKey = 'achievements_v1';

Future<Achievements> loadAchievements() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_achievementsKey);
  if (text == null) return Achievements();
  try {
    return Achievements.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('Badges illisibles, on les recompte : $e');
    await _keepBroken(prefs, _achievementsKey, text);
    return Achievements();
  }
}

Future<void> saveAchievements(Achievements achievements) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_achievementsKey, jsonEncode(achievements.toJson()));
}

const String _confusionsKey = 'confusions_v1';

Future<Confusions> loadConfusions() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_confusionsKey);
  if (text == null) return Confusions();
  try {
    return Confusions.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } catch (e) {
    debugPrint('Confusions illisibles, on repart de zéro : $e');
    await _keepBroken(prefs, _confusionsKey, text);
    return Confusions();
  }
}

Future<void> saveConfusions(Confusions confusions) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_confusionsKey, jsonEncode(confusions.toJson()));
}
