import SwiftUI

// MARK: - Awatar HD: pikselowa postac rysowana proceduralnie (siatka 32x32)

struct PixelAvatarHD: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 96
    var animated: Bool = true
    var mood: AvatarMood = .normal
    var time: Double? = nil
    var gender: PlayerGender? = nil
    @AppStorage("avatarGender") private var storedGenderRaw: String = PlayerGender.female.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var effectiveGender: PlayerGender {
        gender ?? PlayerGender(rawValue: storedGenderRaw) ?? .female
    }

    var body: some View {
        if let time {
            render(t: time, animate: true)
        } else if animated && !reduceMotion {
            TimelineView(.animation(minimumInterval: 0.2)) { timeline in
                render(t: timeline.date.timeIntervalSinceReferenceDate, animate: true)
            }
        } else {
            render(t: 0, animate: false)
        }
    }

    private func named(_ key: String) -> Color {
        switch key {
        case "white": return Color(red: 0.96, green: 0.96, blue: 0.97)
        case "black": return Color(red: 0.22, green: 0.22, blue: 0.26)
        case "brown": return Color(red: 0.40, green: 0.26, blue: 0.14)
        case "blond": return Color(red: 0.93, green: 0.78, blue: 0.42)
        case "ginger": return Color(red: 0.82, green: 0.38, blue: 0.14)
        case "silver": return Color(red: 0.78, green: 0.80, blue: 0.86)
        case "neonPink": return Color(red: 0.96, green: 0.45, blue: 0.70)
        case "violet": return Color(red: 0.60, green: 0.38, blue: 0.85)
        case "aqua": return Color(red: 0.20, green: 0.72, blue: 0.72)
        case "crimson": return Color(red: 0.78, green: 0.14, blue: 0.20)
        case "tan": return Color(red: 0.93, green: 0.74, blue: 0.52)
        default: return Color.appColor(named: key)
        }
    }

    private var skinColor: Color {
        switch equipped[.body]?.colorName {
        case "tan": return Color(red: 0.93, green: 0.74, blue: 0.52)
        case "brown": return Color(red: 0.58, green: 0.38, blue: 0.24)
        case "black": return Color(red: 0.36, green: 0.23, blue: 0.15)
        case "green": return Color(red: 0.55, green: 0.78, blue: 0.45)
        case "blue": return Color(red: 0.62, green: 0.78, blue: 0.95)
        default: return Color(red: 0.99, green: 0.83, blue: 0.70)
        }
    }

    private func render(t: Double, animate: Bool) -> some View {
        let female = effectiveGender == .female
        let skin = skinColor
        let hairColor = equipped[.hair].map { named($0.colorName) } ?? Color(red: 0.40, green: 0.26, blue: 0.14)
        let shirtItem = equipped[.shirt]
        let shirtColor = shirtItem.map { named($0.colorName) } ?? Color(red: 0.78, green: 0.14, blue: 0.20)
        let pantsColor = equipped[.pants].map { named($0.colorName) } ?? Color(red: 0.20, green: 0.30, blue: 0.65)
        let shoesColor = equipped[.shoes].map { named($0.colorName) } ?? Color(red: 0.35, green: 0.22, blue: 0.12)
        let isArmor = shirtItem?.name.contains("Zbroja") ?? false
        let isRobe = (shirtItem?.name.contains("Płaszcz") ?? false) || (shirtItem?.name.contains("Plaszcz") ?? false)
        let bob = (animate && mood == .normal) ? (Int(t * 2.0) % 2) : 0
        let eye = Color(red: 0.12, green: 0.10, blue: 0.15)
        let mouthC = Color(red: 0.62, green: 0.24, blue: 0.24)
        let blush = Color(red: 0.98, green: 0.62, blue: 0.62)

        let N = 32
        var g = [[Character]](repeating: [Character](repeating: ".", count: N), count: N)
        func rect(_ r0: Int, _ r1: Int, _ c0: Int, _ c1: Int, _ ch: Character) {
            guard r0 <= r1, c0 <= c1 else { return }
            for r in r0...r1 where r >= 0 && r < N {
                for c in c0...c1 where c >= 0 && c < N { g[r][c] = ch }
            }
        }
        func ell(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ ch: Character) {
            for r in 0..<N {
                for c in 0..<N {
                    let dx = (Double(c) + 0.5 - cx) / rx
                    let dy = (Double(r) + 0.5 - cy) / ry
                    if dx * dx + dy * dy <= 1.0 { g[r][c] = ch }
                }
            }
        }

        let b = bob
        rect(22 + b, 27 + b, 12, 14, "s")
        rect(22 + b, 27 + b, 17, 19, "s")
        rect(16 + b, 21 + b, 8, 10, "s")
        rect(16 + b, 21 + b, 21, 23, "s")
        rect(15 + b, 21 + b, 11, 20, "s")
        rect(13 + b, 14 + b, 14, 17, "s")
        ell(15.5, 7.5 + Double(b), 6.0, 6.0, "s")
        rect(22 + b, 22 + b, 11, 20, "p")
        rect(23 + b, 27 + b, 12, 14, "p")
        rect(23 + b, 27 + b, 17, 19, "p")
        rect(28 + b, 29 + b, 11, 15, "o")
        rect(28 + b, 29 + b, 16, 20, "o")
        rect(15 + b, 21 + b, 11, 20, "r")
        rect(16 + b, 20 + b, 8, 10, "r")
        rect(16 + b, 20 + b, 21, 23, "r")
        rect(15 + b, 15 + b, 14, 17, "y")
        if isArmor {
            rect(18 + b, 19 + b, 13, 18, "y")
            rect(21 + b, 21 + b, 12, 19, "g")
        }
        if isRobe {
            rect(22 + b, 24 + b, 11, 20, "r")
        }
        ell(15.5, 3.3 + Double(b), 6.2, 3.0, "h")
        rect(2 + b, 4 + b, 9, 10, "h")
        rect(2 + b, 4 + b, 21, 22, "h")
        if female {
            rect(5 + b, 10 + b, 9, 10, "h")
            rect(5 + b, 10 + b, 21, 22, "h")
        }
        if mood == .happy {
            rect(6 + b, 6 + b, 11, 13, "e")
            rect(6 + b, 6 + b, 18, 20, "e")
            rect(10 + b, 10 + b, 13, 18, "m")
            rect(11 + b, 11 + b, 14, 17, "m")
        } else if mood == .sad {
            rect(6 + b, 7 + b, 11, 13, "e")
            rect(6 + b, 7 + b, 18, 20, "e")
            rect(10 + b, 10 + b, 14, 17, "m")
            rect(11 + b, 11 + b, 13, 13, "m")
            rect(11 + b, 11 + b, 18, 18, "m")
        } else if animate && t.truncatingRemainder(dividingBy: 3.4) < 0.18 {
            rect(7 + b, 7 + b, 11, 13, "e")
            rect(7 + b, 7 + b, 18, 20, "e")
            rect(10 + b, 10 + b, 14, 17, "m")
        } else {
            rect(6 + b, 7 + b, 11, 13, "e")
            rect(6 + b, 7 + b, 18, 20, "e")
            rect(10 + b, 10 + b, 14, 17, "m")
        }
        g[min(31, max(0, 8 + b))][15] = "z"
        g[min(31, max(0, 8 + b))][16] = "z"
        if mood != .sad {
            g[min(31, max(0, 9 + b))][10] = "c"
            g[min(31, max(0, 9 + b))][21] = "c"
        }

        func color(_ ch: Character) -> Color? {
            switch ch {
            case "s": return skin
            case "e": return eye
            case "z": return Color(red: 0.82, green: 0.62, blue: 0.45)
            case "m": return mouthC
            case "c": return blush
            case "h": return hairColor
            case "r": return shirtColor
            case "y": return Color(red: 0.99, green: 0.80, blue: 0.20)
            case "p": return pantsColor
            case "o": return shoesColor
            case "g": return shirtColor
            default: return nil
            }
        }

        return Canvas { ctx, sz in
            let cell = min(sz.width, sz.height) / CGFloat(N)
            let ox = (sz.width - cell * CGFloat(N)) / 2
            let oy = (sz.height - cell * CGFloat(N)) / 2
            for r in 0..<N {
                for c in 0..<N {
                    guard let col = color(g[r][c]) else { continue }
                    let rect = CGRect(x: ox + CGFloat(c) * cell, y: oy + CGFloat(r) * cell, width: cell, height: cell)
                    ctx.fill(Path(rect), with: .color(col))
                }
            }
        }
        .frame(width: size, height: size)
    }
}
