// Reçoit les fichiers envoyés à Yonde par une autre appli : bouton Partager
// (Fichiers, Drive, navigateur, appli de la boutique…) ou « Ouvrir avec ».
// Le paquet receive_sharing_intent copie chaque fichier dans le cache de
// l'appli, avec son nom d'origine : on n'a plus qu'à l'importer.

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// Un fichier reçu, prêt à importer.
typedef SharedInput = ({String path, String name});

class ShareReceiver {
  StreamSubscription<List<SharedMediaFile>>? _sub;

  /// Appelle [onFiles] pour le partage qui a ouvert l'appli, puis pour chaque
  /// partage suivant tant que l'appli tourne.
  Future<void> start(void Function(List<SharedInput>) onFiles) async {
    if (!Platform.isAndroid) return;
    final intents = ReceiveSharingIntent.instance;
    void deliver(List<SharedMediaFile> media) {
      final files = [
        for (final m in media)
          if ((m.type == SharedMediaType.file || m.type == SharedMediaType.image) && File(m.path).existsSync())
            (path: m.path, name: m.path.split('/').last),
      ];
      if (files.isNotEmpty) onFiles(files);
      intents.reset();
    }

    try {
      _sub = intents.getMediaStream().listen(deliver);
      deliver(await intents.getInitialMedia());
    } on MissingPluginException {
      // Tests et plateformes sans le plugin : rien à recevoir.
    }
  }

  Future<void> stop() async => _sub?.cancel();
}
