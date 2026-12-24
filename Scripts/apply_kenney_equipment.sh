#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
FILE="$APP/Equipment.swift"

perl -0pi -e 's{\.navigationTitle\("Ekwipunek"\)}{.background(KenneyBackground(accent: .orange))\n            .navigationTitle("Ekwipunek")}' "$FILE"

perl -0pi -e 's{\.padding\(14\)\n\s*\.background\(RoundedRectangle\(cornerRadius: 14, style: \.continuous\)\.fill\(Color\(\.secondarySystemGroupedBackground\)\)\)}{.kenneyCard(accent: .orange, padding: 14)}s' "$FILE"

perl -0pi -e 's{\.padding\(10\)\n\s*\.background\(RoundedRectangle\(cornerRadius: 14, style: \.continuous\)\.fill\(Color\(\.secondarySystemGroupedBackground\)\)\)}{.kenneyCard(accent: .orange, padding: 10)}gs' "$FILE"

perl -0pi -e 's{\.background\(Circle\(\)\.fill\(\(item\?\.rarity\.color \?\? Color\.gray\)\.opacity\(0\.18\)\)\)}{.background {\n                Image("kenneyButtonSquare")\n                    .resizable()\n                    .scaledToFit()\n                    .frame(width: 46, height: 46)\n                    .opacity(0.90)\n                    .colorMultiply(item?.rarity.color ?? .gray)\n            }}s' "$FILE"

perl -0pi -e 's{\.background\(Circle\(\)\.fill\(item\.rarity\.color\.opacity\(0\.18\)\)\)}{.background {\n                        Image("kenneyButtonSquare")\n                            .resizable()\n                            .scaledToFit()\n                            .frame(width: 40, height: 40)\n                            .opacity(0.90)\n                            .colorMultiply(item.rarity.color)\n                    }}s' "$FILE"

perl -0pi -e 's{Text\("Pusto\. Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro\."\)\n\s*\.font\(\.subheadline\)\n\s*\.foregroundStyle\(\.secondary\)}{VStack(spacing: 10) {\n                    Image("kenneyCross")\n                        .resizable()\n                        .scaledToFit()\n                        .frame(width: 38, height: 38)\n                    Text("Pusto. Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro.")\n                        .font(.subheadline)\n                        .foregroundStyle(.secondary)\n                        .multilineTextAlignment(.center)\n                }\n                .frame(maxWidth: .infinity)\n                .padding(.vertical, 18)}s' "$FILE"

echo
echo "Kontrola zmian:"
grep -n 'KenneyBackground' "$FILE" || true
grep -n 'kenneyCard' "$FILE" || true
grep -n 'kenneyButtonSquare' "$FILE" || true
grep -n 'kenneyCross' "$FILE" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyBackground|kenneyCard|kenneyButtonSquare|kenneyCross'"
