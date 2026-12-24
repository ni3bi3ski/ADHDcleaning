#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
FILE="$APP/AchievementsView.swift"

if ! grep -q 'struct AchievementCardBackground' "$FILE"; then
cat >> "$FILE" <<'SWIFT'

// MARK: - Tło kafla osiągnięcia
private struct AchievementCardBackground: View {
    var isUnlocked: Bool
    var tint: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(isUnlocked ? 0.14 : 0.07)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isUnlocked ? tint.opacity(0.05) : Color.clear)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: isUnlocked ? tint.opacity(0.16) : Color.black.opacity(0.04),
                radius: 8, x: 0, y: 3)
    }
}
SWIFT
echo "Dodano AchievementCardBackground."
else
  echo "AchievementCardBackground już istnieje."
fi

perl -0pi -e 's{Text\(filter == \.unlocked \? "Jeszcze nic nie zdobyłeś, ale to dopiero początek! 💪" : "Masz wszystko, jesteś legendą! 🏆"\)\n\s*\.font\(\.subheadline\)\n\s*\.foregroundStyle\(\.secondary\)\n\s*\.multilineTextAlignment\(\.center\)\n\s*\.padding\(30\)}{VStack(spacing: 12) {\n                            Image(filter == .unlocked ? "kenneyStarOutline" : "kenneyStar")\n                                .resizable()\n                                .scaledToFit()\n                                .frame(width: 54, height: 54)\n                            Text(filter == .unlocked ? "Jeszcze nic nie zdobyłeś, ale to dopiero początek! 💪" : "Masz wszystko, jesteś legendą! 🏆")\n                                .font(.subheadline)\n                                .foregroundStyle(.secondary)\n                                .multilineTextAlignment(.center)\n                        }\n                        .padding(30)}s' "$FILE"

perl -0pi -e 's{Circle\(\)\n\s*\.fill\(achievement\.isUnlocked\n\s*\? AnyShapeStyle\(LinearGradient\(colors: \[tint, tint\.opacity\(0\.6\)\],\n\s*startPoint: \.topLeading, endPoint: \.bottomTrailing\)\)\n\s*: AnyShapeStyle\(Color\(\.systemFill\)\)\)\n\s*\.frame\(width: 60, height: 60\)}{Image("kenneyButtonSquare")\n                    .resizable()\n                    .scaledToFit()\n                    .frame(width: 60, height: 60)\n                    .opacity(achievement.isUnlocked ? 0.90 : 0.22)\n                    .colorMultiply(achievement.isUnlocked ? tint : .gray)}s' "$FILE"

perl -0pi -e 's{Text\("\\\(achievement\.xpReward\) XP"\)\n\s*\.font\(\.caption\.weight\(\.heavy\)\)\n\s*\.foregroundColor\(tint\)}{KenneyStatusBadge(text: "+\\(achievement.xpReward) XP", color: tint)}s' "$FILE"

perl -0pi -e 's{\.background\(\n\s*RoundedRectangle\(cornerRadius: 22, style: \.continuous\)\n\s*\.fill\(Color\(\.secondarySystemGroupedBackground\)\)\n\s*\.shadow\(color: achievement\.isUnlocked \? tint\.opacity\(0\.16\) : Color\.black\.opacity\(0\.04\),\n\s*radius: 8, x: 0, y: 3\)\n\s*\)}{.background { AchievementCardBackground(isUnlocked: achievement.isUnlocked, tint: tint) }}s' "$FILE"

echo
echo "Kontrola zmian:"
grep -n 'AchievementCardBackground' "$FILE" || true
grep -n 'kenneyStar' "$FILE" || true
grep -n 'kenneyButtonSquare' "$FILE" || true
grep -n 'KenneyStatusBadge' "$FILE" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'AchievementCardBackground|kenneyStar|kenneyButtonSquare|KenneyStatusBadge'"
