#!/usr/bin/env bash
# Creates the key that signs every version of the app. Run it once, on your own computer.
# Without this key nobody can publish an update, so keep a copy in a safe place.
set -euo pipefail

command -v keytool >/dev/null || { echo "keytool is missing. Install Java first, for example from https://adoptium.net"; exit 1; }
file="${1:-sevalog-release.jks}"
[ ! -e "$file" ] || { echo "$file exists already. It was not changed."; exit 1; }

read -rsp "New password for the key (at least 12 characters): " password; echo
[ "${#password}" -ge 12 ] || { echo "Too short."; exit 1; }
read -rsp "Again: " again; echo
[ "$password" = "$again" ] || { echo "The passwords are different."; exit 1; }

export password
keytool -genkeypair -keystore "$file" -storetype PKCS12 -alias sevalog -keyalg RSA -keysize 4096 -validity 18250 \
    -dname "CN=SevaLog" -storepass:env password
base64 < "$file" | tr -d '\n' > "$file.base64"

cat <<TEXT

Created $file and $file.base64.

1. On GitHub, open the repository: Settings > Secrets and variables > Actions > New repository secret
     SEVALOG_KEYSTORE_BASE64     the whole content of $file.base64
     SEVALOG_KEYSTORE_PASSWORD   the password you just chose
2. Store $file and the password in two safe places, for example a password manager and a USB stick.
3. Delete $file.base64. Never send these files to anybody or commit them.
TEXT
