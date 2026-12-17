"""Préparation des modèles pour le téléphone (v2 : appli sans serveur).

- decoders.py : les modèles découpés en morceaux exportables en ONNX
  (encodeur, puis décodeur « un caractère à la fois » avec mémoire K/V) ;
  demande PyTorch, ne sert que sur le PC ;
- reference.py : la même logique que le code Dart de l'appli (découpage
  SentencePiece, nettoyage du texte de l'OCR), en Python pur, pour vérifier
  l'export et pour les tests.

Le script qui lance tout : scripts/export_mobile.py.
"""
