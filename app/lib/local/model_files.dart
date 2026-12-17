// Où l'appli trouve les modèles sur le téléphone.
//
// Les modèles (~550 Mo avec le dictionnaire) ne sont ni dans le dépôt Git
// ni dans l'APK : le script scripts/push_models.ps1 les copie par câble USB
// (adb) dans le dossier PRIVÉ de l'appli :
//   /data/user/0/io.github.romainlng.kana_app/files/models/
// (avec « run-as », possible car l'appli installée par flutter run est en
// mode débogage). Ce dossier est effacé si on désinstalle l'appli.
//
// Ancien emplacement (17 déc.), encore accepté : le dossier de l'appli sur
// la mémoire partagée, /sdcard/Android/data/<appli>/files/models/. Sur les
// Android récents, l'appli ne voit pas toujours les fichiers qu'adb y copie.

import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Les fichiers nécessaires, par brique.
const modelFiles = {
  'détecteur de bulles': ['detector.onnx', 'detector.json'],
  'OCR': ['ocr_encoder.onnx', 'ocr_decoder.onnx', 'ocr.json'],
  'traduction': ['mt_encoder.onnx', 'mt_decoder.onnx', 'mt.json'],
  'dictionnaire': ['dict.sqlite'],
};

class ModelDir {
  ModelDir(this.path);

  final String path;

  String file(String name) => '$path/$name';

  /// Briques dont il manque au moins un fichier.
  List<String> missing() => [
        for (final MapEntry(key: part, value: files) in modelFiles.entries)
          if (files.any((f) => !File(file(f)).existsSync())) part,
      ];

  /// Le dossier des modèles : le dossier privé, sauf si seul l'ancien
  /// emplacement contient des modèles. Pas de cache : après une copie, l'appli
  /// voit les nouveaux fichiers sans redémarrer.
  static Future<ModelDir> find() async {
    final private = ModelDir('${(await getApplicationSupportDirectory()).path}/models');
    final external = await getExternalStorageDirectory();
    if (external != null) {
      final old = ModelDir('${external.path}/models');
      if (old.missing().length < private.missing().length) return old;
    }
    return private;
  }
}
