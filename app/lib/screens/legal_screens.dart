// Confidentialité et Crédits, ouverts depuis les Réglages.
//
// La politique de confidentialité n'existe qu'en un exemplaire,
// assets/legal/confidentialite.md : l'appli l'affiche, et la fiche Google Play
// donne l'adresse du même fichier sur GitHub.

import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../ui/cartoon.dart';

/// Une donnée ou un modèle que l'appli redistribue ou télécharge.
class Credit {
  const Credit(this.name, this.role, this.license, this.url);

  final String name;
  final String role;
  final String license;
  final String url;
}

const credits = [
  Credit(
    'JMdict',
    'Dictionnaire japonais, propriété de l’Electronic Dictionary Research and Development Group (EDRDG), '
        'utilisé selon la licence du groupe. Fusionné avec Jibiki ; les définitions françaises des mots courants sont rédigées '
        'par une IA. Le dictionnaire obtenu est sous la même licence.',
    'CC BY-SA 4.0',
    'https://www.edrdg.org/edrdg/license.html',
  ),
  Credit('Jibiki', 'Dictionnaire japonais-français.', 'CC0', 'https://jibiki.fr/data/'),
  Credit(
    'manga-ocr',
    'Lecture du japonais dans les bulles, par kha-white. Modèle converti en ONNX et quantifié en int8.',
    'Apache 2.0',
    'https://huggingface.co/kha-white/manga-ocr-base',
  ),
  Credit(
    'comic-text-and-bubble-detector',
    'Repérage des bulles, par ogkalu. Modèle converti en ONNX.',
    'Apache 2.0',
    'https://huggingface.co/ogkalu/comic-text-and-bubble-detector',
  ),
  Credit(
    'opus-mt-ja-fr',
    'Traduction, par Helsinki-NLP (projet OPUS-MT). Modèle converti en ONNX et quantifié en int8.',
    'Apache 2.0',
    'https://huggingface.co/Helsinki-NLP/opus-mt-ja-fr',
  ),
  Credit(
    'Listes JLPT N5 et N4',
    'Vocabulaire du cours de grammaire, par Jonathan Waller.',
    'CC BY',
    'https://www.tanos.co.uk/jlpt/',
  ),
  Credit(
    'wordfreq',
    'Fréquence des mots du cours, par Robyn Speer.',
    'CC BY-SA 4.0',
    'https://github.com/rspeer/wordfreq',
  ),
  Credit(
    'KanjiVG',
    'Ordre et sens des traits, © Ulrich Apel. Tracés convertis dans un format plus compact, sous la même licence.',
    'CC BY-SA 3.0',
    'https://kanjivg.tagaini.net',
  ),
  Credit(
    'Tofugu et WaniKani',
    'La voix du son d’ouverture : deux mots de leurs enregistrements, assemblés et modifiés. '
        'Le son d’ouverture est sous la même licence.',
    'CC BY-SA 4.0',
    'https://github.com/tofugu/japanese-vocabulary-pronunciation-audio',
  ),
  Credit(
    'Histoires de Yonde',
    'Écrites avec une IA pour l’appli.',
    'CC BY 4.0',
    'https://github.com/romainlng/manga-reader-fr',
  ),
];

/// Ajoute à la page des licences de Flutter (qui connaît déjà les paquets
/// Dart) les textes qu'elle ne peut pas trouver seule : polices, modèles,
/// ONNX Runtime et PDFium (lecture des PDF importés).
void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (packages, asset) in const [
      (['Bricolage Grotesque (police)'], 'assets/fonts/OFL-BricolageGrotesque.txt'),
      (['Dela Gothic One (police)'], 'assets/fonts/OFL-DelaGothicOne.txt'),
      (['M PLUS Rounded 1c (police)'], 'assets/fonts/OFL-MPLUSRounded1c.txt'),
      (['manga-ocr', 'comic-text-and-bubble-detector', 'opus-mt-ja-fr'], 'assets/legal/apache-2.0.txt'),
      (['ONNX Runtime'], 'assets/legal/onnxruntime.txt'),
      (['PDFium'], 'assets/legal/pdfium.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks(packages, await rootBundle.loadString(asset));
    }
  });
}

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return _Page(
      title: 'Crédits',
      children: [
        Text(
          'Yonde existe grâce à ces dictionnaires, modèles et textes libres.',
          style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 18),
        for (final credit in credits) ...[
          Text(credit.name, style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(credit.role, style: TextStyle(color: c.ink, fontSize: 14, height: 1.4)),
          SelectableText('${credit.license} · ${credit.url}', style: TextStyle(color: c.mute, fontSize: 13)),
          const SizedBox(height: 16),
        ],
        CartoonButton(
          label: 'Textes des licences',
          icon: Icons.description_outlined,
          color: Pastel.sky,
          onPressed: () => showLicensePage(context: context, applicationName: 'Yonde'),
        ),
      ],
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return _Page(
      title: 'Confidentialité',
      children: [
        FutureBuilder<String>(
          future: rootBundle.loadString('assets/legal/confidentialite.md'),
          builder: (context, snap) {
            final text = snap.data;
            if (text == null) return const SizedBox.shrink();
            return SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final line in text.split('\n')) _line(line, c)],
              ),
            );
          },
        ),
      ],
    );
  }

  /// Le peu de Markdown utilisé par le texte : titres et listes.
  static Widget _line(String line, Cartoon c) {
    if (line.isEmpty) return const SizedBox(height: 8);
    final body = TextStyle(color: c.ink, fontSize: 15, height: 1.45);
    final title = TextStyle(color: c.ink, fontWeight: FontWeight.w800, fontFamily: titleFont);
    if (line.startsWith('## ')) return Text(line.substring(3), style: title.copyWith(fontSize: 18, height: 1.8));
    if (line.startsWith('# ')) return Text(line.substring(2), style: title.copyWith(fontSize: 20));
    if (line.startsWith('- ')) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('•  ', style: body), Expanded(child: Text(line.substring(2), style: body))],
      );
    }
    return Text(line, style: body);
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Halftone(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                ScreenHeader(
                  title: title,
                  color: Pastel.lavender,
                  leading: [
                    SquareIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Retour',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ],
            ),
          ),
        ),
      );
}
