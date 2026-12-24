#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
PROFILE="$APP/ProfileTabView.swift"
ACH="$APP/AchievementsView.swift"

if ! grep -q '@Environment(\.colorScheme) private var colorScheme' "$PROFILE"; then
  perl -0pi -e 's{(private struct ProfileSectionBackground: View \{\n)}{$1    @Environment(\.colorScheme) private var colorScheme\n}s' "$PROFILE"
  echo "Dodano colorScheme do ProfileSectionBackground."
else
  echo "ProfileSectionBackground już ma colorScheme."
fi

perl -0pi -e 's{\.strokeBorder\(Color\.black\.opacity\(0\.06\), lineWidth: 1\)}{.strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04), lineWidth: 1)}g' "$PROFILE"
perl -0pi -e 's{\.shadow\(color: Color\.black\.opacity\(0\.05\), radius: 8, x: 0, y: 3\)}{.shadow(color: KenneyTheme.shadow(for: colorScheme), radius: 8, x: 0, y: 3)}g' "$PROFILE"

if ! grep -q '@Environment(\.colorScheme) private var colorScheme' "$ACH"; then
  perl -0pi -e 's{(private struct AchievementCardBackground: View \{\n    var isUnlocked: Bool\n    var tint: Color\n)}{$1    @Environment(\.colorScheme) private var colorScheme\n}s' "$ACH"
  echo "Dodano colorScheme do AchievementCardBackground."
else
  echo "AchievementCardBackground już ma colorScheme."
fi

perl -0pi -e 's{\.shadow\(color: isUnlocked \? tint\.opacity\(0\.16\) : Color\.black\.opacity\(0\.04\),}{.shadow(color: isUnlocked ? tint.opacity(0.20) : KenneyTheme.shadow(for: colorScheme),}g' "$ACH"

echo
echo "Kontrola zmian:"
grep -n 'ProfileSectionBackground\|strokeBorder(Color.primary\|KenneyTheme.shadow' "$PROFILE" || true
grep -n 'AchievementCardBackground\|KenneyTheme.shadow' "$ACH" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'colorScheme|KenneyTheme.shadow|strokeBorder'"
