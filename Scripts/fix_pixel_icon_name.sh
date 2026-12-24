#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])

def patch(name, pairs):
    p = app / name
    text = p.read_text()
    for old, new in pairs:
        if old not in text:
            print(f"UWAGA {name}: brak fragmentu")
            continue
        text = text.replace(old, new)
    p.write_text(text)
    print(f"OK: {name}")

patch("PixelGlyphIcons.swift", [
    ("struct PixelIconView: View {", "struct PixelGlyphIconView: View {"),
])

patch("ContentView.swift", [
    ("PixelIconView(emoji: emoji", "PixelGlyphIconView(emoji: emoji"),
])

patch("Equipment.swift", [
    ("PixelIconView(emoji:", "PixelGlyphIconView(emoji:"),
])
PY

echo
echo "Sprawdz build w Xcode (Cmd + B)"
