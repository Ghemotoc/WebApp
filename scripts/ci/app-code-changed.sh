#!/usr/bin/env bash
# Says whether a pull request changes anything the iPhone app is built from (S1-E1-08, CI-5).
#
# Who calls it: the "app-changes" job in .github/workflows/apps.yml, on the merge commit GitHub
# makes for a pull request. Its first parent (HEAD^1) is main, so the difference between the two is
# exactly what the pull request brings.
# What counts: apps/ (the app code and everything generated for it: texts, colours, icons, database
# and API types), contracts/ (what those are generated from) and the Apps workflow with this script.
# A changed text, colour or schema that reaches the apps always changes a generated file in apps/,
# because CI's quick checks fail when those files are behind.
# What it prints: "true" or "false".
# Errors: stops with git's message when the commit has no parent to compare with; the workflow then
# runs the iPhone job, because not knowing is no reason to skip a check.
set -euo pipefail

# Step 1: every file the pull request adds, changes, renames or removes. With --no-renames a moved
# file is listed at its old place too, so moving one out of apps/ counts.
changed_files="$(git diff --no-renames --name-only HEAD^1 HEAD)"

# Step 2: is one of them something the iPhone app is built from?
if grep -qE '^(apps/|contracts/|\.github/workflows/apps\.yml$|scripts/ci/app-code-changed\.sh$)' <<<"$changed_files"; then
  echo true
else
  echo false
fi
