import SwiftUI

// MARK: - Sprity HD 32x32
// Podwojona rozdzielczosc wzgledem siatki 16x16: kazdy piksel to blok 2x2.
// Kazde wypelnienie ma obrys (k), jasna gorna krawedz (h) i cien dolnej (l).
enum PixelSpritesHD {
    static let body: [String] = [
        "................................",
        "................................",
        "................................",
        "........kkkkkkkkkkkkkkkk........",
        ".......khhhhhhhhhhhhhhhhk.......",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        ".......ksssseesssseessssk.......",
        ".......ksssseesssseessssk.......",
        ".......kssssssssssssssssk.......",
        ".......ksssssppssppsssssk.......",
        ".......ksssssppssppsssssk.......",
        ".......kssssssssssssssssk.......",
        ".......ksssssmmmssmmmsssk.......",
        ".......ksssssmmmssmmmsssk.......",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        "........kssssssssssssssk........",
        "........kssssssssssssssk........",
        ".......kssssssssssssssssk.......",
        ".......kssssssssssssssssk.......",
        "......kssssssssssssssssssk......",
        "......kssssssssssssssssssk......",
        "......kssskksssssssskksssk......",
        "......kkkkkksssssssskkkkkk......",
        "........kssssssssssssssk........",
        "........kssskssssskssssk........",
        "........ksssssskkssssssk........",
        ".......ksssssskkkkssssssk.......",
    ]

    static let hair: [String] = [
        "................................",
        "................................",
        ".......kkkkkkkkkkkkkkkk........",
        "......khhhhhhhhhhhhhhhhk.......",
        "......khhhhhhhhhhhhhhhhk.......",
        "......khhhhhhhhhhhhhhhhk.......",
        "......khhhhhhhhhhhhhhhhk.......",
        "........khhhh....khhhh..........",
        "........khhhh....khhhh..........",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
    ]

    static let robe: [String] = [
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        ".......kkkk......kkkk...........",
        ".......khhrk....khhrk...........",
        "......krrrrrrkkrrrrrrk..........",
        "......krrrrrrrrrrrrrrk..........",
        "......krrrrrryyrrrrrrk..........",
        "......krrrrrryyrrrrrrk..........",
        "......krrrrrrrrrrrrrrk..........",
        "......krrrrrrrrrrrrrrk..........",
        "......kRRRRRRRRRRRRRRk..........",
        ".......klllllllllllllk..........",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
    ]

    static let cape: [String] = [
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "................................",
        "..........kkkkkkkkkk............",
        ".........khhhhhhhhhhk...........",
        "........kcccccccccccck..........",
        ".......kcccccccccccccck.........",
        "......kcccccccccccccccck........",
        "......kcccccccccccccccck........",
        "......kcccccccccccccccck........",
        "......kcccccccccccccccck........",
        ".....kcccccccccccccccccck.......",
        ".....kcccccccccccccccccck.......",
        ".....kcccccccccccccccccck.......",
        "....kcccccccccccccccccccck......",
        "....kCCCCCCCCCCCCCCCCCCCCk......",
        "....kllllllllllllllllllllk......",
        "................................",
        "................................",
    ]
}

// MARK: - Kolory nazwane
private func hdColor(_ name: String) -> Color {
    switch name {
    case "white":  return Color(red: 0.96, green: 0.96, blue: 0.97)
    case "black":  return Color(red: 0.17, green: 0.17, blue: 0.21)
    case "brown":  return Color(red: 0.40, green: 0.26, blue: 0.14)
    case "blond":  return Color(red: 0.95, green: 0.80, blue: 0.40)
    case "ginger": return Color(red: 0.82, green: 0.38, blue: 0.14)
    case "silver": return Color(red: 0.78, green: 0.80, blue: 0.86)
    case "neonPink": return Color(red: 0.96, green: 0.45, blue: 0.70)
    case "violet": return Color(red: 0.60, green: 0.38, blue: 0.85)
    case "aqua":   return Color(red: 0.20, green: 0.72, blue: 0.72)
    case "crimson": return Color(red: 0.78, green: 0.14, blue: 0.20)
    case "tan":    return Color(red: 0.93, green: 0.74, blue: 0.52)
    case "green":  return Color(red: 0.55, green: 0.78, blue: 0.45)
    case "blue":   return Color(red: 0.62, green: 0.78, blue: 0.95)
    default:       return Color(red: 0.40, green: 0.26, blue: 0.14)
    }
}

// MARK: - Renderer HD
struct PixelAvatarHD: View {
    var skin: Color = Color(red: 0.93, green: 0.74, blue: 0.52)
    var hair: Color = Color(red: 0.40, green: 0.26, blue: 0.14)
    var outfit: Color = Color(red: 0.30, green: 0.45, blue: 0.85)
    var accent: Color = Color(red: 0.95, green: 0.80, blue: 0.40)
    var hasCape: Bool = false
    var size: CGFloat = 128

    /// Zgodność z dotychczasowym API, żeby podmiana awatara była zmianą jednej nazwy.
    init(equipped: [AvatarLayer: AvatarItem] = [:],
         size: CGFloat = 96,
         animated: Bool = true,
         mood: AvatarMood = .normal,
         time: Double? = nil,
         hasCape: Bool? = nil) {
        self.size = size
        self.skin = hdColor(equipped[.body]?.colorName ?? "tan")
        self.hair = hdColor(equipped[.hair]?.colorName ?? "brown")
        self.outfit = hdColor(equipped[.outfit]?.colorName ?? "blue")
        self.accent = hdColor(equipped[.weapon]?.colorName ?? "blond")
        self.hasCape = hasCape ?? HeroCapeState.shared.owned
    }

    init(skin: Color, hair: Color, outfit: Color, accent: Color,
         hasCape: Bool = false, size: CGFloat = 128) {
        self.skin = skin
        self.hair = hair
        self.outfit = outfit
        self.accent = accent
        self.hasCape = hasCape
        self.size = size
    }

    private var outline: Color { Color(red: 0.10, green: 0.09, blue: 0.13) }

    private func shade(_ c: Color, _ f: CGFloat) -> Color {
        let ui = UIColor(c)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return Color(red: Double(min(max(r * f, 0), 1)),
                     green: Double(min(max(g * f, 0), 1)),
                     blue: Double(min(max(b * f, 0), 1)))
    }

    var body: some View {
        Canvas { ctx, canvas in
            let cols = 32
            let unit = max(1, floor(min(canvas.width, canvas.height) / CGFloat(cols + 1)))
            let board = unit * CGFloat(cols)
            let origin = CGPoint(x: (canvas.width - board) / 2,
                                 y: (canvas.height - board) / 2)

            func draw(_ rows: [String], _ palette: [Character: Color]) {
                for (r, row) in rows.enumerated() {
                    for (c, ch) in row.enumerated() {
                        guard ch != ".", let color = palette[ch] else { continue }
                        let rect = CGRect(x: origin.x + CGFloat(c) * unit,
                                          y: origin.y + CGFloat(r) * unit,
                                          width: unit, height: unit)
                        ctx.fill(Path(rect), with: .color(color))
                    }
                }
            }

            if hasCape {
                draw(PixelSpritesHD.cape, [
                    "c": shade(outfit, 0.85), "C": shade(outfit, 0.6),
                    "h": shade(outfit, 1.05), "l": shade(outfit, 0.7),
                    "k": outline,
                ])
            }

            draw(PixelSpritesHD.body, [
                "s": skin,
                "h": shade(skin, 1.12),
                "l": shade(skin, 0.82),
                "k": outline,
                "e": Color(red: 0.12, green: 0.10, blue: 0.15),
                "p": Color(red: 0.97, green: 0.66, blue: 0.66),
                "m": shade(skin, 0.55),
            ])

            draw(PixelSpritesHD.robe, [
                "r": outfit, "y": accent,
                "R": shade(outfit, 0.72),
                "h": shade(outfit, 1.15), "l": shade(outfit, 0.78),
                "k": outline,
            ])

            draw(PixelSpritesHD.hair, [
                "h": hair, "H": shade(hair, 1.18),
                "l": shade(hair, 0.8),
                "k": shade(hair, 0.45),
            ])
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Awatar bohatera")
    }
}

#if DEBUG
struct PixelAvatarHDRow: View {
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                PixelAvatarHD(size: 96)
                PixelAvatarHD(skin: Color(red: 0.58, green: 0.38, blue: 0.24), size: 96)
                PixelAvatarHD(skin: Color(red: 0.55, green: 0.78, blue: 0.45),
                              hair: Color(red: 0.20, green: 0.20, blue: 0.25),
                              outfit: Color(red: 0.45, green: 0.25, blue: 0.55),
                              size: 96)
                PixelAvatarHD(skin: Color(red: 0.62, green: 0.78, blue: 0.95),
                              hair: Color(red: 0.95, green: 0.80, blue: 0.40),
                              outfit: Color(red: 0.20, green: 0.60, blue: 0.65),
                              accent: Color(red: 0.95, green: 0.95, blue: 0.95),
                              hasCape: true, size: 96)
            }
            .padding(.horizontal)
        }
    }
}
#endif
