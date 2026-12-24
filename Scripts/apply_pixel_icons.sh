#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/PixelGlyphIcons.swift" <<'SWIFT'
import SwiftUI

// MARK: - Pixel-art ikony w stylu Kenney
enum PixelGlyph {
    case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle

    var rows: [String] {
        switch self {
        case .broom:
            return [
                "................", "............yy..", "...........yy...", "..........yy....",
                ".........yy.....", "........yy......", ".......yy.......", "......yy........",
                ".....yy.........", "....yyyy........", "...yyyyyy.......", "..yyyyyyyy......",
                "..yyyyyyyy......", "..yyyyyyyy......", "...yyyyyy.......", "................",
            ]
        case .shield:
            return [
                "................", "..kkkkkkkkkkkk..", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..",
                "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..", "...kbbbbbbbbk...",
                "...kbbbbbbbbk...", "....kbbbbbbk....", "....kbbbbbbk....", ".....kbbbbk.....",
                "......kbbk......", ".......kk.......", "................", "................",
            ]
        case .sword:
            return [
                "................", ".............ww.", "............www.", "...........www..",
                "..........www...", ".........www....", "........www.....", ".......www......",
                "......www.......", ".....www........", "....yyy.........", "...yyy..........",
                "..yyy...........", "................", "................", "................",
            ]
        case .amulet:
            return [
                "................", "......kkkk......", ".....k....k.....", "....k......k....",
                "...k........k...", "....k......k....", ".....k.pppk.....", "......kppk......",
                "......kppk......", ".....kppppk.....", ".....kppppk.....", "......kppk......",
                ".......kk.......", "................", "................", "................",
            ]
        case .coin:
            return [
                "................", "......kkkk......", "....kkyyyykk....", "...kyyyyyyyyk...",
                "..kyyyoyyyyoyk..", "..kyyoyyyyoyyk..", "..kyyyyyyyyyyk..", "..kyyyyoyyyyyk..",
                "..kyyyyyoyyyyk..", "..kyyyyyyyyyyk..", "..kyyoyyyyoyyk..", "...kyyyyyyyyk...",
                "....kkyyyykk....", "......kkkk......", "................", "................",
            ]
        case .gift:
            return [
                "................", "....rr...rr.....", "...rrrrrrrrr....", "....rrrrrrr.....",
                "......rrr.......", "..kkkkkkkkkkkk..", "..krrrrrrrrrrk..", "..krrrrrrrrrrk..",
                "..krrrryyrrrrk..", "..krrrryyrrrrk..", "..krrrrrrrrrrk..", "..krrrrrrrrrrk..",
                "..kkkkkkkkkkkk..", "................", "................", "................",
            ]
        case .chest:
            return [
                "................", "................", "..kkkkkkkkkkkk..", "..kyyyyyyyyyyk..",
                "..kyooooooook...", "..kyooooooook...", "..kkkkkkkkkkkk..", "..kyooyyooooyk..",
                "..kyooyyooooyk..", "..kyoooooooyk...", "..kyoooooooyk...", "..kkkkkkkkkkkk..",
                "................", "................", "................", "................",
            ]
        case .flame:
            return [
                "................", ".......r........", "......rrr.......", ".....rroorr.....",
                "....rroooorr....", "...rrooooooor...", "..rroooyyoooor..", "..roooyyyyoooor.",
                "..roooyyyyoooor.", "..rrooyyyyoorr..", "...rroooooorr...", "....rroooorr....",
                ".....rrrrrr.....", "................", "................", "................",
            ]
        case .bolt:
            return [
                "................", "........yyyy....", ".......yyyy.....", "......yyyy......",
                ".....yyyy.......", "....yyyyyyyy....", "...yyyyyyyy.....", "......yyyy......",
                ".....yyyy.......", "....yyyy........", "...yyy..........", "..yy............",
                "................", "................", "................", "................",
            ]
        case .heart:
            return [
                "................", "...rr....rr.....", "..rrrr..rrrr....", ".rrrrrrrrrrrr...",
                ".rrrrrrrrrrrr...", ".rrrrrrrrrrrr...", "..rrrrrrrrrr....", "...rrrrrrrr.....",
                "....rrrrrr......", ".....rrrr.......", "......rr........", "................",
                "................", "................", "................", "................",
            ]
        case .bag:
            return [
                "................", "......kkkk......", ".....k....k.....", "....kkkkkkkk....",
                "...kbbbbbbbbk...", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..",
                "..kbbbbyybbbbk..", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..", "..kbbbbbbbbbbk..",
                "..kkkkkkkkkkkk..", "................", "................", "................",
            ]
        case .tomato:
            return [
                "................", ".......gg.......", "......gggg......", ".......gg.......",
                "....rrrrrrrr....", "...rrrrrrrrrr...", "..rrrrrrrrrrrr..", "..rrrrrrrrrrrr..",
                "..rrrrrrrrrrrr..", "..rrrrrrrrrrrr..", "...rrrrrrrrrr...", "....rrrrrrrr....",
                ".....rrrrrr.....", "................", "................", "................",
            ]
        case .target:
            return [
                "................", "......rrrr......", "....rrwwwwrr....", "...rwwrrrrwwr...",
                "..rwwrrrrrrwwr..", "..rwrrrrrrrrwr..", ".rwwrrrwwrrrwwr.", ".rwrrrrwwrrrrwr.",
                ".rwrrrrrrrrrrwr.", ".rwwrrrrrrrrwwr.", "..rwrrrrrrrrwr..", "..rwwrrrrrrwwr..",
                "...rwwrrrrwwr...", "....rrwwwwrr....", "......rrrr......", "................",
            ]
        case .smile:
            return [
                "................", "......yyyy......", "....yyyyyyyy....", "...yyyyyyyyyy...",
                "..yyyyyyyyyyyy..", "..yykyyyyyykyy..", "..yykyyyyyykyy..", "..yyyyyyyyyyyy..",
                "..yyyyyyyyyyyy..", "..yykyyyyyykyy..", "...yykyyyykyy...", "....yyyyyyyy....",
                ".....yyyyyy.....", "................", "................", "................",
            ]
        case .sparkle:
            return [
                "................", ".......yy.......", ".......yy.......", "......yyyy......",
                "..yy..yyyy..yy..", "..yyyyyyyyyyyy..", "...yyyyyyyyyy...", "....yyyyyyyy....",
                "...yyyyyyyyyy...", "..yyyyyyyyyyyy..", "..yy..yyyy..yy..", "......yyyy......",
                ".......yy.......", ".......yy.......", "................", "................",
            ]
        }
    }
}

enum PixelGlyphMap {
    static func glyph(for emoji: String) -> PixelGlyph? {
        switch emoji {
        case "🧹", "🧽", "🧴", "🪣", "🧺", "🛁", "🪄", "🧼": return .broom
        case "🛡️", "🛡": return .shield
        case "🗡️", "🗡", "⚔️", "⚔", "🔨", "🏹", "🪶": return .sword
        case "📿", "🧿", "💍", "⏳", "🏅": return .amulet
        case "🪙", "💰", "💵": return .coin
        case "🎁": return .gift
        case "📦": return .chest
        case "🔥": return .flame
        case "⚡", "⚡️": return .bolt
        case "❤️", "❤": return .heart
        case "🎒": return .bag
        case "🍅": return .tomato
        case "🎯": return .target
        case "🙂": return .smile
        default: return nil
        }
    }
}

// MARK: - Widok ikony
struct PixelIconView: View {
    let emoji: String
    var size: CGFloat = 28

    var body: some View {
        Group {
            if let glyph = PixelGlyphMap.glyph(for: emoji) {
                PixelGlyphCanvas(glyph: glyph)
            } else {
                PixelGlyphCanvas(glyph: .sparkle)
                    .opacity(0.9)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct PixelGlyphCanvas: View {
    let glyph: PixelGlyph

    var body: some View {
        Canvas { ctx, canvas in
            let unit = min(canvas.width, canvas.height) / 16
            for (r, row) in glyph.rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard let color = Self.color(ch) else { continue }
                    let rect = CGRect(x: CGFloat(c) * unit, y: CGFloat(r) * unit,
                                      width: unit, height: unit)
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
    }

    private static func color(_ ch: Character) -> Color? {
        switch ch {
        case "k": return Color(white: 0.08)
        case "w": return Color(white: 0.96)
        case "y": return Color(red: 0.95, green: 0.78, blue: 0.25)
        case "o": return Color(red: 0.90, green: 0.55, blue: 0.18)
        case "r": return Color(red: 0.82, green: 0.22, blue: 0.22)
        case "g": return Color(red: 0.32, green: 0.68, blue: 0.30)
        case "b": return Color(red: 0.28, green: 0.48, blue: 0.82)
        case "p": return Color(red: 0.55, green: 0.35, blue: 0.82)
        default: return nil
        }
    }
}
SWIFT

echo "OK: PixelGlyphIcons.swift"

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

app = Path(sys.argv[1])

def patch(name, pairs):
    p = app / name
    text = p.read_text()
    for old, new in pairs:
        if old not in text:
            print(f"UWAGA {name}: nie znaleziono fragmentu")
            continue
        text = text.replace(old, new)
    p.write_text(text)
    print(f"OK: {name}")

patch("ContentView.swift", [
    ("Text(emoji).font(.title2)", "PixelIconView(emoji: emoji, size: 26)"),
])

patch("Equipment.swift", [
    ("Text(item?.icon ?? slot.icon)\n                .font(.title2)",
     "PixelIconView(emoji: item?.icon ?? slot.icon, size: 28)"),
    ("Text(item.icon)\n                        .font(.title3)",
     "PixelIconView(emoji: item.icon, size: 24)"),
])
PY

echo
echo "Sprawdz diff:"
echo "  git status --short"
