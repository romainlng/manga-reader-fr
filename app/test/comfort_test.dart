// Les réglages de confort du 22 déc : sons, animations, sections repliables,
// historique, avatars, dossiers.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' show Rating, ReviewLog;
import 'package:kana_app/app_prefs.dart';
import 'package:kana_app/main.dart';
import 'package:kana_app/progress.dart';
import 'package:kana_app/sounds.dart';
import 'package:kana_app/ui/avatars.dart';
import 'package:kana_app/ui/cartoon.dart';
import 'package:kana_app/ui/pressable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens_test.dart' show emptyData;

class FakePlayer implements SoundPlayer {
  final played = <Sfx>[], stopped = <Sfx>[];

  @override
  void play(Sfx sound, double volume) => played.add(sound);

  @override
  void stop(Sfx sound) => stopped.add(sound);
}

ReviewLog log(DateTime day) => ReviewLog(cardId: 1, rating: Rating.good, reviewDateTime: day.toUtc());

void main() {
  late FakePlayer player;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    player = FakePlayer();
    sounds
      ..player = player
      ..enabled = true
      ..volume = 0.6;
    animationsEnabled = true;
  });
  tearDown(() => sounds.player = null);

  Widget app(Widget home, {Brightness brightness = Brightness.light}) => MaterialApp(
    theme: buildTheme(brightness),
    home: Scaffold(body: Center(child: home)),
  );

  Future<void> phone(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  group('bruitages', () {
    testWidgets('chaque bouton fait un seul son, un bouton désactivé aucun', (t) async {
      await t.pumpWidget(
        app(
          Column(
            children: [
              CartoonButton(label: 'Lire', onPressed: () {}),
              const CartoonButton(label: 'Grisé', onPressed: null),
              FilledButton(onPressed: () {}, child: const Text('Flutter')),
              CartoonBox(onTap: () {}, child: const Text('Carte')),
            ],
          ),
        ),
      );
      for (final (label, count) in [('Lire', 1), ('Grisé', 1), ('Flutter', 2), ('Carte', 3)]) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(player.played, List.filled(count, Sfx.tap), reason: label);
      }
    });

    testWidgets('un son demandé par l’action remplace le clic', (t) async {
      await t.pumpWidget(app(CartoonButton(label: 'Vérifier', onPressed: () => sounds.play(Sfx.good))));
      await t.tap(find.text('Vérifier'));
      await t.pumpAndSettle();
      expect(player.played, [Sfx.good]);
    });

    test('bonnes réponses d’affilée : la note monte, une erreur repart du bas', () {
      final s = Sounds()..player = player;
      for (var i = 0; i < 7; i++) {
        s.play(Sfx.good);
      }
      expect(player.played, [Sfx.good, Sfx.good2, Sfx.good3, Sfx.good4, Sfx.good5, Sfx.good3, Sfx.good4]);
      player.played.clear();
      s
        ..play(Sfx.wrong)
        ..play(Sfx.good)
        ..play(Sfx.win)
        ..play(Sfx.win);
      expect(player.played, [Sfx.wrong, Sfx.good, Sfx.win, Sfx.win2]);
    });

    test('chaque bruitage a son fichier', () {
      for (final s in Sfx.values) {
        expect(File('assets/sounds/${s.name}.wav').existsSync(), isTrue, reason: s.name);
      }
    });

    test('coupés dans les réglages ou volume à zéro : silence', () {
      final prefs = AppPrefs()..setSfx(false);
      sounds.play(Sfx.win);
      prefs
        ..setSfx(true)
        ..setSfxVolume(0);
      sounds.play(Sfx.win);
      expect(player.played, isEmpty);
      prefs.setSfxVolume(0.5);
      sounds.play(Sfx.win);
      expect(player.played, [Sfx.win]);
    });
  });

  group('animation des boutons', () {
    double scaleOf(WidgetTester t) =>
        t.widget<Transform>(find.descendant(of: find.byType(Pressable), matching: find.byType(Transform)).first).transform.entry(0, 0);

    for (final on in [true, false]) {
      testWidgets(on ? 'le bouton s’enfonce puis revient' : 'désactivée : le bouton ne bouge pas', (t) async {
        animationsEnabled = on;
        await t.pumpWidget(app(CartoonButton(label: 'Lire', onPressed: () {})));
        final finger = await t.startGesture(t.getCenter(find.text('Lire')));
        await t.pump(const Duration(milliseconds: 150));
        await t.pump(const Duration(milliseconds: 150));
        expect(scaleOf(t), on ? lessThan(0.96) : 1);
        await finger.up();
        await t.pumpAndSettle();
        expect(scaleOf(t), 1);
      });
    }
  });

  testWidgets('bouton rond sans couleur : fond blanc en clair, gris en sombre', (t) async {
    for (final (b, fill) in [(Brightness.light, const Color(0xFFFFFFFF)), (Brightness.dark, Cartoon.dark.button)]) {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        app(
          SquareIconButton(icon: Icons.close, tooltip: 'Fermer', onPressed: () {}),
          brightness: b,
        ),
      );
      final paint = t.widget<CustomPaint>(find.descendant(of: find.byType(SquareIconButton), matching: find.byType(CustomPaint)).first);
      expect((paint.painter! as SketchPainter).fill, fill);
    }
    expect(Cartoon.dark.button, isNot(Cartoon.dark.card));
  });

  testWidgets('Cours : toucher le titre d’un palier le replie, et c’est retenu', (t) async {
    await phone(t);
    final data = emptyData();
    await t.pumpWidget(MangaApp(data: data));
    await t.tap(find.byTooltip('Cours'));
    await t.pumpAndSettle();
    // Hiragana et katakana côte à côte, sur la même ligne.
    expect(t.getCenter(find.text('Hiragana')).dy, t.getCenter(find.text('Katakana')).dy);
    expect(find.text('わたしは レオです'), findsOneWidget); // palier en cours, déplié
    await t.tap(find.text('Palier 1 · Se présenter'));
    await t.pumpAndSettle();
    expect(find.text('わたしは レオです'), findsNothing);
    expect(find.text('Palier 2 · La journée'), findsOneWidget); // la section suivante remonte
    expect((await AppPrefs.load()).openSections, isEmpty);
  });

  group('historique', () {
    test('cartes par jour et 3 niveaux', () {
      final monday = DateTime(2026, 12, 21, 9), tuesday = DateTime(2026, 12, 22, 23);
      expect(reviewsPerDay([log(monday), log(monday), log(tuesday)]), {DateTime(2026, 12, 21): 2, DateTime(2026, 12, 22): 1});
      expect([0, 1, 14, 15, 39, 40, 200].map(intensity), [0, 1, 1, 2, 2, 3, 3]);
    });

    testWidgets('toucher l’agenda : mois en cours, puis mois précédents', (t) async {
      await phone(t);
      final now = DateTime.now();
      final before = DateTime(now.year, now.month - 1, 10, 12);
      final data = emptyData();
      data.deck.logs.addAll([log(now), log(before), log(before)]);
      await t.pumpWidget(MangaApp(data: data));
      await t.tap(find.byTooltip('Révision'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Historique'));
      await t.pumpAndSettle();
      expect(find.text('Aujourd’hui : 1 carte'), findsOneWidget);
      await t.tap(find.byTooltip('Mois précédent'));
      await t.pumpAndSettle();
      await t.tap(find.text('10'));
      await t.pumpAndSettle();
      expect(find.textContaining('10 '), findsWidgets);
      expect(find.textContaining(': 2 cartes'), findsOneWidget);
      // Premier mois avec une révision : on ne remonte pas plus loin.
      final back = t.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_left));
      expect(back.onPressed, isNull);
    });
  });

  testWidgets('Profil : choisir un avatar, gardé après redémarrage', (t) async {
    await phone(t);
    final data = emptyData();
    await t.pumpWidget(MangaApp(data: data));
    await t.tap(find.byTooltip('Profil'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Choisir un avatar'));
    await t.pumpAndSettle();
    await t.tap(find.byWidgetPredicate((w) => w is AvatarCircle && w.avatar == Avatar.judoka));
    await t.pumpAndSettle();
    expect(find.byWidgetPredicate((w) => w is AvatarCircle && w.avatar == Avatar.judoka), findsOneWidget);
    expect((await AppPrefs.load()).avatar, 'judoka');
  });

  testWidgets('Bibliothèque : ranger un tome crée le dossier et propose les autres tomes', (t) async {
    await phone(t);
    final data = emptyData();
    final now = DateTime.now().toUtc();
    for (final v in [1, 2]) {
      data.library.add('One Piece', volume: v, now: now).pages.add('$v.jpg');
    }
    data.library.add('Yotsuba', now: now).pages.add('y.jpg');
    await t.pumpWidget(MangaApp(data: data));
    await t.longPress(find.text('T2'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ranger dans un dossier'));
    await t.pumpAndSettle();
    await t.tap(find.text('Créer')); // nom déjà rempli : One Piece
    await t.pumpAndSettle();
    await t.tap(find.text('Ranger')); // les deux tomes sont déjà cochés
    await t.pumpAndSettle();
    final folder = data.library.folders.single;
    expect(folder.name, 'One Piece');
    expect(data.library.inFolder(folder.id).map((m) => m.volume), [1, 2]);

    await t.tap(find.text('2 tomes').first);
    await t.pumpAndSettle();
    expect(find.text('Tome 1'), findsOneWidget);
    expect(find.text('Yotsuba'), findsNothing);
  });
}
