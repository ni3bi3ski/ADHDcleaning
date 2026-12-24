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

patch(app / "ContentView.swift", [
    (
        r'''Circle().fill(Color.yellow.opacity(0.15)).frame(width: 40, height: 40)''',
        r'''Image("kenneyButtonSquare")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 40, height: 40)
                        .colorMultiply(.yellow)''',
        "ikona karty punktów",
    ),
    (
        r'''Image(systemName: "plus.circle.fill")
                        .foregroundColor(.yellow).font(.title3)''',
        r'''Image(systemName: "plus.circle.fill")
                        .foregroundColor(.white).font(.title3)''',
        "kolor plusa w karcie punktów",
    ),
    (
        r'''            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.yellow.opacity(0.10))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.yellow.opacity(0.35), lineWidth: 1))
            )
''',
        r'''            .kenneyCard(accent: .yellow, padding: 14)
''',
        "karta Kenney dla punktów do rozdania",
    ),
    (
        r'''.background(Circle().fill(vm.currentMood == mood ? accentColor.opacity(0.2) : Color.clear))''',
        r'''.background {
                                if vm.currentMood == mood {
                                    Image("kenneyButtonSquare")
                                        .resizable()
                                        .scaledToFit()
                                        .colorMultiply(accentColor)
                                        .opacity(0.85)
                                }
                            }''',
        "zaznaczony nastrój",
    ),
    (
        r'''        .padding(20)
        .presentationDetents([.height(190)])''',
        r'''        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KenneyBackground(accent: accentColor))
        .presentationDetents([.height(190)])''',
        "tło arkusza nastroju",
    ),
    (
        r'''let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)''',
        r'''let shape = RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)''',
        "promień rogu sceny",
    ),
    (
        r'''.overlay(shape.strokeBorder(accentColor.opacity(0.3), lineWidth: 1))''',
        r'''.overlay(shape.strokeBorder(accentColor.opacity(0.22), lineWidth: 1))''',
        "ramka sceny",
    ),
])
PY

echo
echo "Sprawdź diff:"
echo "  git diff --stat"
