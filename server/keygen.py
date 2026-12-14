"""Crée la clé d'accès privée du serveur dans data/api_key.txt.

    python -m server.keygen

À recopier une fois dans les réglages de l'appli. Le fichier n'est pas
versionné (data/ est dans .gitignore).
"""

import secrets

from server.api import KEY_FILE

if __name__ == "__main__":
    KEY_FILE.parent.mkdir(parents=True, exist_ok=True)
    if KEY_FILE.exists():
        print(f"Une clé existe déjà dans {KEY_FILE} :")
    else:
        # 32 octets aléatoires -> 43 caractères : impossible à deviner.
        KEY_FILE.write_text(secrets.token_urlsafe(32), encoding="utf-8")
        print(f"Nouvelle clé écrite dans {KEY_FILE} :")
    print(KEY_FILE.read_text(encoding="utf-8"))
