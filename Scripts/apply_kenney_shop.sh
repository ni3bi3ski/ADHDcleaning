#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"
SHOP="$APP/ShopView.swift"

if ! grep -q 'struct ShopRowBackground' "$SHOP"; then
cat >> "$SHOP" <<'SWIFT'

// MARK: - Tło wiersza sklepu
private struct ShopRowBackground: View {
    var tint: Color
    var purchased: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                .fill(purchased ? Color.green.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(0.12)
            RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                .fill(tint.opacity(0.04))
        }
        .clipShape(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous))
    }
}
SWIFT
echo "Dodano ShopRowBackground."
else
  echo "ShopRowBackground już istnieje."
fi

perl -0pi -e 's{ProgressView\(value: Double\(vm\.gold\), total: Double\(max\(goal\.cost, 1\)\)\)\s*\.tint\(\.orange\)}{KenneyProgressBar(progress: Double(vm.gold) / Double(max(goal.cost, 1)), tint: .orange, height: 10)}' "$SHOP"

perl -0pi -e 's{Text\("\\\(items\.filter \{ \$0\.isPurchased \}\.count\)/\\\(items\.count\)"\)\s*\.font\(\.caption\.weight\(\.bold\)\)\s*\.foregroundStyle\(\.secondary\)\s*\.padding\(\.horizontal, 10\)\s*\.padding\(\.vertical, 4\)\s*\.background\(Capsule\(\)\.fill\(Color\(\.systemFill\)\)\)}{KenneyStatusBadge(text: "\\(items.filter { \$0.isPurchased }.count)/\\(items.count)", color: category.swiftUIColor)}s' "$SHOP"

perl -0pi -e 's{\.background\(\n\s*RoundedRectangle\(cornerRadius: 12, style: \.continuous\)\n\s*\.fill\(LinearGradient\(colors: \[tint, tint\.opacity\(0\.6\)\],\n\s*startPoint: \.topLeading, endPoint: \.bottomTrailing\)\)\n\s*\)}{.background {\n                Image("kenneyButtonSquare")\n                    .resizable()\n                    .scaledToFit()\n                    .opacity(0.75)\n                    .colorMultiply(tint)\n            }}s' "$SHOP"

perl -0pi -e 's{\.background\(\n\s*RoundedRectangle\(cornerRadius: 14, style: \.continuous\)\n\s*\.fill\(item\.isPurchased \? Color\.green\.opacity\(0\.08\) : Color\(\.secondarySystemGroupedBackground\)\)\n\s*\)}{.background { ShopRowBackground(tint: tint, purchased: item.isPurchased) }}s' "$SHOP"

perl -0pi -e 's{Image\(systemName: "checkmark\.seal\.fill"\)\n\s*\.font\(\.title3\)\n\s*\.foregroundStyle\(Color\.green\)\n\s*\.frame\(minWidth: 78\)}{Image("kenneyCheckmark")\n                .resizable()\n                .scaledToFit()\n                .frame(width: 26, height: 26)\n                .frame(minWidth: 78)}s' "$SHOP"

perl -0pi -e 's{\.background\(\n\s*Capsule\(\)\.fill\(LinearGradient\(colors: \[\.yellow, \.orange\],\n\s*startPoint: \.leading, endPoint: \.trailing\)\)\n\s*\)}{.background {\n                        Image("kenneyButtonBlue")\n                            .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)\n                    }\n                    .clipShape(Capsule())}s' "$SHOP"

echo
echo "Kontrola zmian:"
grep -n 'KenneyProgressBar' "$SHOP" || true
grep -n 'KenneyStatusBadge' "$SHOP" || true
grep -n 'ShopRowBackground' "$SHOP" || true
grep -n 'kenneyButtonSquare' "$SHOP" || true
grep -n 'kenneyButtonBlue' "$SHOP" || true

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
echo "  git diff | grep -E 'KenneyProgressBar|KenneyStatusBadge|ShopRowBackground|kenneyButton'"
