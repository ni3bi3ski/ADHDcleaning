#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
PROFILE="$APP/ProfileTabView.swift"

if ! grep -q 'struct ProfileSectionBackground' "$PROFILE"; then
cat >> "$PROFILE" <<'SWIFT'

// MARK: - Tło sekcji profilu
private struct ProfileSectionBackground: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(0.12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }
}
SWIFT
echo "Dodano ProfileSectionBackground."
else
  echo "ProfileSectionBackground już istnieje."
fi

perl -0pi -e 's{\.background\(\n\s*RoundedRectangle\(cornerRadius: 22, style: \.continuous\)\n\s*\.fill\(Color\(\.secondarySystemGroupedBackground\)\)\n\s*\.shadow\(color: Color\.black\.opacity\(0\.05\), radius: 8, x: 0, y: 3\)\n\s*\)}{.background { ProfileSectionBackground() }}g' "$PROFILE"

perl -0pi -e 's{\.background\(RoundedRectangle\(cornerRadius: 9\)\.fill\(color\.gradient\)\)}{.background {\n                    Image("kenneyButtonSquare")\n                        .resizable()\n                        .scaledToFit()\n                        .opacity(0.85)\n                        .colorMultiply(color)\n                }}g' "$PROFILE"

perl -0pi -e 's{ProgressView\(\n\s*value: Double\(vm\.unlockedAchievements\.count\),\n\s*total: Double\(max\(vm\.achievements\.count, 1\)\)\n\s*\)\n\s*\.tint\(\.yellow\)}{KenneyProgressBar(progress: Double(vm.unlockedAchievements.count) / Double(max(vm.achievements.count, 1)), tint: .yellow, height: 10)}s' "$PROFILE"

perl -0pi -e 's{Text\("\\\(vm\.unlockedAchievements\.count\)/\\\(vm\.achievements\.count\)"\)\n\s*\.font\(\.subheadline\.weight\(\.semibold\)\)\n\s*\.foregroundStyle\(\.secondary\)}{KenneyStatusBadge(text: "\\(vm.unlockedAchievements.count)/\\(vm.achievements.count)", color: .yellow)}s' "$PROFILE"

perl -0pi -e 's{ProgressView\(value: Double\(min\(max\(pet\.hp, 0\), 100\)\), total: 100\)\n\s*\.tint\(\.pink\)}{KenneyProgressBar(progress: Double(min(max(pet.hp, 0), 100)) / 100, tint: .pink, height: 8)}s' "$PROFILE"

perl -0pi -e 's{\.background\(Color\(\.systemGroupedBackground\)\)}{.background(KenneyBackground(accent: .pink))}g' "$PROFILE"

echo
echo "Kontrola zmian:"
grep -n 'ProfileSectionBackground' "$PROFILE" || true
grep -n 'KenneyProgressBar' "$PROFILE" || true
grep -n 'KenneyStatusBadge' "$PROFILE" || true
grep -n 'kenneyButtonSquare' "$PROFILE" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'ProfileSectionBackground|KenneyProgressBar|KenneyStatusBadge|kenneyButtonSquare'"
