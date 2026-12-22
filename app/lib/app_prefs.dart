// Préférences de l'appli (thème, furigana, traduction, bulles entourées, pseudo, avatar, sons, animations, calcul), gardées sur le téléphone.
//
// ChangeNotifier : les écrans qui écoutent ces réglages sont redessinés dès
// qu'un réglage change (par exemple le thème, depuis l'écran Réglages).

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings.dart' show serverModeAvailable;
import 'sounds.dart';
import 'speech.dart' show VoiceSpeed, speechSpeed, speechVolume;
import 'ui/backdrop.dart' show DarkShade, LightShade, Motif;
import 'ui/pressable.dart' show animationsEnabled;

class AppPrefs extends ChangeNotifier {
  AppPrefs({
    this.themeMode = ThemeMode.system,
    this.furigana = true,
    this.showTranslation = false,
    this.pseudo = '',
    this.onDevice = true,
    this.showTimings = false,
    this.showBubbles = true,
    this.avatar = '',
    this.animations = true,
    this.sfx = true,
    this.sfxVolume = 0.6,
    this.voiceVolume = 1,
    this.openSections,
    this.voiceSpeed = VoiceSpeed.normal,
    this.celebrations = true,
    this.haptics = true,
    this.dailyKana = true,
    this.tutorialSeen = true,
    this.motif = Motif.plain,
    this.lightShade = LightShade.ivory,
    this.darkShade = DarkShade.night,
  });

  ThemeMode themeMode;
  bool furigana; // lecture en kana au-dessus des kanji
  // Traduction de la bulle visible d'office ? Non par défaut : on cherche
  // d'abord à comprendre avec les mots, puis on touche pour vérifier.
  bool showTranslation;
  String pseudo;
  // v2 : calcul sur le téléphone (fichiers téléchargés par l'appli) ;
  // sinon, le serveur du PC comme en v1.
  bool onDevice;
  // Temps de calcul affiché sous la bulle (pour mesurer la v2 sur le téléphone).
  bool showTimings;
  // Bulles détectées entourées sur la page ? Sans cadre, toucher une bulle
  // la lit quand même (la page reste propre).
  bool showBubbles;
  // Dessin du profil (nom d'un Avatar) ; vide = la première lettre du pseudo.
  String avatar;
  bool animations; // boutons qui s'enfoncent, anneau qui se remplit…
  bool sfx; // bruitages
  double sfxVolume, voiceVolume; // 0 à 1
  // Sections dépliées dans l'onglet Cours ; null = jamais touché, l'écran
  // déplie seulement le palier en cours.
  Set<String>? openSections;
  VoiceSpeed voiceSpeed; // vitesse de la voix japonaise
  bool celebrations; // fête plein écran (badge, série)
  bool haptics; // petite vibration sur une réponse ou une fête
  bool dailyKana; // une nouvelle rangée de kana chaque jour, sans la demander
  bool tutorialSeen;
  Motif motif; // fond de l'appli
  LightShade lightShade; // couleur du fond en clair, puis en sombre
  DarkShade darkShade;

  static Future<AppPrefs> load() async {
    final p = await SharedPreferences.getInstance();
    return AppPrefs(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == p.getString('theme_mode'),
        orElse: () => ThemeMode.system,
      ),
      furigana: p.getBool('furigana') ?? true,
      showTranslation: p.getBool('show_translation') ?? false,
      pseudo: p.getString('pseudo') ?? '',
      onDevice: !serverModeAvailable || (p.getBool('on_device') ?? true),
      showTimings: p.getBool('show_timings') ?? false,
      showBubbles: p.getBool('show_bubbles') ?? true,
      avatar: p.getString('avatar') ?? '',
      animations: p.getBool('animations') ?? true,
      sfx: p.getBool('sfx') ?? true,
      sfxVolume: p.getDouble('sfx_volume') ?? 0.6,
      voiceVolume: p.getDouble('voice_volume') ?? 1,
      openSections: p.getStringList('open_sections')?.toSet(),
      voiceSpeed: VoiceSpeed.values.firstWhere(
        (s) => s.name == p.getString('voice_speed'),
        orElse: () => VoiceSpeed.normal,
      ),
      celebrations: p.getBool('celebrations') ?? true,
      haptics: p.getBool('haptics') ?? true,
      dailyKana: p.getBool('daily_kana') ?? true,
      // Déjà une sauvegarde : l'appli servait avant l'arrivée du tutoriel.
      tutorialSeen:
          p.getBool('tutorial_seen') ??
          p.containsKey('vocab_v1') || p.containsKey('library_v1') || p.containsKey('pseudo'),
      motif: Motif.values.asNameMap()[p.getString('motif')] ?? Motif.plain,
      lightShade: LightShade.values.asNameMap()[p.getString('light_shade')] ?? LightShade.ivory,
      darkShade: DarkShade.values.asNameMap()[p.getString('dark_shade')] ?? DarkShade.night,
    )..apply();
  }

  /// Transmet sons et animations à ceux qui les jouent (ils n'ont pas accès
  /// aux préférences).
  void apply() {
    animationsEnabled = animations;
    sounds
      ..enabled = sfx
      ..volume = sfxVolume
      ..haptics = haptics;
    speechVolume = voiceVolume;
    speechSpeed = voiceSpeed;
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('theme_mode', themeMode.name);
    await p.setBool('furigana', furigana);
    await p.setBool('show_translation', showTranslation);
    await p.setString('pseudo', pseudo);
    await p.setBool('on_device', onDevice);
    await p.setBool('show_timings', showTimings);
    await p.setBool('show_bubbles', showBubbles);
    await p.setString('avatar', avatar);
    await p.setBool('animations', animations);
    await p.setBool('sfx', sfx);
    await p.setDouble('sfx_volume', sfxVolume);
    await p.setDouble('voice_volume', voiceVolume);
    await p.setString('voice_speed', voiceSpeed.name);
    await p.setBool('celebrations', celebrations);
    await p.setBool('haptics', haptics);
    await p.setBool('daily_kana', dailyKana);
    await p.setBool('tutorial_seen', tutorialSeen);
    await p.setString('motif', motif.name);
    await p.setString('light_shade', lightShade.name);
    await p.setString('dark_shade', darkShade.name);
    if (openSections != null) await p.setStringList('open_sections', openSections!.toList());
  }

  void setThemeMode(ThemeMode m) {
    themeMode = m;
    notifyListeners();
    _save();
  }

  void setFurigana(bool v) {
    furigana = v;
    notifyListeners();
    _save();
  }

  void setShowTranslation(bool v) {
    showTranslation = v;
    notifyListeners();
    _save();
  }

  void setOnDevice(bool v) {
    onDevice = v;
    notifyListeners();
    _save();
  }

  void setShowTimings(bool v) {
    showTimings = v;
    notifyListeners();
    _save();
  }

  void setShowBubbles(bool v) {
    showBubbles = v;
    notifyListeners();
    _save();
  }

  void setPseudo(String v) {
    pseudo = v.trim();
    notifyListeners();
    _save();
  }

  void setAvatar(String v) {
    avatar = v;
    notifyListeners();
    _save();
  }

  void setAnimations(bool v) {
    animations = v;
    apply();
    notifyListeners();
    _save();
  }

  void setSfx(bool v) {
    sfx = v;
    apply();
    notifyListeners();
    _save();
  }

  /// [save] = false pendant que le doigt glisse sur le curseur.
  void setSfxVolume(double v, {bool save = true}) {
    sfxVolume = v;
    apply();
    notifyListeners();
    if (save) _save();
  }

  void setVoiceVolume(double v, {bool save = true}) {
    voiceVolume = v;
    apply();
    notifyListeners();
    if (save) _save();
  }

  void setVoiceSpeed(VoiceSpeed v) {
    voiceSpeed = v;
    apply();
    notifyListeners();
    _save();
  }

  void setCelebrations(bool v) {
    celebrations = v;
    notifyListeners();
    _save();
  }

  void setHaptics(bool v) {
    haptics = v;
    apply();
    notifyListeners();
    _save();
  }

  void setDailyKana(bool v) {
    dailyKana = v;
    notifyListeners();
    _save();
  }

  void setTutorialSeen(bool v) {
    tutorialSeen = v;
    notifyListeners();
    _save();
  }

  void setMotif(Motif v) {
    motif = v;
    notifyListeners();
    _save();
  }

  void setLightShade(LightShade v) {
    lightShade = v;
    notifyListeners();
    _save();
  }

  void setDarkShade(DarkShade v) {
    darkShade = v;
    notifyListeners();
    _save();
  }

  void setOpenSections(Set<String> v) {
    openSections = v;
    notifyListeners();
    _save();
  }
}
