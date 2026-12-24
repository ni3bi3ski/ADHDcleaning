import SwiftUI

// MARK: - Pixel-art ikony w stylu Kenney
enum PixelGlyph {
    case broom, shield, sword, amulet, coin, gift, chest, flame, bolt, heart, bag, tomato, target, smile, sparkle
    case brain, hand, eye, skull, frown, neutral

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
        case .brain:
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
        case "broom": return .broom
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
        case "\u{1F9D9}", "\u{1F9DD}", "\u{1F9DC}", "\u{271D}\u{FE0F}", "\u{271D}": return .sparkle
        case "\u{1F9D1}", "\u{26CF}\u{FE0F}", "\u{26CF}", "\u{1FA93}": return .smile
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
        case "brain": return .brain
        case "🧠": return .brain
        case "hand": return .hand
        case "✋": return .hand
        case "eye": return .eye
        case "👁️", "👁": return .eye
        case "skull": return .skull
        case "💀": return .skull
        case "frown": return .frown
        case "😕": return .frown
        case "neutral": return .neutral
        case "😐": return .neutral
        case "happy", "cry": return .smile
        case "😄", "😭": return .smile
        default: return nil
        }
    }
}

// MARK: - Widok ikony
struct PixelGlyphIconView: View {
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


// MARK: - Ikona: pixel-art z fallbackiem na emoji
struct PixelOrEmojiView: View {
    let emoji: String
    var size: CGFloat = 32

    var body: some View {
        if PixelGlyphMap.glyph(for: emoji) != nil {
            PixelGlyphIconView(emoji: emoji, size: size)
        } else {
            Text(emoji)
                .font(.system(size: size * 0.8))
        }
    }
}
