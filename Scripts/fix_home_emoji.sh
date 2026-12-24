#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/HomePixelIcons.swift" <<'SWIFT'
import SwiftUI

private func hc(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

enum HomeIconSprites {
    struct Sprite {
        let rows: [String]
        let palette: [Character: Color]
    }

    static func sprite(for name: String) -> Sprite? {
        switch name {
        case "tomato": return tomato
        case "gift": return gift
        case "target": return target
        case "check": return check
        case "list": return list
        case "bolt": return bolt
        case "mood": return mood
        default: return nil
        }
    }

    static let tomato = Sprite(rows: [
        "...gg...",
        "..gggg..",
        ".rrrrrr.",
        "rrrrrrrr",
        "rrrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
    ], palette: ["r": hc(0.90, 0.25, 0.20), "g": hc(0.25, 0.65, 0.30)])

    static let gift = Sprite(rows: [
        "..y..y..",
        ".yyyyyy.",
        "rrrrrrrr",
        "rrryyrrr",
        "rrryyrrr",
        "rrryyrrr",
        "rrryyrrr",
        "rrrrrrrr",
    ], palette: ["r": hc(0.88, 0.25, 0.28), "y": hc(1.0, 0.82, 0.25)])

    static let target = Sprite(rows: [
        "..rrrr..",
        ".rrrrrr.",
        "rr.ww.rr",
        "rr.ww.rr",
        "rr.ww.rr",
        "rr.ww.rr",
        ".rrrrrr.",
        "..rrrr..",
    ], palette: ["r": hc(0.90, 0.30, 0.25), "w": hc(1.0, 0.98, 0.92)])

    static let check = Sprite(rows: [
        "........",
        "......gg",
        ".....gg.",
        "g...gg..",
        ".gggg...",
        "..gg....",
        "........",
        "........",
    ], palette: ["g": hc(0.30, 0.80, 0.40)])

    static let list = Sprite(rows: [
        "........",
        ".bb.bbbb",
        "........",
        ".bb.bbbb",
        "........",
        ".bb.bbbb",
        "........",
        "........",
    ], palette: ["b": hc(0.35, 0.55, 0.85)])

    static let bolt = Sprite(rows: [
        "....yyy.",
        "...yyy..",
        "..yyy...",
        ".yyyyyy.",
        "...yyy..",
        "..yy....",
        ".yy.....",
        "y.......",
    ], palette: ["y": hc(1.0, 0.82, 0.20)])

    static let mood = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yyyyyyyy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": hc(1.0, 0.85, 0.30), "e": hc(0.15, 0.12, 0.10), "m": hc(0.60, 0.35, 0.15)])
}

struct HomeIconView: View {
    let name: String
    var size: CGFloat = 24

    var body: some View {
        if let sprite = HomeIconSprites.sprite(for: name) {
            PixelGridView(rows: sprite.rows, palette: sprite.palette, size: size)
        } else {
            Text(name).font(.system(size: size * 0.8))
        }
    }
}
SWIFT

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "ContentView.swift"
s = p.read_text()

pairs = [
    ('Text("\u26A1 \\(n)")', 'Text("BOOST \\(n)")'),
    ('homeTile(emoji: "\U0001F345"', 'homeTile(emoji: "tomato"'),
    ('homeTile(emoji: "\U0001F381"', 'homeTile(emoji: "gift"'),
    ('homeTile(emoji: "\U0001F3AF"', 'homeTile(emoji: "target"'),
    ('?.rawEmoji ?? "\U0001F642"', '?.rawEmoji ?? "mood"'),
    ('statTile(emoji: "\u2705"', 'statTile(emoji: "check"'),
    ('statTile(emoji: "\U0001F4CB"', 'statTile(emoji: "list"'),
    ('statTile(emoji: "\u26A1\uFE0F"', 'statTile(emoji: "bolt"'),
    ('Text(emoji).font(.title2)', 'HomeIconView(name: emoji, size: 26)'),
    ('Text(emoji).font(.title3)', 'HomeIconView(name: emoji, size: 22)'),
    ('Text("\U0001F381").font(.title2)', 'HomeIconView(name: "gift", size: 26)'),
    ('Zr\u00f3b co\u015b ma\u0142ego \U0001F48A', 'Zr\u00f3b co\u015b ma\u0142ego'),
    ('Jeste\u015b legend\u0105! \U0001F3C6', 'Jeste\u015b legend\u0105!'),
    ('Ko\u0142o nagr\u00f3d czeka na Ciebie \U0001F3A1', 'Ko\u0142o nagr\u00f3d czeka na Ciebie'),
    ('Nie psuj jej \U0001F525', 'Nie psuj jej'),
    ('Dasz rad\u0119! \U0001F4AA', 'Dasz rad\u0119!'),
    ('"\u2694\uFE0F Boss tygodnia pokonany"', '"Boss tygodnia pokonany"'),
    ('"\u2694\uFE0F \\(BossCatalog.name(boss.kind)) \u00b7 \\(pct)% HP"',
     '"\\(BossCatalog.name(boss.kind)) \u00b7 \\(pct)% HP"'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:45]}")

p.write_text(s)
print("OK: ContentView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz ekran glowny."
