#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

python3 - "$APP" <<'PY'
import re, sys
from pathlib import Path

app = Path(sys.argv[1])
pix = app / "PixelGlyphIcons.swift"
src = pix.read_text()

src = src.replace(
    "case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle",
    "case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle\n    case brain, hand, eye, skull, frown, neutral",
    1,
)

rows = '''        case .brain:
            return ["................","....ppp..ppp....","...pppppppppp...","..pppppppppppp..","..pppppppppppp..","..pppppppppppp..","..pppppppppppp..","...pppppppppp...","....pppppppp....",".....pppppp.....","......pppp......",".......pp.......","................","................","................","................"]
        case .hand:
            return ["................","....y..y..y.....","....y..y..y.....","....y..y..y.....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....",".....yyyyyy.....",".....yyyyyy.....","......yyyy......","................","................","................","................"]
        case .eye:
            return ["................","................",".....wwwwww.....","...wwwwwwwwww...","..wwwwbbbbwwww..","..wwwbbbbbbwww..","..wwwbbbbbbwww..","..wwwwbbbbwwww..","...wwwwwwwwww...",".....wwwwww.....","................","................","................","................","................","................"]
        case .skull:
            return ["................","....wwwwwwww....","...wwwwwwwwww...","..wwwwwwwwwwww..","..wwwwwwwwwwww..","..wwkkwwwwkkww..","..wwkkwwwwkkww..","..wwwwwwwwwwww..","...wwwwkkwwww...","....wwwwwwww....","....wkwkwkwk....","....wwwwwwww....","................","................","................","................"]
        case .frown:
            return ["................","......yyyy......","....yyyyyyyy....","...yyyyyyyyyy...","..yyyyyyyyyyyy..","..yykyyyyyykyy..","..yykyyyyyykyy..","..yyyyyyyyyyyy..","..yyyyyyyyyyyy..","...yykyyyykyy...","....yykyykyy....",".....yyyyy......","................","................","................","................"]
        case .neutral:
            return ["................","......yyyy......","....yyyyyyyy....","...yyyyyyyyyy...","..yyyyyyyyyyyy..","..yykyyyyyykyy..","..yykyyyyyykyy..","..yyyyyyyyyyyy..","..yyyyyyyyyyyy..","..yyyyyyyyyyyy..","...yyyyyyyyyy...","....yyyyyyyy....",".....yyyyyy.....","................","................","................","................"]
'''
src = src.replace("        case .sparkle:\n", rows + "        case .sparkle:\n", 1)

mapping = '''        case "brain": return .brain
        case "\U0001f9e0": return .brain
        case "hand": return .hand
        case "\u270b": return .hand
        case "eye": return .eye
        case "\U0001f441\ufe0f", "\U0001f441": return .eye
        case "skull": return .skull
        case "\U0001f480": return .skull
        case "frown": return .frown
        case "\U0001f615": return .frown
        case "neutral": return .neutral
        case "\U0001f610": return .neutral
        case "happy", "cry": return .smile
        case "\U0001f604", "\U0001f62d": return .smile
'''
src = src.replace("        default: return nil", mapping + "        default: return nil", 1)
pix.write_text(src)
print("OK: PixelGlyphIcons.swift (nowe wzory)")

EMOJI_RANGES = [(0x1F000,0x1FAFF),(0x2600,0x27BF),(0x2B00,0x2BFF),(0x2190,0x21FF),(0x2300,0x23FF)]
SKIP = {"PixelGlyphIcons.swift"}

def is_emoji(ch):
    o = ord(ch)
    if ch in "\ufe0f\u200d\u20e3": return True
    return any(a <= o <= b for a,b in EMOJI_RANGES)

names = {
    "\u2694\ufe0f":"sword","\u2694":"sword","\U0001f9e0":"brain","\u270b":"hand",
    "\U0001f441\ufe0f":"eye","\U0001f441":"eye","\U0001f525":"flame","\u2728":"sparkle",
    "\U0001f62d":"cry","\U0001f615":"frown","\U0001f610":"neutral","\U0001f642":"smile",
    "\U0001f604":"happy","\u26a1\ufe0f":"bolt","\u26a1":"bolt","\U0001f480":"skull",
}

def strip(text):
    out = "".join(ch for ch in text if not is_emoji(ch))
    return re.sub(r"\s{2,}", " ", out).strip()

def convert(lit):
    if not any(is_emoji(c) for c in lit): return lit
    clean = strip(lit)
    if clean == "":
        return names.get(lit, "")
    return clean

lit_re = re.compile(r'"((?:[^"\\]|\\.)*)"')

for p in sorted(app.glob("*.swift")):
    if p.name in SKIP: continue
    s = p.read_text()
    n = lit_re.sub(lambda m: '"' + convert(m.group(1)).replace('\\','\\\\') + '"', s)
    if n != s:
        p.write_text(n)
        print(f"OK: {p.name}")

pairs = [
    ("Text(stat.icon)", "PixelGlyphIconView(emoji: stat.icon, size: 18)"),
    ("Text(level.rawEmoji)", "PixelGlyphIconView(emoji: level.rawEmoji, size: 28)"),
    ("Text(mood.rawEmoji)", "PixelGlyphIconView(emoji: mood.rawEmoji, size: 28)"),
    ("Text(difficulty.icon)", "PixelGlyphIconView(emoji: difficulty.icon, size: 16)"),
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
echo "Gotowe. Zbuduj (Cmd + B) i sprawdź widoki."
