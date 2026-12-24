#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

for FILE in "$APP/KenneyTheme.swift" "$APP/ProfileTabView.swift" "$APP/AchievementsView.swift"; do
  perl -0pi -e 's/\(\\\.colorScheme\) private var colorScheme/\@Environment(\\.colorScheme) private var colorScheme/g' "$FILE"
  echo "Naprawiono: $FILE"
done

echo
echo "Kontrola:"
grep -RIn 'colorScheme private var colorScheme\|@Environment(\\.colorScheme)' "$APP" --include='*.swift' || true
