// Préférences de l'appli (thème, furigana, pseudo), gardées sur le téléphone.
//
// ChangeNotifier : les écrans qui écoutent ces réglages sont redessinés dès
// qu'un réglage change (par exemple le thème, depuis l'écran Réglages).

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPrefs extends ChangeNotifier {
  AppPrefs({this.themeMode = ThemeMode.system, this.furigana = true, this.pseudo = ''});

  ThemeMode themeMode;
  bool furigana; // lecture en kana au-dessus des kanji
  String pseudo;

  static Future<AppPrefs> load() async {
    final p = await SharedPreferences.getInstance();
    return AppPrefs(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == p.getString('theme_mode'),
        orElse: () => ThemeMode.system,
      ),
      furigana: p.getBool('furigana') ?? true,
      pseudo: p.getString('pseudo') ?? '',
    );
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('theme_mode', themeMode.name);
    await p.setBool('furigana', furigana);
    await p.setString('pseudo', pseudo);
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

  void setPseudo(String v) {
    pseudo = v.trim();
    notifyListeners();
    _save();
  }
}
