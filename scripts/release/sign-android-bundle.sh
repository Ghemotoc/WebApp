#!/usr/bin/env bash
# Signs the Android file for Google Play and locks it with a password (S1-E16-86).
#
# Who calls it: the "sign" job of .github/workflows/android-release.yml, and its test with an invented key.
# What it calls next: Java's jarsigner (signs and checks) and openssl (locks).
#
# Usage: sign-android-bundle.sh <unsigned .aab> <locked file to make>
# Settings, only from the environment, never as words of the command, which other programs could read:
#   UPLOAD_KEY_FILE_BASE64  the upload key's file (PKCS12, one key called "upload"), as base64 text
#   UPLOAD_KEY_PASSWORD     its password
#   FILE_PASSWORD           what the signed file is locked with; at least 20 characters
# It prints the signed file's checksum and the key's public fingerprint, and no secret. The key and the
# signed file exist only in a folder of its own, which it deletes at the end, also when a step fails.
set -euo pipefail

# The name of the key inside its file.
readonly KEY_NAME="upload"
# How often the password is mixed, which makes guessing slow. docs/runbooks/android-release.md unlocks with the same number.
readonly PASSWORD_ROUNDS=600000
readonly SHORTEST_FILE_PASSWORD=20

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <unsigned .aab> <locked file to make>" >&2
  exit 2
fi
unsigned_file="$1"
locked_file="$2"

# Step 1: say which setting is missing before anything is written.
for setting in UPLOAD_KEY_FILE_BASE64 UPLOAD_KEY_PASSWORD FILE_PASSWORD; do
  if [ -z "${!setting:-}" ]; then
    echo "The setting $setting is missing." >&2
    exit 1
  fi
done
if [ "${#FILE_PASSWORD}" -lt "$SHORTEST_FILE_PASSWORD" ]; then
  echo "FILE_PASSWORD needs at least $SHORTEST_FILE_PASSWORD characters: everybody can download the locked file and try." >&2
  exit 1
fi

# Step 2: a folder only this user can read, gone again at the end whatever happens.
umask 077
work_folder="$(mktemp -d)"
trap 'rm -rf "$work_folder"' EXIT
printf '%s' "$UPLOAD_KEY_FILE_BASE64" | base64 --decode > "$work_folder/upload.p12"

# Step 3: sign. Its words are shown only when it fails; they say why and hold no password.
if ! jarsigner -keystore "$work_folder/upload.p12" -storetype PKCS12 -storepass:env UPLOAD_KEY_PASSWORD \
  -sigalg SHA256withRSA -digestalg SHA-256 \
  -signedjar "$work_folder/signed.aab" "$unsigned_file" "$KEY_NAME" > "$work_folder/signing.log" 2>&1; then
  cat "$work_folder/signing.log" >&2
  exit 1
fi

# Step 4: check the signature. jarsigner also ends well for a file without one, so its words are read.
jarsigner -verify "$work_folder/signed.aab" > "$work_folder/check.log"
if ! grep -q '^jar verified\.' "$work_folder/check.log"; then
  echo "The file isn't signed." >&2
  exit 1
fi

# Step 5: lock it.
openssl enc -aes-256-cbc -md sha256 -pbkdf2 -iter "$PASSWORD_ROUNDS" -salt \
  -pass env:FILE_PASSWORD -in "$work_folder/signed.aab" -out "$locked_file"

# Step 6: what a person compares. Both are public facts.
echo "Checksum of the signed file (SHA-256): $(sha256sum "$work_folder/signed.aab" | cut -d ' ' -f 1)"
keytool -printcert -jarfile "$work_folder/signed.aab" | grep -m 1 'SHA256:' | sed 's/^[[:space:]]*/Fingerprint of the upload key, /'
