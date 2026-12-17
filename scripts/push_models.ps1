# Copie les modèles préparés par export_mobile.py sur le téléphone (câble USB).
#
#   .\scripts\push_models.ps1
#
# Avant : l'appli Yomu est installée (flutter run) et a été ouverte une fois,
# le téléphone est branché avec le débogage USB actif (comme pour flutter run).
# Les fichiers vont dans le dossier privé de l'appli :
#   /sdcard/Android/data/io.github.romainlng.kana_app/files/models/
# Ils ne passent ni par Git ni par l'APK. Durée : ~1 min pour ~450 Mo.

$ErrorActionPreference = "Stop"
$src = "data\mobile"
$dest = "/sdcard/Android/data/io.github.romainlng.kana_app/files/models"

# adb est livré avec le SDK Android (installé avec Android Studio).
$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) { $adb = "adb" }

if (-not (Test-Path $src)) {
    Write-Error "Dossier $src absent : lance d'abord python scripts/export_mobile.py"
}

$files = @(
    "detector.onnx", "detector.json",
    "ocr_encoder.onnx", "ocr_decoder.onnx", "ocr.json",
    "mt_encoder.onnx", "mt_decoder.onnx", "mt.json",
    "dict.sqlite"
)

& $adb shell mkdir -p $dest
foreach ($f in $files) {
    $path = Join-Path $src $f
    if (Test-Path $path) {
        Write-Host "-> $f"
        & $adb push $path "$dest/$f"
    } else {
        Write-Warning "$f absent (brique pas encore exportée) : ignoré"
    }
}
Write-Host "Terminé. Dans l'appli : Réglages > Calcul sur le téléphone."
