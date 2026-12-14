// Sauvegarde du paquet sur le téléphone (fourni).
//
// shared_preferences stocke des petites valeurs (texte, nombres) qui survivent
// à la fermeture de l'appli. On y range tout le paquet sous forme de texte
// JSON (voir Deck.toJson et Deck.fromJson).

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'deck.dart';

const String _key = 'deck_v1';

Future<Deck> loadDeck() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_key);
  if (text == null) return Deck(); // premier lancement
  return Deck.fromJson(jsonDecode(text) as Map<String, dynamic>);
}

Future<void> saveDeck(Deck deck) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, jsonEncode(deck.toJson()));
}
