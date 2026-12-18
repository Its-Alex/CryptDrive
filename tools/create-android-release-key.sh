#!/usr/bin/env bash
# Creates the Android release signing key once and stores it in the repository's GitHub secrets,
# so every CI build signs the APK with the same certificate and updates install over each other.
# Usage: tools/create-android-release-key.sh [output directory]
set -euo pipefail

output_directory="${1:-$HOME/.local/share/cryptdrive-release-signing}"
keystore="$output_directory/release.keystore"
password_file="$output_directory/password.txt"
key_alias="cryptdrive"

# Losing or replacing this key means users must uninstall the app (and lose its data) to update.
if [ -e "$keystore" ]; then
  echo "$keystore already exists: refusing to replace the release key." >&2
  exit 1
fi

mkdir -p "$output_directory"
chmod 700 "$output_directory"
umask 077

password="$(head -c 48 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 32)"
printf '%s' "$password" > "$password_file"

keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias "$key_alias" \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=CryptDrive" \
  -storepass:file "$password_file" -keypass:file "$password_file" > /dev/null

certificate_sha256="$(keytool -list -v -keystore "$keystore" -alias "$key_alias" -storepass:file "$password_file" \
  | sed -n 's/^[[:space:]]*SHA256: //p' | tr -d ':' | tr 'A-F' 'a-f')"

base64 -w0 "$keystore" | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_PASSWORD < "$password_file"
printf '%s' "$key_alias" | gh secret set ANDROID_KEY_ALIAS
gh variable set ANDROID_CERT_SHA256 --body "$certificate_sha256"

echo "Release key: $keystore (password in $password_file). Back both up somewhere safe."
echo "Certificate SHA-256: $certificate_sha256"
