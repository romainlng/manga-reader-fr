// Vérifier la réponse tapée.

import 'kana_data.dart';

/// Renvoie true si [typed] est une bonne réponse pour [kana].
///
/// Les espaces autour et les majuscules sont ignorés, et toutes les variantes
/// de `kana.romaji` sont acceptées :
///   isCorrect(し, 'shi')   -> true
///   isCorrect(し, 'si')    -> true
///   isCorrect(し, ' SHI ') -> true
///   isCorrect(し, 'sa')    -> false
bool isCorrect(Kana kana, String typed) {
  final answer = typed.trim().toLowerCase();
  return kana.romaji.contains(answer);
}
