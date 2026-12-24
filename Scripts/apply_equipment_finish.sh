#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])

def patch(path, pairs):
    text = path.read_text()
    for old, new, label in pairs:
        if new in text:
            print(f"Już jest: {label}")
        elif old in text:
            text = text.replace(old, new, 1)
            print(f"OK: {label}")
        else:
            print(f"NIE ZNALEZIONO: {label}")
    path.write_text(text)

patch(app / "KenneyTheme.swift", [
    (
        r'''    var color: KenneyButtonColor = .green
    let action: () -> Void
''',
        r'''    var color: KenneyButtonColor = .green
    var compact: Bool = false
    let action: () -> Void
''',
        "parametr compact w KenneyPrimaryButton",
    ),
    (
        r'''            .font(.headline)
            .foregroundStyle(Color.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
''',
        r'''            .font(compact ? .subheadline.weight(.bold) : .headline)
            .foregroundStyle(Color.white)
            .padding(.horizontal, compact ? 12 : 18)
            .padding(.vertical, compact ? 7 : 12)
            .frame(maxWidth: compact ? nil : CGFloat.infinity)
''',
        "wymiary kompaktowego przycisku",
    ),
])

equip = app / "Equipment.swift"

patch(equip, [
    (
        r'''                Button("Zdejmij") { store.unequip(slot, vm: vm) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
''',
        r'''                KenneyPrimaryButton(title: "Zdejmij", color: .blue, compact: true) {
                    store.unequip(slot, vm: vm)
                }
''',
        "przycisk Zdejmij",
    ),
    (
        r'''                        Button(isOn ? "Założone" : "Załóż") { store.equip(item, vm: vm) }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .disabled(isOn)
''',
        r'''                        KenneyPrimaryButton(title: isOn ? "Założone" : "Załóż",
                                            color: isOn ? .blue : .green,
                                            compact: true) {
                            store.equip(item, vm: vm)
                        }
                        .disabled(isOn)
''',
        "przycisk Załóż",
    ),
    (
        r'''                    Text("\(item.rarity.title) · \(item.bonusText(for: cls))")
                        .font(.caption)
                        .foregroundStyle(item.rarity.color)
''',
        r'''                    HStack(spacing: 6) {
                        KenneyStatusBadge(text: item.rarity.title.uppercased(), color: item.rarity.color)
                        Text(item.bonusText(for: cls))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
''',
        "badge rzadkości w slocie",
    ),
    (
        r'''                        Text("\(item.slot.title) · \(item.rarity.title) · \(item.bonusText(for: cls))" + (item.classAffinity == cls ? " ⭐" : ""))
                            .font(.caption)
                            .foregroundStyle(item.rarity.color)
''',
        r'''                        KenneyStatusBadge(text: item.rarity.title.uppercased(), color: item.rarity.color)
                        Text("\(item.slot.title) · \(item.bonusText(for: cls))" + (item.classAffinity == cls ? " ⭐" : ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
''',
        "badge rzadkości w plecaku",
    ),
    (
        r'''systemImage: "arrow.up.circle.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
''',
        r'''systemImage: "arrow.up.circle.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .equipActionLabel("kenneyButtonBlue")
''',
        "przycisk połącz",
    ),
    (
        r'''systemImage: "arrow.3.trianglepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
''',
        r'''systemImage: "arrow.3.trianglepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .equipActionLabel("kenneyButtonGreen")
''',
        "przycisk złomuj",
    ),
])

text = equip.read_text()
n = text.count(".buttonStyle(.bordered)")
if n:
    text = text.replace(".buttonStyle(.bordered)", ".buttonStyle(KenneyPressStyle())")
    print(f"OK: styl przycisków porządków ({n})")

helper = r'''
// MARK: - Etykieta akcji Kenney
private extension View {
    func equipActionLabel(_ imageName: String) -> some View {
        self
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                Image(imageName)
                    .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
            }
            .clipShape(Capsule())
    }
}
'''
if "func equipActionLabel" not in text:
    text += helper
    print("OK: helper equipActionLabel")
equip.write_text(text)
PY

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
