#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

git checkout cb381ca^ -- "$APP"
echo "Przywrocono pliki."

python3 - "$APP" <<'PY'
import re, sys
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

EMOJI_RANGES = [(0x1F000,0x1FAFF),(0x2600,0x27BF),(0x2B00,0x2BFF)]
SKIP = {"PixelGlyphIcons.swift"}

def is_emoji(ch):
    o = ord(ch)
    if ch in "\ufe0f\u200d\u20e3": return True
    return any(a <= o <= b for a,b in EMOJI_RANGES)

names = {
    "\U0001f9f9":"broom","\U0001f9fd":"broom","\U0001f9f4":"broom","\U0001fa63":"broom",
    "\U0001f9fa":"broom","\U0001f6c1":"broom","\U0001fa84":"broom","\U0001f9fc":"broom",
    "\U0001f6e1\ufe0f":"shield","\U0001f6e1":"shield",
    "\U0001f5e1\ufe0f":"sword","\U0001f5e1":"sword","\u2694\ufe0f":"sword","\u2694":"sword",
    "\U0001f528":"sword","\U0001f3f9":"sword","\U0001fab6":"sword",
    "\U0001f4ff":"amulet","\U0001f9ff":"amulet","\U0001f48d":"amulet","\u231b":"amulet","\U0001f3c5":"amulet",
    "\U0001fa99":"coin","\U0001f4b0":"coin","\U0001f4b5":"coin",
    "\U0001f381":"gift","\U0001f4e6":"chest","\U0001f525":"flame","\u26a1\ufe0f":"bolt","\u26a1":"bolt",
    "\u2764\ufe0f":"heart","\u2764":"heart","\U0001f392":"bag","\U0001f345":"tomato","\U0001f3af":"target",
    "\U0001f642":"smile","\u2728":"sparkle","\U0001f9e0":"brain","\u270b":"hand",
    "\U0001f441\ufe0f":"eye","\U0001f441":"eye","\U0001f480":"skull",
    "\U0001f62d":"cry","\U0001f615":"frown","\U0001f610":"neutral","\U0001f604":"happy",
}

def strip(text):
    out = "".join(ch for ch in text if not is_emoji(ch))
    return re.sub(r"\s{2,}", " ", out).strip()

def convert(lit):
    if not any(is_emoji(c) for c in lit): return None
    clean = strip(lit)
    if clean == "":
        return names.get(lit, "sparkle")
    return clean

lit_re = re.compile(r'"([^"\\\\\n]*)"')

for p in sorted(app.glob("*.swift")):
    if p.name in SKIP: continue
    s = p.read_text()
    def repl(m):
        lit = m.group(1)
        if "\\" in lit or "\(" in lit:
            return m.group(0)
        new = convert(lit)
        return m.group(0) if new is None else '"' + new + '"'
    n = lit_re.sub(repl, s)
    if n != s:
        p.write_text(n)
        print(f"OK: {p.name}")

pairs = [
    ("Text(stat.icon)", "PixelGlyphIconView(emoji: stat.icon, size: 18)"),
    ("Text(level.rawEmoji)", "PixelGlyphIconView(emoji: level.rawEmoji, size: 28)"),
    ("Text(mood.rawEmoji)", "PixelGlyphIconView(emoji: mood.rawEmoji, size: 28)"),
    ("Text(difficulty.icon)", "PixelGlyphIconView(emoji: difficulty.icon, size: 16)"),
    ("Text(item.icon)", "PixelGlyphIconView(emoji: item.icon, size: 22)"),
    ("Text(pet.icon)", "PixelGlyphIconView(emoji: pet.icon, size: 32)"),
]
for p in app.glob("*.swift"):
    if p.name in SKIP: continue
    s = p.read_text()
    n = s
    for old, rep in pairs: n = n.replace(old, rep)
    if n != s:
        p.write_text(n)
        print(f"UI: {p.name}")
PY

echo
echo "Gotowe. Zbuduj (Cmd + B)."
