// Ce que l'écran de lecture demande, quel que soit l'endroit où tourne le
// calcul : sur le téléphone (local/local_engine.dart, v2) ou sur le PC
// (api_client.dart, v1, gardé en repli).

import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'bubbles.dart';
import 'reading.dart';

abstract interface class ReadingEngine {
  /// Lit la bulle dans [box] (fractions de 0 à 1 de la photo).
  Future<Reading> read(Uint8List photo, Rect box);

  /// Trouve les bulles, dans la [page] choisie (fractions) ou toute la photo.
  Future<Detection> detect(Uint8List photo, {Rect? page});

  /// Découpe et explique un texte tapé ou corrigé à la main.
  Future<Reading> analyze(String text);

  /// Traduit en français le texte d'une bulle.
  Future<String> translate(String text);
}
