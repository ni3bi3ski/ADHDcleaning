#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])
pix = app / "PixelGlyphIcons.swift"
src = pix.read_text()

if 'case "broom": return .broom' not in src:
    anchor = "    static func glyph(for emoji: String) -> PixelGlyph? {\n        switch emoji {\n"
    names = '''        case "broom": return .broom
        case "shield": return .shield
        case "sword": return .sword
        case "amulet": return .amulet
        case "coin": return .coin
        case "gift": return .gift
        case "chest": return .chest
        case "flame": return .flame
        case "bolt": return .bolt
        case "heart": return .heart
        case "bag": return .bag
        case "tomato": return .tomato
        case "target": return .target
        case "smile", "happy", "cry": return .smile
        case "sparkle", "brain", "hand", "eye", "skull", "frown", "neutral": return .sparkle
'''
    src = src.replace(anchor, anchor + names, 1)
    pix.write_text(src)
    print("OK: nazwy wzorow")

def patch(name, pairs):
    p = app / name
    s = p.read_text()
    n = s
    for old, new in pairs:
        n = n.replace(old, new)
    if n != s:
        p.write_text(n)
        print(f"OK: {name}")
    else:
        print(f"BEZ ZMIAN: {name}")

patch("ContentView.swift", [
    ("Text(emoji).font(.title2)", "PixelGlyphIconView(emoji: emoji, size: 26)"),
])

patch("Equipment.swift", [
    ("Text(item?.icon ?? slot.icon)\n                .font(.title2)",
     "PixelGlyphIconView(emoji: item?.icon ?? slot.icon, size: 28)"),
    ("Text(item.icon)\n                        .font(.title3)",
     "PixelGlyphIconView(emoji: item.icon, size: 24)"),
])
PY

echo
echo "Zbuduj (Cmd + B) i sprawdz Pulpit oraz Ekwipunek."
