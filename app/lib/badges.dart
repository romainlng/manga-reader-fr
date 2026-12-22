// Les 39 badges du Profil : ce qu'il faut faire pour les gagner, et leur
// dessin (forme, couleur, signe). Chaque famille a sa forme de médaille.
//
// L'identifiant d'un badge est enregistré sur le téléphone : ne pas le changer.

import 'dart:ui' show Color;

import 'app_data.dart';
import 'ui/cartoon.dart';
import 'ui/drawings.dart';

enum BadgeFamily {
  reading('Lecture'),
  kana('Kana'),
  kanji('Kanji'),
  grammar('Grammaire'),
  words('Mots'),
  streak('Série'),
  reviews('Révisions'),
  surprise('Surprises');

  const BadgeFamily(this.label);

  final String label;
}

class BadgeDef {
  const BadgeDef({
    required this.id,
    required this.family,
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

  final String id;
  final BadgeFamily family;
  final String name;
  final String howTo; // comment le gagner
  final MedalShape shape;
  final Color color, ribbon;
  final int target;
  final int Function(AppData) value; // où en est l'élève
  final String? glyph, caption;
  final bool flame;

  bool earned(AppData d) => d.achievements.badges.contains(id) || value(d) >= target;

  /// Avancée de 0 à 1.
  double progress(AppData d) => (value(d) / target).clamp(0.0, 1.0);
}

int _pages(AppData d) => d.library.pageCount;
int _finished(AppData d) => d.library.mangas.where((m) => m.pages.length >= 10 && m.progress >= 1).length;
int _hira(AppData d) => d.hiraganaIntroduced;
int _kata(AppData d) => d.katakanaIntroduced;
int _kanji(AppData d) => d.course.learnedKanji.length;
int _allKanji(AppData d) => d.knownKanjiSet.length;
int _units(AppData d) => d.grammar.done.length;
int _words(AppData d) => d.vocab.words.length;
int _record(AppData d) => d.record;
int _reviews(AppData d) => d.reviewCount;

/// 1 si au moins une révision a été faite à une heure qui convient.
int _atHour(AppData d, bool Function(int hour) ok) =>
    [...d.deck.logs, ...d.vocab.logs].any((l) => ok(l.reviewDateTime.toLocal().hour)) ? 1 : 0;

BadgeDef _lecture(String id, String name, String howTo, int target, String glyph, int Function(AppData) value) =>
    BadgeDef(
      id: id,
      family: BadgeFamily.reading,
      name: name,
      howTo: howTo,
      shape: MedalShape.hexagon,
      color: Pastel.sky,
      ribbon: Pastel.yellow,
      target: target,
      value: value,
      glyph: glyph,
    );

BadgeDef _kanjiN(
  String id,
  String name,
  String howTo,
  int target,
  String glyph,
  Color ribbon,
  int Function(AppData) value,
) => BadgeDef(
  id: id,
  family: BadgeFamily.kanji,
  name: name,
  howTo: howTo,
  shape: MedalShape.hexagon,
  color: Pastel.mint,
  ribbon: ribbon,
  target: target,
  value: value,
  glyph: glyph,
);

BadgeDef _grammar(int n, String name, String howTo) => BadgeDef(
  id: 'grammar_$n',
  family: BadgeFamily.grammar,
  name: name,
  howTo: howTo,
  shape: MedalShape.shield,
  color: Pastel.pink,
  ribbon: Pastel.mint,
  target: n,
  value: _units,
  glyph: '文',
  caption: '$n',
);

BadgeDef _wordsN(int n, [String? label]) => BadgeDef(
  id: 'words_$n',
  family: BadgeFamily.words,
  name: '${label ?? n} mots',
  howTo: 'Ajoute ${label ?? n} mots à ta collection, en lisant ou avec les cours.',
  shape: MedalShape.circle,
  color: Pastel.yellow,
  ribbon: Pastel.sky,
  target: n,
  value: _words,
  glyph: '語',
  caption: label ?? '$n',
);

BadgeDef _streak(int n) => BadgeDef(
  id: 'streak_$n',
  family: BadgeFamily.streak,
  name: '$n jours d’affilée',
  howTo: 'Révise au moins une carte $n jours de suite.',
  shape: MedalShape.star,
  color: Pastel.flame,
  ribbon: Pastel.yellow,
  target: n,
  value: _record,
  flame: true,
  caption: '$n',
);

BadgeDef _reviewsN(int n, String label) => BadgeDef(
  id: 'reviews_$n',
  family: BadgeFamily.reviews,
  name: '$label révisions',
  howTo: 'Fais $label révisions de cartes (kana et mots).',
  shape: MedalShape.shield,
  color: Pastel.lavender,
  ribbon: Pastel.mint,
  target: n,
  value: _reviews,
  glyph: '習',
  caption: label,
);

BadgeDef _surprise(
  String id,
  String name,
  String howTo,
  int target,
  String glyph,
  int Function(AppData) value, {
  String? caption,
}) => BadgeDef(
  id: id,
  family: BadgeFamily.surprise,
  name: name,
  howTo: howTo,
  shape: MedalShape.star,
  color: Pastel.lavender,
  ribbon: Pastel.pink,
  target: target,
  value: value,
  glyph: glyph,
  caption: caption,
);

final List<BadgeDef> allBadges = [
  _lecture(
    'manga_1',
    'Premier manga',
    'Ajoute un premier manga à ta bibliothèque.',
    1,
    '本',
    (d) => d.library.mangas.length,
  ),
  _lecture('manga_5', '5 mangas', 'Range 5 mangas dans ta bibliothèque.', 5, '棚', (d) => d.library.mangas.length),
  _lecture('pages_10', '10 pages', 'Importe 10 pages de manga.', 10, '10', _pages),
  _lecture('pages_100', '100 pages', 'Importe 100 pages de manga.', 100, '100', _pages),
  _lecture('pages_500', '500 pages', 'Importe 500 pages de manga.', 500, '500', _pages),
  _lecture(
    'finished_1',
    'Mot de la fin',
    'Atteins la dernière page d’un manga d’au moins 10 pages.',
    1,
    '完',
    _finished,
  ),

  BadgeDef(
    id: 'hira_5',
    family: BadgeFamily.kana,
    name: 'Première rangée',
    howTo: 'Apprends ta première rangée de hiragana (あいうえお).',
    shape: MedalShape.rosette,
    color: Pastel.pink,
    ribbon: Pastel.sky,
    target: 5,
    value: _hira,
    glyph: 'あ',
  ),
  BadgeDef(
    id: 'hira_71',
    family: BadgeFamily.kana,
    name: 'Hiragana',
    howTo: 'Apprends les 71 hiragana (onglet Cours).',
    shape: MedalShape.rosette,
    color: Pastel.pink,
    ribbon: Pastel.yellow,
    target: 71,
    value: _hira,
    glyph: 'ひ',
  ),
  BadgeDef(
    id: 'kata_5',
    family: BadgeFamily.kana,
    name: 'Premiers katakana',
    howTo: 'Apprends ta première rangée de katakana (アイウエオ).',
    shape: MedalShape.rosette,
    color: Pastel.sky,
    ribbon: Pastel.pink,
    target: 5,
    value: _kata,
    glyph: 'ア',
  ),
  BadgeDef(
    id: 'kata_71',
    family: BadgeFamily.kana,
    name: 'Katakana',
    howTo: 'Apprends les 71 katakana (onglet Cours).',
    shape: MedalShape.rosette,
    color: Pastel.sky,
    ribbon: Pastel.yellow,
    target: 71,
    value: _kata,
    glyph: 'カ',
  ),

  _kanjiN('kanji_8', 'Premiers kanji', 'Termine la 1re leçon de kanji.', 8, '一', Pastel.pink, _kanji),
  _kanjiN('kanji_40', '40 kanji', 'Termine 5 leçons de kanji (40 kanji).', 40, '中', Pastel.lavender, _kanji),
  _kanjiN('kanji_80', '80 kanji', 'Termine les 10 leçons : les 80 kanji de 1re année.', 80, '字', Pastel.yellow, _kanji),
  _kanjiN(
    'known_150',
    '150 kanji',
    'Rassemble 150 kanji dans ta collection, cours et lectures compris.',
    150,
    '漢',
    Pastel.sky,
    _allKanji,
  ),
  _kanjiN(
    'known_300',
    '300 kanji',
    'Rassemble 300 kanji dans ta collection, cours et lectures compris.',
    300,
    '達',
    Pastel.flame,
    _allKanji,
  ),
  BadgeDef(
    id: 'basics',
    family: BadgeFamily.kanji,
    name: 'Bases complètes',
    howTo: 'Apprends tous les kana et les 80 premiers kanji.',
    shape: MedalShape.star,
    color: Pastel.yellow,
    ribbon: Pastel.pink,
    target: 71 + 71 + 80,
    value: (d) => _hira(d) + _kata(d) + _kanji(d),
    glyph: '全',
  ),

  _grammar(1, 'Première unité', 'Termine une unité de grammaire (onglet Cours).'),
  _grammar(8, '8 unités', 'Termine 8 unités de grammaire, soit un palier.'),
  _grammar(24, '24 unités', 'Termine 24 unités de grammaire : la moitié du cours.'),
  _grammar(48, 'Grammaire complète', 'Termine les 48 unités de grammaire.'),

  _wordsN(10),
  _wordsN(50),
  _wordsN(100),
  _wordsN(300),
  _wordsN(1000, '1 000'),

  _streak(3),
  _streak(7),
  _streak(14),
  _streak(30),
  _streak(100),
  _streak(365),

  _reviewsN(100, '100'),
  _reviewsN(1000, '1 000'),
  _reviewsN(5000, '5 000'),

  _surprise(
    'early',
    'Lève-tôt',
    'Révise une carte entre 5 h et 7 h du matin.',
    1,
    '朝',
    (d) => _atHour(d, (h) => h >= 5 && h < 7),
  ),
  _surprise(
    'night',
    'Oiseau de nuit',
    'Révise une carte entre 23 h et 2 h du matin.',
    1,
    '夜',
    (d) => _atHour(d, (h) => h >= 23 || h < 2),
  ),
  _surprise(
    'day_50',
    'Grande forme',
    'Révise 50 cartes dans la même journée.',
    50,
    '力',
    (d) => d.bestDay,
    caption: '50',
  ),
  _surprise(
    'day_100',
    'Inarrêtable',
    'Révise 100 cartes dans la même journée.',
    100,
    '炎',
    (d) => d.bestDay,
    caption: '100',
  ),
  _surprise(
    'collector',
    'Bibliothécaire',
    'Crée 3 dossiers dans ta bibliothèque.',
    3,
    '箱',
    (d) => d.library.folders.length,
  ),
];
