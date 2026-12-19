// Préférences de l'appli (thème, furigana, traduction, pseudo, calcul), gardées sur le téléphone.
//
// ChangeNotifier : les écrans qui écoutent ces réglages sont redessinés dès
// qu'un réglage change (par exemple le thème, depuis l'écran Réglages).

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPrefs extends ChangeNotifier {
  AppPrefs({
    this.themeMode = ThemeMode.system,
    this.furigana = true,
    this.showTranslation = false,
    this.pseudo = '',
    this.onDevice = true,
    this.showTimings = false,
  });

  ThemeMode themeMode;
  bool furigana; // lecture en kana au-dessus des kanji
  // Traduction de la bulle visible d'office ? Non par défaut : on cherche
  // d'abord à comprendre avec les mots, puis on touche pour vérifier.
  bool showTranslation;
  String pseudo;
  // v2 : calcul sur le téléphone (modèles copiés par push_models.ps1) ;
  // sinon, le serveur du PC comme en v1.
  bool onDevice;
  // Temps de calcul affiché sous la bulle (pour mesurer la v2 sur le téléphone).
  bool showTimings;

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
      onDevice: p.getBool('on_device') ?? true,
      showTimings: p.getBool('show_timings') ?? false,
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

  void setPseudo(String v) {
    pseudo = v.trim();
    notifyListeners();
    _save();
  }
}
