#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/MoodPixelIcons.swift" <<'SWIFT'
import SwiftUI

private func mc(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

enum MoodIconSprites {
    struct Sprite {
        let rows: [String]
        let palette: [Character: Color]
    }

    static func sprite(for mood: MoodLevel) -> Sprite {
        switch mood {
        case .terrible: return terrible
        case .bad:      return bad
        case .neutral:  return neutral
        case .good:     return good
        case .great:    return great
        }
    }

    static let terrible = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yyymmyyy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": mc(0.95, 0.45, 0.35), "e": mc(0.12, 0.10, 0.10), "m": mc(0.35, 0.15, 0.15)])

    static let bad = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yyyyyyyy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": mc(0.98, 0.65, 0.30), "e": mc(0.12, 0.10, 0.10), "m": mc(0.40, 0.22, 0.12)])

    static let neutral = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yyyyyyyy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": mc(0.82, 0.82, 0.80), "e": mc(0.15, 0.14, 0.13), "m": mc(0.45, 0.44, 0.42)])

    static let good = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yymyyemy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": mc(0.98, 0.84, 0.35), "e": mc(0.12, 0.10, 0.10), "m": mc(0.55, 0.30, 0.15)])

    static let great = Sprite(rows: [
        "..yyyy..",
        ".yyyyyy.",
        "yyeyyeyy",
        "yyyyyyyy",
        "yymyyemy",
        "yyymmyyy",
        ".yyyyyy.",
        "..yyyy..",
    ], palette: ["y": mc(0.55, 0.85, 0.40), "e": mc(0.10, 0.20, 0.08), "m": mc(0.18, 0.35, 0.12)])
}

struct MoodIconView: View {
    let mood: MoodLevel
    var size: CGFloat = 32

    var body: some View {
        let sprite = MoodIconSprites.sprite(for: mood)
        PixelGridView(rows: sprite.rows, palette: sprite.palette, size: size)
            .accessibilityLabel(mood.rawValue)
    }
}
SWIFT

python3 - "$APP" <<'PY'
import re, sys
from pathlib import Path

p = Path(sys.argv[1]) / "ContentView.swift"
s = p.read_text()

s, n = re.subn(r'Text\(emoji\)\s*\n\s*\.font\(\.title2\)', 'HomeIconView(name: emoji, size: 26)', s)
print(f"homeTile: {n}")

pairs = [
    ('homeTile(emoji: moodEmoji', 'homeTile(emoji: "mood"'),
    ('Text(mood.rawEmoji)\n                            .font(.largeTitle)',
     'MoodIconView(mood: mood, size: 44)'),
    ('Text(mood.rawEmoji)\n                        .font(.title2)',
     'MoodIconView(mood: mood, size: 32)'),
]
for old, new in pairs:
    if old in s:
        s = s.replace(old, new)
    else:
        print(f"UWAGA: brak {old[:40]}")

p.write_text(s)
print("OK: ContentView.swift")
PY

echo "Zbuduj (Cmd + B) i sprawdz nastroj."
