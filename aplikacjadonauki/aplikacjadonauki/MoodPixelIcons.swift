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
