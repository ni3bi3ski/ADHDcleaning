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

if "case brain" not in src:
    src = src.replace(
        "case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle",
        "case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle\n    case brain, hand, eye",
        1,
    )
    rows = '''        case .brain:
            return ["................","....ppp..ppp....","...pppppppppp...","..pppppppppppp..","..pppppppppppp..","..pppppppppppp..","..pppppppppppp..","...pppppppppp...","....pppppppp....",".....pppppp.....","......pppp......",".......pp.......","................","................","................","................"]
        case .hand:
            return ["................","....y..y..y.....","....y..y..y.....","....y..y..y.....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....","....yyyyyyyy....",".....yyyyyy.....",".....yyyyyy.....","......yyyy......","................","................","................","................"]
        case .eye:
            return ["................","................",".....wwwwww.....","...wwwwwwwwww...","..wwwwbbbbwwww..","..wwwbbbbbbwww..","..wwwbbbbbbwww..","..wwwwbbbbwwww..","...wwwwwwwwww...",".....wwwwww.....","................","................","................","................","................","................"]
'''
    src = src.replace("        case .sparkle:\n", rows + "        case .sparkle:\n", 1)
    mapping = '''        case "brain", "\U0001f9e0": return .brain
        case "hand", "\u270b": return .hand
        case "eye", "\U0001f441\ufe0f", "\U0001f441": return .eye
'''
    src = src.replace("        default: return nil", mapping + "        default: return nil", 1)
    pix.write_text(src)
    print("OK: PixelGlyphIcons.swift")
else:
    print("BEZ ZMIAN: PixelGlyphIcons.swift")

pairs = [
    ("Text(stat.icon)", "PixelGlyphIconView(emoji: stat.icon, size: 20)"),
    ("Text(statType.icon)", "PixelGlyphIconView(emoji: statType.icon, size: 20)"),
    ("Text(playerStat.icon)", "PixelGlyphIconView(emoji: playerStat.icon, size: 20)"),
]
for p in sorted(app.glob("*.swift")):
    s = p.read_text()
    n = s
    for old, rep in pairs:
        n = n.replace(old, rep)
    if n != s:
        p.write_text(n)
        print(f"UI: {p.name}")
PY

echo
echo "Zbuduj (Cmd + B) i sprawdz statystyki w Profilu."
