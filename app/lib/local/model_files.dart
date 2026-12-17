// Où l'appli trouve les modèles sur le téléphone.
//
// Les modèles (~400 Mo) ne sont ni dans le dépôt Git ni dans l'APK : le
// script scripts/push_models.ps1 les copie par câble USB (adb) dans le
// dossier privé de l'appli sur la mémoire du téléphone :
//   /sdcard/Android/data/io.github.romainlng.kana_app/files/models/
// Ce dossier est effacé si on désinstalle l'appli.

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

  static ModelDir? _cached;

  /// Le dossier des modèles (créé s'il n'existe pas, pour qu'adb puisse y copier).
  static Future<ModelDir> find() async {
    if (_cached != null) return _cached!;
    final base = await getExternalStorageDirectory() ?? await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/models');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return _cached = ModelDir(dir.path);
  }
}
