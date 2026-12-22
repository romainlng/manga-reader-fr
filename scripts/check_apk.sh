#!/usr/bin/env bash
# Vérifie qu'un APK de publication respecte les règles techniques de Google
# Play. Lancé par la CI : bash scripts/check_apk.sh <fichier.apk>
set -euo pipefail

apk=$1
tools=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
badging=$("$tools/aapt2" dump badging "$apk")

fail() { echo "ÉCHEC : $1"; exit 1; }

grep -q "package: name='io.github.romainlng.yomu'" <<<"$badging" || fail "identifiant inattendu"
target=$(sed -n "s/^targetSdkVersion:'\([0-9]*\)'/\1/p" <<<"$badging")
[ "$target" -ge 36 ] || fail "targetSdk $target, Google Play demande 36"
! grep -q "application-debuggable" <<<"$badging" || fail "APK de débogage"

# Une permission de plus doit être un choix : elle s'affiche sur la fiche Play.
# (La permission DYNAMIC_RECEIVER est interne, ajoutée par AndroidX.)
permissions=$(sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p" <<<"$badging" \
  | grep -v DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION | sort -u | tr '\n' ' ')
[ "$permissions" = "android.permission.INTERNET " ] || fail "permissions : $permissions"

# http:// en clair : réservé à la version de développement.
! "$tools/aapt2" dump xmltree --file AndroidManifest.xml "$apk" \
  | grep -q "usesCleartextTraffic.*=true" || fail "http:// autorisé"

# Pages mémoire de 16 Ko : alignement dans l'archive, puis dans chaque bibliothèque.
"$tools/zipalign" -c -P 16 4 "$apk" || fail "archive non alignée sur 16 Ko"
dir=$(mktemp -d)
unzip -q "$apk" 'lib/*' -d "$dir"
for so in "$dir"/lib/{arm64-v8a,x86_64}/*.so; do
  while read -r align; do
    (( align >= 0x4000 )) || fail "$(basename "$so") aligné sur $align"
  done < <(readelf -lW "$so" | awk '$1 == "LOAD" { print $NF }')
done

echo "OK : targetSdk $target, permission INTERNET seule, bibliothèques alignées sur 16 Ko."
