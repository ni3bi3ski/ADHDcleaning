#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/AvatarPixelSprites.swift" <<'SWIFT'
import SwiftUI

private func pc(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

enum AvatarSprites {
    struct Sprite {
        let rows: [String]
        let palette: [Character: Color]
    }

    static func sprite(for emoji: String) -> Sprite? {
        switch emoji {
        case "\u{1F431}": return cat
        case "\u{1F436}": return dog
        case "\u{1F98A}": return fox
        case "\u{1F43A}": return wolf
        case "\u{1F981}": return lion
        case "\u{1F42F}": return tiger
        case "\u{1F9B8}": return hero
        case "\u{1F9B9}": return villain
        case "\u{1F9D9}": return mage
        case "\u{1F9DD}": return elf
        case "\u{1F9DB}": return vampire
        case "\u{1F916}": return robot
        default: return nil
        }
    }

    static let cat = Sprite(rows: [
        ".c....c.",
        ".cc..cc.",
        ".cccccc.",
        "cc.cc.cc",
        "cccccccc",
        "cccwwccc",
        ".cccccc.",
        "..c..c..",
    ], palette: ["c": pc(0.95, 0.60, 0.25), "w": pc(1.0, 0.95, 0.85)])

    static let dog = Sprite(rows: [
        ".dd..dd.",
        ".dddddd.",
        "d.dddd.d",
        "dddddddd",
        "dd.dd.dd",
        "dddmmddd",
        ".dddddd.",
        "..d..d..",
    ], palette: ["d": pc(0.62, 0.44, 0.26), "m": pc(0.30, 0.20, 0.14)])

    static let fox = Sprite(rows: [
        ".f....f.",
        ".ff..ff.",
        ".ffffff.",
        "ff.ff.ff",
        "fffwwfff",
        ".ffffff.",
        "..ffff..",
        "..f..f..",
    ], palette: ["f": pc(0.93, 0.45, 0.15), "w": pc(1.0, 0.96, 0.90)])

    static let wolf = Sprite(rows: [
        ".w....w.",
        ".ww..ww.",
        ".wwwwww.",
        "ww.ww.ww",
        "wwwwwwww",
        ".wwmmww.",
        "..wwww..",
        "..w..w..",
    ], palette: ["w": pc(0.55, 0.58, 0.64), "m": pc(0.26, 0.28, 0.34)])

    static let lion = Sprite(rows: [
        "..llll..",
        ".llllll.",
        "llmmmmll",
        "lmmmmmml",
        "lmmememl",
        "lmmmmmml",
        ".llmmll.",
        "..l..l..",
    ], palette: ["l": pc(0.85, 0.55, 0.15), "m": pc(0.98, 0.78, 0.40), "e": pc(0.15, 0.10, 0.08)])

    static let tiger = Sprite(rows: [
        ".t..t...",
        ".tttttt.",
        "tt.tt.tt",
        "tttttttt",
        "t.ttt.tt",
        ".ttwwtt.",
        "..tttt..",
        "..t..t..",
    ], palette: ["t": pc(0.95, 0.55, 0.15), "w": pc(1.0, 0.96, 0.90)])

    static let hero = Sprite(rows: [
        "...hh...",
        "..hhhh..",
        ".hhhhhh.",
        "hwhhhhwh",
        "hhhhhhhh",
        ".cccccc.",
        "cccccccc",
        "cc....cc",
    ], palette: ["h": pc(0.96, 0.72, 0.52), "w": pc(0.20, 0.55, 0.95), "c": pc(0.20, 0.30, 0.80)])

    static let villain = Sprite(rows: [
        "...vv...",
        "..vvvv..",
        ".vvvvvv.",
        "vwvvvvwv",
        "vvvvvvvv",
        ".cccccc.",
        "cccccccc",
        "cc....cc",
    ], palette: ["v": pc(0.72, 0.50, 0.90), "w": pc(0.25, 0.15, 0.35), "c": pc(0.35, 0.15, 0.55)])

    static let mage = Sprite(rows: [
        "...m....",
        "..mmm...",
        ".mmmmm..",
        "mmmmmmm.",
        "..fff...",
        ".ffffff.",
        "..ffff..",
        "..f..f..",
    ], palette: ["m": pc(0.30, 0.35, 0.85), "f": pc(0.96, 0.78, 0.55)])

    static let elf = Sprite(rows: [
        "...e....",
        "..eee...",
        ".eeeee..",
        "eeeeeee.",
        "..fff...",
        ".ffffff.",
        "..ffff..",
        "..f..f..",
    ], palette: ["e": pc(0.25, 0.70, 0.40), "f": pc(0.98, 0.82, 0.60)])

    static let vampire = Sprite(rows: [
        "...v....",
        "..vvv...",
        ".vvvvv..",
        "vvvvvvv.",
        "..ppp...",
        ".pppppp.",
        "..pppp..",
        "..p..p..",
    ], palette: ["v": pc(0.15, 0.12, 0.20), "p": pc(0.94, 0.88, 0.90)])

    static let robot = Sprite(rows: [
        "...a....",
        "..rrrr..",
        ".rrrrrr.",
        "r.cccc.r",
        "rrrrrrrr",
        ".r.rr.r.",
        "..rrrr..",
        "..r..r..",
    ], palette: ["r": pc(0.65, 0.70, 0.78), "c": pc(0.25, 0.95, 0.95), "a": pc(0.90, 0.30, 0.30)])
}

struct AvatarPixelView: View {
    let emoji: String
    var size: CGFloat = 40

    var body: some View {
        if let sprite = AvatarSprites.sprite(for: emoji) {
            PixelGridView(rows: sprite.rows, palette: sprite.palette, size: size)
        } else {
            Text(emoji)
                .font(.system(size: size * 0.8))
        }
    }
}
SWIFT

python3 - "$APP" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1]) / "ProfileView.swift"
s = p.read_text()
old = 'Text(emoji)\n                                .font(.system(size: 40))'
new = 'AvatarPixelView(emoji: emoji, size: 40)'
if old in s:
    s = s.replace(old, new)
    p.write_text(s)
    print("OK: AvatarPicker -> AvatarPixelView")
else:
    print("UWAGA: nie znaleziono Text(emoji) w AvatarPicker")
PY

echo "Zbuduj (Cmd + B) i otworz wybor awatara."
