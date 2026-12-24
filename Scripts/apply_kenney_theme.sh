#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

mapfile -t FILES < <(find "$APP" -name '*.swift' ! -name 'KenneyTheme.swift')

perl -pi -e '
  s/AppBackground\(accent:/KenneyBackground(accent:/g;
  s/\.card\(accent:/.kenneyCard(accent:/g;
' "${FILES[@]}"

echo "Podmieniono tła i karty w ${#FILES[@]} plikach Swift."
echo "Pozostałe bezpośrednie użycia AppBackground / .card(accent:):"

matches=$(grep -RIn --include='*.swift' -E 'AppBackground\(|\.card\(accent:' "$APP" || true)
if [ -n "$matches" ]; then
  echo "$matches"
else
  echo "  brak"
fi

echo
echo "Sprawdź zmiany:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyBackground|kenneyCard'"
