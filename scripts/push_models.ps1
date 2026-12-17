# Copie les modèles préparés par export_mobile.py sur le téléphone (câble USB).
#
#   .\scripts\push_models.ps1
#
# Avant : l'appli Yomu est installée par « flutter run » (version de
# débogage), et le téléphone est branché avec le débogage USB actif.
#
# Comment : adb copie chaque fichier dans /data/local/tmp (dossier
# d'échange), puis « run-as » le recopie dans le dossier PRIVÉ de l'appli
# (/data/user/0/io.github.romainlng.kana_app/files/models/), le seul
# qu'elle est sûre de pouvoir lire sur les Android récents. Les fichiers ne
# passent ni par Git ni par l'APK. Durée : 1 à 2 min pour ~550 Mo.

$ErrorActionPreference = "Stop"
$src = "data\mobile"
$app = "io.github.romainlng.kana_app"
$tmp = "/data/local/tmp/yomu"

# adb est livré avec le SDK Android (installé avec Android Studio).
$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) { $adb = "adb" }

if (-not (Test-Path $src)) {
    Write-Error "Dossier $src absent : lance d'abord python scripts/export_mobile.py"
}

# Vérifie que l'appli de débogage est installée (sinon run-as échoue).
$check = & $adb shell run-as $app pwd 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "L'appli $app (version de débogage) est introuvable : lance d'abord 'flutter run' dans app\. Détail : $check"
}

$files = @(
    "detector.onnx", "detector.json",
    "ocr_encoder.onnx", "ocr_decoder.onnx", "ocr.json",
    "mt_encoder.onnx", "mt_decoder.onnx", "mt.json",
    "dict.sqlite"
)

& $adb shell mkdir -p $tmp
& $adb shell run-as $app mkdir -p files/models
foreach ($f in $files) {
    $path = Join-Path $src $f
    if (-not (Test-Path $path)) {
        Write-Warning "$f absent (brique pas encore exportée) : ignoré"
        continue
    }
    Write-Host "-> $f"
    & $adb push $path "$tmp/$f"
    if ($LASTEXITCODE -ne 0) { Write-Error "Échec de la copie de $f" }
    & $adb shell chmod 644 "$tmp/$f"
    & $adb shell run-as $app cp "$tmp/$f" "files/models/$f"
    if ($LASTEXITCODE -ne 0) { Write-Error "Échec de run-as pour $f" }
    & $adb shell rm "$tmp/$f"
}

Write-Host ""
Write-Host "Contenu du dossier des modèles sur le téléphone :"
& $adb shell run-as $app ls -l files/models
Write-Host "Terminé. Dans l'appli : Réglages > Calcul sur le téléphone."
