// Les 20 badges du Profil : ce qu'il faut faire pour les gagner, et leur
// dessin (forme, couleur, signe). Chaque famille a sa forme de médaille.

import 'dart:ui' show Color;

import 'app_data.dart';
import 'ui/cartoon.dart';
import 'ui/drawings.dart';

class BadgeDef {
  const BadgeDef({
    required this.name,
    required this.howTo,
    required this.shape,
    required this.color,
    required this.ribbon,
    required this.target,
    required this.value,
    this.glyph,
    this.caption,
    this.flame = false,
  });

  final String name;
  final String howTo; // comment le gagner
  final MedalShape shape;
  final Color color, ribbon;
  final int target;
  final int Function(AppData) value; // où en est l'élève
  final String? glyph, caption;
  final bool flame;

  bool earned(AppData d) => value(d) >= target;

  /// Avancée de 0 à 1.
  double progress(AppData d) => (value(d) / target).clamp(0.0, 1.0);
}

int _pages(AppData d) => d.library.pageCount;
int _hira(AppData d) => d.hiraganaIntroduced;
int _kata(AppData d) => d.katakanaIntroduced;
int _kanji(AppData d) => d.course.learnedKanji.length;
int _words(AppData d) => d.vocab.words.length;
int _record(AppData d) => d.record;
int _reviews(AppData d) => d.reviewCount;

BadgeDef _lecture(String name, String howTo, int target, String glyph, int Function(AppData) value) => BadgeDef(
  name: name, howTo: howTo, shape: MedalShape.hexagon, color: Pastel.sky, ribbon: Pastel.yellow,
  target: target, value: value, glyph: glyph,
);

BadgeDef _words10(int n) => BadgeDef(
  name: '$n mots', howTo: 'Ajoute $n mots à ta collection depuis les bulles ou les histoires.',
  shape: MedalShape.circle, color: Pastel.yellow, ribbon: Pastel.sky, target: n, value: _words, glyph: '語', caption: '$n',
);

BadgeDef _streak(int n) => BadgeDef(
  name: '$n jours d’affilée', howTo: 'Révise au moins une carte $n jours de suite.',
  shape: MedalShape.star, color: Pastel.flame, ribbon: Pastel.yellow, target: n, value: _record, flame: true, caption: '$n',
);

BadgeDef _reviewsN(int n, String label) => BadgeDef(
  name: '$label révisions', howTo: 'Fais $label révisions de cartes (kana et mots).',
  shape: MedalShape.shield, color: Pastel.lavender, ribbon: Pastel.mint, target: n, value: _reviews, glyph: '習', caption: label,
);

final List<BadgeDef> allBadges = [
  // Lecture
  _lecture('Premier manga', 'Ajoute un premier manga à ta bibliothèque.', 1, '本', (d) => d.library.mangas.length),
  _lecture('10 pages', 'Importe 10 pages de manga.', 10, '10', _pages),
  _lecture('100 pages', 'Importe 100 pages de manga.', 100, '100', _pages),
  // Kana
  BadgeDef(name: 'Première rangée', howTo: 'Apprends ta première rangée de hiragana (あいうえお).',
      shape: MedalShape.rosette, color: Pastel.pink, ribbon: Pastel.sky, target: 5, value: _hira, glyph: 'あ'),
  BadgeDef(name: 'Hiragana', howTo: 'Apprends les 71 hiragana (onglet Cours).',
      shape: MedalShape.rosette, color: Pastel.pink, ribbon: Pastel.yellow, target: 71, value: _hira, glyph: 'ひ'),
  BadgeDef(name: 'Premiers katakana', howTo: 'Apprends ta première rangée de katakana (アイウエオ).',
      shape: MedalShape.rosette, color: Pastel.sky, ribbon: Pastel.pink, target: 5, value: _kata, glyph: 'ア'),
  BadgeDef(name: 'Katakana', howTo: 'Apprends les 71 katakana (onglet Cours).',
      shape: MedalShape.rosette, color: Pastel.sky, ribbon: Pastel.yellow, target: 71, value: _kata, glyph: 'カ'),
  // Kanji
  BadgeDef(name: 'Premiers kanji', howTo: 'Termine la 1re leçon de kanji.',
      shape: MedalShape.hexagon, color: Pastel.mint, ribbon: Pastel.pink, target: 8, value: _kanji, glyph: '一'),
  BadgeDef(name: '40 kanji', howTo: 'Termine 5 leçons de kanji (40 kanji).',
      shape: MedalShape.hexagon, color: Pastel.mint, ribbon: Pastel.lavender, target: 40, value: _kanji, glyph: '中'),
  BadgeDef(name: '80 kanji', howTo: 'Termine les 10 leçons : les 80 kanji de 1re année.',
      shape: MedalShape.hexagon, color: Pastel.mint, ribbon: Pastel.yellow, target: 80, value: _kanji, glyph: '字'),
  // Mots
  _words10(10), _words10(50), _words10(100), _words10(300),
  // Série
  _streak(3), _streak(7), _streak(30),
  // Révisions
  _reviewsN(100, '100'), _reviewsN(1000, '1 000'),
  // Tout le niveau débutant
  BadgeDef(name: 'Bases complètes', howTo: 'Apprends tous les kana et les 80 premiers kanji.',
      shape: MedalShape.star, color: Pastel.yellow, ribbon: Pastel.pink, target: 71 + 71 + 80,
      value: (d) => _hira(d) + _kata(d) + _kanji(d), glyph: '全'),
];
