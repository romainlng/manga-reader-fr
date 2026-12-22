# Crée la clé qui signe Yonde pour Google Play (à faire UNE fois).
#
#   .\scripts\make_upload_key.ps1
#
# Écrit deux fichiers, que Git ignore ou ne voit pas :
#   - yomu-upload.jks, dans ton dossier utilisateur : la clé elle-même ;
#   - app\android\key.properties : où elle est, et son mot de passe, lus par
#     Gradle au moment de compiler.
#
# Garde une copie du .jks et du mot de passe hors du PC (gestionnaire de mots
# de passe). Cette clé prouve à Google que l'envoi vient de toi ; si tu la
# perds, on peut demander à Google de la remplacer, mais cela prend du temps.

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$keystore = Join-Path $HOME "yomu-upload.jks"
$properties = Join-Path $repo "app\android\key.properties"

if (Test-Path $keystore) { Write-Error "$keystore existe déjà : je n'y touche pas." }
if (Test-Path $properties) { Write-Error "$properties existe déjà : je n'y touche pas." }

# keytool est livré avec le Java d'Android Studio.
$keytool = Join-Path $env:ProgramFiles "Android\Android Studio\jbr\bin\keytool.exe"
if (-not (Test-Path $keytool)) {
    $found = Get-Command keytool -ErrorAction SilentlyContinue
    if (-not $found) { Write-Error "keytool introuvable (cherché dans $keytool et dans le PATH)." }
    $keytool = $found.Source
}

function Read-Secret($prompt) {
    $secure = Read-Host $prompt -AsSecureString
    return (New-Object System.Net.NetworkCredential("", $secure)).Password
}
$password = Read-Secret "Choisis un mot de passe (6 caractères ou plus, lettres et chiffres)"
if ($password -cnotmatch '^[A-Za-z0-9]{6,}$') { Write-Error "Lettres sans accent et chiffres seulement, 6 au minimum." }
if ($password -cne (Read-Secret "Le même, pour vérifier")) { Write-Error "Les deux mots de passe sont différents." }

# Par une variable d'environnement : le mot de passe n'apparaît pas dans la
# ligne de commande.
$env:YOMU_KEY_PASSWORD = $password
try {
    & $keytool -genkeypair -keystore $keystore -alias upload -storetype PKCS12 `
        -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Yomu" `
        "-storepass:env" YOMU_KEY_PASSWORD
    if ($LASTEXITCODE -ne 0) { Write-Error "keytool a échoué." }
} finally {
    Remove-Item Env:YOMU_KEY_PASSWORD
}

$lines = @(
    "storeFile=$($keystore -replace '\\', '/')",
    "storePassword=$password",
    "keyAlias=upload",
    "keyPassword=$password"
)
# WriteAllText : UTF-8 sans BOM, que Gradle sait lire.
[System.IO.File]::WriteAllText($properties, ($lines -join "`n") + "`n")

Write-Host ""
Write-Host "Clé créée : $keystore"
Write-Host "Copie ce fichier et le mot de passe en lieu sûr, hors du PC."
