// Préférences de l'appli (thème, furigana, traduction, bulles entourées, pseudo, calcul), gardées sur le téléphone.
//
// ChangeNotifier : les écrans qui écoutent ces réglages sont redessinés dès
// qu'un réglage change (par exemple le thème, depuis l'écran Réglages).

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings.dart' show serverModeAvailable;

class AppPrefs extends ChangeNotifier {
  AppPrefs({
    this.themeMode = ThemeMode.system,
    this.furigana = true,
    this.showTranslation = false,
    this.pseudo = '',
    this.onDevice = true,
    this.showTimings = false,
    this.showBubbles = true,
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
    );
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
}
