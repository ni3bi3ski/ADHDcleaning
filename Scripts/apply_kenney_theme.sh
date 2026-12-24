#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

find "$APP" -name '*.swift' ! -name 'KenneyTheme.swift' -exec perl -pi -e '
  s/AppBackground\(accent:/KenneyBackground(accent:/g;
  s/\.card\(accent:/.kenneyCard(accent:/g;
' {} +

COUNT=$(find "$APP" -name '*.swift' ! -name 'KenneyTheme.swift' | wc -l | tr -d ' ')
echo "Przetworzono plików Swift: $COUNT"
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
