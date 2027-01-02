#!/usr/bin/env bash
# Checks the two database settings of the Android file for Google Play before it is built (S1-E16-86).
#
# Who calls it: the "build" job of .github/workflows/android-release.yml, as its first own step, and its test.
# What it calls next: nothing; the job builds when this ends well.
#
# The built file can be downloaded by everybody, so a secret key must never get into it. The app refuses one
# too, but only when it starts: the rule is the same as isSecretKey() in BackendConfig.kt (shared/data), and a
# change there is made here too. Settings, from the environment: DATABASE_URL and DATABASE_PUBLIC_KEY.
# It never prints the key.
set -euo pipefail

# Prints the middle part of a key made of three parts (a JWT) as plain text, or nothing for another key.
middle_part_of() {
  local key="$1" middle
  if [[ "$key" =~ ^[^.]*\.([^.]*)\.[^.]*$ ]]; then
    # base64url writes two characters in another way and leaves out the "=" at the end.
    middle="$(printf '%s' "${BASH_REMATCH[1]}" | tr '_-' '/+')"
    while [ $((${#middle} % 4)) -ne 0 ]; do middle="$middle="; done
    printf '%s' "$middle" | base64 --decode 2> /dev/null || true
  fi
}

# Step 1: both must be there.
if [ -z "${DATABASE_URL:-}" ] || [ -z "${DATABASE_PUBLIC_KEY:-}" ]; then
  echo "Set the variables GHEMOTOC_DATABASE_URL and GHEMOTOC_DATABASE_PUBLIC_KEY first. Without them no screen of the app loads." >&2
  exit 1
fi

# Step 2: never a secret key (CLAUDE.md rule 2), a newer one by its first letters, an older one by its role.
if [[ "$DATABASE_PUBLIC_KEY" == *sb_secret_* ]] || [[ "$(middle_part_of "$DATABASE_PUBLIC_KEY")" == *'"service_role"'* ]]; then
  echo "GHEMOTOC_DATABASE_PUBLIC_KEY holds a secret key. Delete the variable and tell Quinn and Sam now: that key must be replaced." >&2
  exit 1
fi
