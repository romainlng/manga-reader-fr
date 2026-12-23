# Publier Yonde sur Google Play

Règles vérifiées le 22 décembre 2026 dans l'aide officielle (liens en bas).

## Les trois étapes chez Google

| Étape | Pour qui | Ce que Google demande |
|---|---|---|
| **Test interne** | jusqu'à 100 personnes, par lien | Une appli signée. La section « Sécurité des données » n'est pas exigée |
| **Test fermé** | des testeurs choisis | La fiche complète : confidentialité, sécurité des données, classification du contenu |
| **Production** | tout le monde | Compte personnel récent : d'abord un test fermé avec **12 testeurs inscrits 14 jours d'affilée**, puis une demande d'accès |

On commence par le test interne. Les amis installent Yonde depuis Google Play,
avec les mises à jour automatiques : pas d'APK à envoyer.

## Une seule fois

### 1. Publier les fichiers de lecture

Les modèles et le dictionnaire (~520 Mo) ne sont pas dans l'appli : elle les
télécharge depuis une release GitHub. Sur le PC, venv actif, après
`python scripts/export_mobile.py` :

```powershell
python -m server.dictionary.build --public --jmdict data\raw\JMdict.gz --jibiki data\raw\jibiki.fr_jpn_fra.xml.gz
python scripts/prepare_release.py
```

Puis [créer une release](https://github.com/romainlng/manga-reader-fr/releases/new)
avec l'étiquette exacte `models-v1`, y déposer **tous** les fichiers de
`data\release\` et la publier.

`--public` laisse de côté les traductions françaises de JMdict : elles
appartiennent à des projets tiers et la licence de l'EDRDG ne les couvre pas.
Le français vient alors de `server/dictionary/francais.tsv` pour les mots courants,
de Jibiki (CC0) pour les autres ; sinon la fiche du mot est en anglais.

### 2. Créer la clé de signature

```powershell
.\scripts\make_upload_key.ps1
```

Copier `yomu-upload.jks` et le mot de passe hors du PC. Ni l'un ni l'autre ne
va dans Git.

### 3. Créer l'appli dans la Play Console

« Créer une application » : nom Yonde, français, application, gratuite.

L'identifiant `io.github.romainlng.yomu` est **définitif** dès le premier envoi.
Il garde l'ancien nom de l'appli, Yomu : le changer créerait une autre appli et
ferait perdre la progression. Les utilisateurs voient seulement « Yonde ».

## À chaque version

1. Dans `app/pubspec.yaml`, augmenter le nombre après le `+` (`1.0.0+1` →
   `1.0.0+2`) : Google refuse deux envois avec le même.
2. Compiler :

   ```powershell
   cd app
   flutter build appbundle --release
   ```
3. Dans la Play Console, *Tester et publier > Tests > Tests internes* : créer une release et y déposer
   `app\build\app\outputs\bundle\release\app-release.aab`.
4. La première fois, onglet *Testeurs* : créer la liste des adresses Google
   des amis, puis leur envoyer le lien d'inscription.

## Mettre à jour le dictionnaire

La licence de JMdict demande de proposer des versions à jour. Télécharger le
nouveau `JMdict.gz`, refaire l'étape 1 et remplacer dans la release
`dict.sqlite`, `LICENCES.txt` **et** `manifest.json`. Même chose après une
modification de `francais.tsv`. Le bouton « Vérifier les mises à jour » de
l'appli ne retélécharge alors que le dictionnaire.

Un modèle que l'appli actuelle ne saurait pas lire se publie sous une autre
étiquette (`models-v2`), à changer dans `app/lib/local/model_download.dart`.

## Réponses pour les formulaires du test fermé

| Question | Réponse |
|---|---|
| Adresse de la politique de confidentialité | `https://github.com/romainlng/manga-reader-fr/blob/main/app/assets/legal/confidentialite.md` |
| Des données sont-elles collectées ou partagées ? | Non : les pages, les textes et la progression sont traités sur le téléphone. Un traitement local ne compte pas comme une collecte |
| Publicité, achats, compte | Non |

Google affiche publiquement le nom légal, le pays et l'adresse e-mail de
développeur : mieux vaut une adresse réservée à cet usage.

## Version de développement et version publiée

| | `flutter run` | Google Play |
|---|---|---|
| Nom | Yonde dev | Yonde |
| Identifiant | `io.github.romainlng.kana_app` | `io.github.romainlng.yomu` |
| Serveur du PC (v1) | disponible | absent, `http://` interdit |

Les deux s'installent côte à côte, chacune avec ses données : une progression
ne passe pas de l'une à l'autre.

## Sources

- [Tests exigés des comptes personnels](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Tests interne, fermé et ouvert](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)
- [Sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- [Politique de confidentialité](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en)
- [Niveau d'API exigé](https://developer.android.com/google/play/requirements/target-sdk) (36, vérifié en CI)
- [Pages mémoire de 16 Ko](https://developer.android.com/guide/practices/page-sizes) (vérifié en CI)
- [Informations publiques du développeur](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en)
- [Licence de JMdict](https://www.edrdg.org/edrdg/license.html)
