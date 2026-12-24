#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/ReportPixelIcons.swift" <<'SWIFT'
import SwiftUI

private func rc(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

enum ReportIconSprites {
    struct Sprite {
        let rows: [String]
        let palette: [Character: Color]
    }

    static func sprite(for name: String) -> Sprite? {
        switch name {
        case "check": return check
        case "tomato": return tomato
        case "bolt": return bolt
        case "coin": return coin
        case "calendar": return calendar
        case "trophy": return trophy
        case "heart": return heart
        default: return nil
        }
    }

    static let check = Sprite(rows: [
        "........",
        "......gg",
        ".....gg.",
        "g...gg..",
        ".gggg...",
        "..gg....",
        "........",
        "........",
    ], palette: ["g": rc(0.30, 0.80, 0.40)])

    static let tomato = Sprite(rows: [
        "...gg...",
        "..gggg..",
        ".rrrrrr.",
        "rrrrrrrr",
        "rrrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
    ], palette: ["r": rc(0.90, 0.25, 0.20), "g": rc(0.25, 0.65, 0.30)])

    static let bolt = Sprite(rows: [
        "....yyy.",
        "...yyy..",
        "..yyy...",
        ".yyyyyy.",
        "...yyy..",
        "..yy....",
        ".yy.....",
        "y.......",
    ], palette: ["y": rc(1.0, 0.82, 0.20)])

    static let coin = Sprite(rows: [
        "..oooo..",
        ".oyyyyo.",
        "oywyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        ".oyyyyo.",
        "..oooo..",
    ], palette: ["y": rc(1.0, 0.82, 0.25), "o": rc(0.78, 0.52, 0.10), "w": rc(1.0, 0.96, 0.70)])

    static let calendar = Sprite(rows: [
        ".w....w.",
        "rrrrrrrr",
        "rrrrrrrr",
        "wwwwwwww",
        "w.ww.www",
        "wwwwwwww",
        "w.ww.www",
        "wwwwwwww",
    ], palette: ["r": rc(0.90, 0.30, 0.25), "w": rc(0.97, 0.97, 0.95)])

    static let trophy = Sprite(rows: [
        ".yyyyyy.",
        "yyyyyyyy",
        "yyyyyyyy",
        ".yyyyyy.",
        "..yyyy..",
        "...yy...",
        "..yyyy..",
        ".yyyyyy.",
    ], palette: ["y": rc(1.0, 0.80, 0.25)])

    static let heart = Sprite(rows: [
        ".rr..rr.",
        "rrrrrrrr",
        "rrrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
        "...rr...",
        "........",
    ], palette: ["r": rc(0.92, 0.22, 0.28)])
}

struct ReportIconView: View {
    let name: String
    var size: CGFloat = 22

    var body: some View {
        if let sprite = ReportIconSprites.sprite(for: name) {
            PixelGridView(rows: sprite.rows, palette: sprite.palette, size: size)
        } else {
            Text(name).font(.system(size: size * 0.75))
        }
    }
}
SWIFT

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "TasksTabView.swift"
s = p.read_text()

pairs = [
    ('tile("\u2705"', 'tile("check"'),
    ('tile("\U0001F345"', 'tile("tomato"'),
    ('tile("\u26A1\uFE0F"', 'tile("bolt"'),
    ('tile("\U0001FA99"', 'tile("coin"'),
    ('tile("\U0001F4C5"', 'tile("calendar"'),
    ('tile("\U0001F3C6"', 'tile("trophy"'),
    ('tile("\U0001F494"', 'tile("heart"'),
    ('Text(icon)', 'ReportIconView(name: icon, size: 22)'),
]

for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old}")

p.write_text(s)
print("OK: kafelki raportu")
PY

echo "Zbuduj (Cmd + B) i otworz raport tygodniowy."
