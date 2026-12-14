// Brique de Romain : vérifier la réponse tapée.

import 'kana_data.dart';

/// Renvoie true si [typed] est une bonne réponse pour [kana].
///
/// Exemples attendus (voir test/answer_check_test.dart) :
///   isCorrect(し, 'shi')   -> true
///   isCorrect(し, 'si')    -> true   (variante acceptée)
///   isCorrect(し, ' SHI ') -> true   (espaces et majuscules ignorés)
///   isCorrect(し, 'sa')    -> false
///   isCorrect(し, '')      -> false
bool isCorrect(Kana kana, String typed) {
  // TODO 1 : écris cette fonction.
  //  a) Nettoie `typed` : enlève les espaces au début et à la fin, passe en
  //     minuscules. Méthodes de String utiles : trim(), toLowerCase().
  //  b) Regarde si le résultat fait partie de `kana.romaji` (une List<String>).
  //     Méthode de List utile : contains(element).
  //  Puis lance `flutter test test/answer_check_test.dart` : les 6 tests
  //  doivent passer.
  return false; // bouchon à remplacer
}
