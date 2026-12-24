#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
THEME="$APP/KenneyTheme.swift"

if ! grep -q 'static func shadow(for scheme' "$THEME"; then
  perl -0pi -e 's{(static let barCap = EdgeInsets\(top: 0, leading: 12, bottom: 0, trailing: 12\)\n)}{$1\n    static func shadow(for scheme: ColorScheme) -> Color {\n        scheme == .dark ? Color.black.opacity(0.42) : Color.black.opacity(0.06)\n    }\n}s' "$THEME"
  echo "Dodano dynamiczny cień KenneyTheme."
else
  echo "Dynamiczny cień już istnieje."
fi

if ! grep -q '@Environment(\.colorScheme) private var colorScheme' "$THEME"; then
  perl -0pi -e 's{(struct KenneyPanel<Content: View>: View \{\n    var accent: Color = \.blue\n)}{$1    @Environment(\.colorScheme) private var colorScheme\n}s' "$THEME"
  perl -0pi -e 's{(struct KenneyCardModifier: ViewModifier \{\n    var accent: Color\n    var padding: CGFloat\n)}{$1    @Environment(\.colorScheme) private var colorScheme\n}s' "$THEME"
  echo "Dodano odczyt colorScheme w panelach."
else
  echo "colorScheme już jest odczytywany."
fi

perl -0pi -e 's{\.shadow\(color: Color\.black\.opacity\(0\.06\), radius: 8, x: 0, y: 3\)}{.shadow(color: KenneyTheme.shadow(for: colorScheme), radius: 8, x: 0, y: 3)}g' "$THEME"

echo
echo "Kontrola zmian:"
grep -n 'static func shadow' "$THEME" || true
grep -n 'colorScheme' "$THEME" || true
grep -n 'KenneyTheme.shadow' "$THEME" || true

echo
echo "Skan twardych kolorów w Swift:"
grep -RInE 'Color\.(white|black)|foregroundStyle\(\.white\)|foregroundColor\(\.white\)|Color\(red:' "$APP" --include='*.swift' || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyTheme.shadow|colorScheme|static func shadow'"
