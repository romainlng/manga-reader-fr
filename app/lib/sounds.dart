// Les bruitages de l'appli (fabriqués par scripts/make_sounds.py, et par
// make_intro_sound.py pour l'ouverture), joués par le paquet audioplayers
// (licence MIT).
//
// Un seul endroit déclenche le son des boutons : [SoundSplash], l'onde que
// Flutter dessine quand on touche un élément cliquable. Tout ce qui se touche
// (boutons, cartes, lignes de liste) fait donc le même petit bruit, sans rien
// ajouter dans les écrans. Un écran ne demande un son que s'il a un sens
// particulier : `sounds.play(Sfx.good)` pour une réponse juste, par exemple.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// Le nom de chaque valeur est celui de son fichier dans assets/sounds/.
///
/// good à good5 et win à win3 sont des variantes : les écrans demandent
/// [good] ou [win], et [Sounds] choisit laquelle.
enum Sfx {
  tap, tab1, tab2, tab3, tab4, on, off, //
  good, good2, good3, good4, good5, wrong,
  stroke, // un trait bien tracé
  kanji, // un kanji écrit en entier
  flip, // la réponse se retourne
  learned, // un caractère ou un mot appris, un mot ajouté
  start, // début d'un Randori
  win, win2, win3, // série terminée
  lesson, // leçon ou unité terminée
  streak, badge, intro,
}

/// Qui joue vraiment le son (remplacé dans les tests).
abstract class SoundPlayer {
  void play(Sfx sound, double volume);

  void stop(Sfx sound) {}
}

class Sounds {
  /// null : aucun son (tests, ou lecteur indisponible).
  SoundPlayer? player;
  bool enabled = true;
  double volume = 0.6; // 0 à 1
  bool haptics = true; // vibrations

  bool _tapPending = false;
  int _run = 0; // bonnes réponses d'affilée
  int _wins = 0;

  static const _good = [Sfx.good, Sfx.good2, Sfx.good3, Sfx.good4, Sfx.good5];
  static const _win = [Sfx.win, Sfx.win2, Sfx.win3];

  /// Les bonnes réponses montent la gamme tant qu'on ne se trompe pas, puis
  /// tournent sur les trois notes du haut ; les fins de série alternent.
  Sfx _variant(Sfx sound) {
    if (sound == Sfx.wrong) _run = 0;
    return switch (sound) {
      Sfx.good => _good[_run < 5 ? _run++ : 2 + (_run++ - 5) % 3],
      Sfx.win => _win[_wins++ % 3],
      _ => sound,
    };
  }

  /// Le bruit d'un bouton. Il attend la fin du geste en cours : si l'action du
  /// bouton demande elle-même un son (réponse juste…), elle passe devant et on
  /// n'entend pas les deux à la fois.
  void tap() {
    if (_tapPending) return;
    _tapPending = true;
    scheduleMicrotask(() {
      if (_tapPending) play(Sfx.tap);
    });
  }

  void play(Sfx sound) {
    _tapPending = false;
    if (haptics) _vibrate(sound);
    if (enabled && volume > 0) player?.play(_variant(sound), volume);
  }

  void stop(Sfx sound) => player?.stop(sound);
}

/// Une vibration courte pour ce qui compte, rien pour un simple bouton. Ne
/// demande aucune permission à Android.
void _vibrate(Sfx sound) => switch (sound) {
  Sfx.good || Sfx.kanji || Sfx.learned => HapticFeedback.lightImpact(),
  Sfx.wrong || Sfx.win || Sfx.lesson => HapticFeedback.mediumImpact(),
  Sfx.streak || Sfx.badge => HapticFeedback.heavyImpact(),
  _ => null,
};

/// Les bruitages de l'appli.
final Sounds sounds = Sounds();

/// Lecteur du téléphone : un lecteur prêt par son, en mode « faible latence »
/// (le son est déjà en mémoire quand on touche le bouton).
class DeviceSoundPlayer implements SoundPlayer {
  final _players = <Sfx, AudioPlayer>{};

  /// Prépare un son. À attendre pour [Sfx.intro], joué dès l'ouverture.
  Future<void> prepare(Sfx s) async {
    // Pas de « focus audio » : un clic ne doit pas couper la musique que tu
    // écoutes en même temps. Usage « jeu » = volume multimédia du téléphone.
    // L'ouverture parle toute seule : usage « système », donc muette quand le
    // téléphone est en silencieux ou en vibreur.
    final context = AudioContext(
      android: AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: s == Sfx.intro ? AndroidUsageType.assistanceSonification : AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
    );
    try {
      final p = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.setAudioContext(context);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSource(AssetSource('sounds/${s.name}.wav'));
      _players[s] = p;
    } catch (e) {
      debugPrint('Bruitage ${s.name} indisponible : $e');
    }
  }

  /// Prépare tous les autres sons.
  Future<void> load() async {
    for (final s in Sfx.values) {
      if (!_players.containsKey(s) && s != Sfx.intro) await prepare(s);
    }
  }

  @override
  void play(Sfx sound, double volume) => unawaited(_play(sound, volume));

  @override
  void stop(Sfx sound) => _players[sound]?.stop().ignore();

  Future<void> _play(Sfx sound, double volume) async {
    final p = _players[sound];
    if (p == null) return;
    try {
      await p.stop(); // deux touchers rapprochés : on repart du début
      await p.setVolume(volume);
      await p.resume();
    } catch (e) {
      debugPrint('Bruitage ${sound.name} impossible : $e');
    }
  }
}

/// L'onde habituelle de Flutter (InkRipple), qui fait aussi le bruit du
/// bouton quand le toucher est confirmé (pas quand le doigt défile).
class SoundSplash extends InkRipple {
  SoundSplash._({
    required super.controller,
    required super.referenceBox,
    required super.position,
    required super.color,
    required super.textDirection,
    super.containedInkWell,
    super.rectCallback,
    super.borderRadius,
    super.customBorder,
    super.radius,
    super.onRemoved,
  });

  static const InteractiveInkFeatureFactory factory = _SoundSplashFactory();

  @override
  void confirm() {
    super.confirm();
    sounds.tap();
  }
}

class _SoundSplashFactory extends InteractiveInkFeatureFactory {
  const _SoundSplashFactory();

  @override
  InteractiveInkFeature create({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required Color color,
    required TextDirection textDirection,
    bool containedInkWell = false,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    double? radius,
    VoidCallback? onRemoved,
  }) => SoundSplash._(
    controller: controller,
    referenceBox: referenceBox,
    position: position,
    color: color,
    textDirection: textDirection,
    containedInkWell: containedInkWell,
    rectCallback: rectCallback,
    borderRadius: borderRadius,
    customBorder: customBorder,
    radius: radius,
    onRemoved: onRemoved,
  );
}
