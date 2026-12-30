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
    @Environment(\.displayScale) private var displayScale
    @Environment(\.avatarRace) private var race
    @ObservedObject private var cape = HeroCapeState.shared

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

    private func shade(_ color: Color, _ f: CGFloat) -> Color {
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return Color(red: Double(min(max(r * f, 0), 1)),
                     green: Double(min(max(g * f, 0), 1)),
                     blue: Double(min(max(b * f, 0), 1)))
    }

    private func render(t: Double, animate: Bool) -> some View {
        let female = effectiveGender == .female
        let skin = skinColor
        let hairColor = equipped[.hair].map { named($0.colorName) } ?? Color(red: 0.40, green: 0.26, blue: 0.14)
        let shirtItem = equipped[.shirt]
        let shirtColor = shirtItem.map { named($0.colorName) } ?? Color(red: 0.78, green: 0.14, blue: 0.20)
        let pantsColor = equipped[.pants].map { named($0.colorName) } ?? Color(red: 0.20, green: 0.30, blue: 0.65)
        let shoesColor = equipped[.shoes].map { named($0.colorName) } ?? Color(red: 0.35, green: 0.22, blue: 0.12)
        let shirtName = shirtItem?.name ?? ""
        let isArmor = shirtName.contains("Zbroja")
        let isRobe = shirtName.contains("Płaszcz") || shirtName.contains("Plaszcz")
        let hn = equipped[.hair]?.name ?? ""
        let bald = hn.contains("Łysy")
        let extras: [AvatarItem] = equipped.filter {
            $0.key != .body && $0.key != .hair && $0.key != .shirt && $0.key != .pants && $0.key != .shoes
        }.map { $0.value }
        func has(_ stems: [String]) -> AvatarItem? {
            extras.first { item in
                let n = item.name.lowercased()
                return stems.contains { n.contains($0) }
            }
        }
        let bob = (animate && mood == .normal) ? (Int(t * 2.0) % 2) : 0
        let b = bob

        let N = 32
        var g = [[Character]](repeating: [Character](repeating: ".", count: N), count: N)
        func put(_ r: Int, _ c: Int, _ ch: Character) {
            if r >= 0 && r < N && c >= 0 && c < N { g[r][c] = ch }
        }
        func rect(_ r0: Int, _ r1: Int, _ c0: Int, _ c1: Int, _ ch: Character) {
            guard r0 <= r1, c0 <= c1 else { return }
            for r in r0...r1 { for c in c0...c1 { put(r, c, ch) } }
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

        // 1. Warstwa tylna: peleryna i objetosc wlosow
        if cape.owned {
            rect(15 + b, 29, 8, 23, "C")
            rect(29, 29, 8, 23, "Q")
        }
        let shortStyle = hn.isEmpty || hn.contains("Krótkie")
        if !bald {
            if hn.contains("Długie") {
                rect(5 + b, 19 + b, 8, 23, "h")
            } else if hn.contains("Bob") {
                rect(5 + b, 12 + b, 8, 23, "h")
            } else if hn.contains("Afro") {
                ell(15.5, 7.0 + Double(b), 10.0, 8.5, "h")
            } else if hn.contains("Loki") {
                ell(15.5, 8.0 + Double(b), 8.6, 8.0, "h")
                rect(12 + b, 16 + b, 7, 9, "h")
                rect(12 + b, 16 + b, 22, 24, "h")
            } else if hn.contains("Kucyk") {
                rect(5 + b, 7 + b, 22, 24, "h")
                rect(8 + b, 14 + b, 23, 25, "h")
            } else if hn.contains("Warkocz") {
                rect(6 + b, 12 + b, 22, 24, "h")
                for r in 13...20 { rect(r + b, r + b, 23, 24, r % 2 == 0 ? "H" : "D") }
            } else if female && shortStyle {
                rect(6 + b, 11 + b, 8, 9, "h")
                rect(6 + b, 11 + b, 22, 23, "h")
            }
        }

        // 2. Cialo
        let tl = female ? 11 : 10
        let tr = female ? 20 : 21
        rect(24 + b, 27 + b, 11, 14, "p")
        rect(24 + b, 27 + b, 17, 20, "p")
        rect(24 + b, 25 + b, 11, 20, "p")
        rect(24 + b, 24 + b, 11, 20, "P")
        rect(26 + b, 27 + b, 14, 14, "P")
        rect(26 + b, 27 + b, 17, 17, "P")
        rect(28 + b, 29 + b, 10, 14, "o")
        rect(28 + b, 29 + b, 17, 21, "o")
        rect(14 + b, 16 + b, 14, 17, "s")
        rect(15 + b, 15 + b, 14, 17, "S")
        rect(16 + b, 23 + b, tl, tr, "r")
        rect(16 + b, 21 + b, tl - 3, tl - 1, "r")
        rect(16 + b, 21 + b, tr + 1, tr + 3, "r")
        rect(22 + b, 23 + b, tl - 3, tl - 1, "s")
        rect(22 + b, 23 + b, tr + 1, tr + 3, "s")
        rect(23 + b, 23 + b, tl, tr, "R")
        rect(21 + b, 21 + b, tl - 3, tl - 1, "R")
        rect(21 + b, 21 + b, tr + 1, tr + 3, "R")
        rect(16 + b, 16 + b, 14, 17, "S")
        if isArmor {
            rect(17 + b, 20 + b, tl + 1, tr - 1, "g")
            rect(18 + b, 19 + b, 14, 17, "y")
            rect(16 + b, 17 + b, tl - 3, tl - 1, "g")
            rect(16 + b, 17 + b, tr + 1, tr + 3, "g")
            rect(21 + b, 21 + b, tl, tr, "G")
        }
        if isRobe {
            rect(24 + b, 27 + b, tl, tr, "r")
            rect(27 + b, 27 + b, tl, tr, "R")
            rect(16 + b, 16 + b, 14, 17, "S")
        }
        ell(15.5, 8.5 + Double(b), 6.5, 6.5, "s")
        put(9 + b, 8, "s"); put(10 + b, 8, "s")
        put(9 + b, 23, "s"); put(10 + b, 23, "s")
        rect(14 + b, 14 + b, 12, 19, "S")

        // 3. Wlosy z przodu
        func cap() {
            rect(2 + b, 2 + b, 12, 19, "h")
            rect(3 + b, 3 + b, 10, 21, "h")
            rect(4 + b, 5 + b, 9, 22, "h")
            rect(6 + b, 7 + b, 9, 10, "h")
            rect(6 + b, 7 + b, 21, 22, "h")
            rect(6 + b, 6 + b, 12, 14, "h")
            rect(3 + b, 3 + b, 12, 15, "H")
        }
        if !bald {
            if hn.contains("Irokez") {
                rect(0 + b, 6 + b, 14, 17, "h")
                rect(1 + b, 3 + b, 14, 15, "H")
            } else {
                cap()
                if hn.contains("Kolczaste") {
                    for c in stride(from: 10, through: 21, by: 3) { rect(0 + b, 2 + b, c, c, "h") }
                }
                if hn.contains("Kok") {
                    rect(0 + b, 1 + b, 13, 18, "h")
                    rect(0 + b, 0 + b, 14, 15, "H")
                }
            }
        }

        // 4. Twarz
        if has(["okular"]) != nil {
            rect(8 + b, 11 + b, 11, 14, "k")
            rect(8 + b, 11 + b, 17, 20, "k")
            rect(9 + b, 10 + b, 12, 13, "l")
            rect(9 + b, 10 + b, 18, 19, "l")
            rect(9 + b, 9 + b, 15, 16, "k")
        }
        if mood == .happy {
            put(10 + b, 12, "e"); put(9 + b, 13, "e")
            put(9 + b, 18, "e"); put(10 + b, 19, "e")
            rect(12 + b, 12 + b, 14, 17, "m")
            rect(13 + b, 13 + b, 15, 16, "m")
        } else if mood == .sad {
            rect(9 + b, 10 + b, 12, 13, "e")
            rect(9 + b, 10 + b, 18, 19, "e")
            rect(12 + b, 12 + b, 15, 16, "m")
            put(13 + b, 14, "m"); put(13 + b, 17, "m")
            put(11 + b, 12, "t")
        } else if animate && t.truncatingRemainder(dividingBy: 3.4) < 0.18 {
            rect(10 + b, 10 + b, 12, 13, "e")
            rect(10 + b, 10 + b, 18, 19, "e")
            rect(12 + b, 12 + b, 15, 16, "m")
        } else {
            rect(9 + b, 10 + b, 12, 13, "e")
            rect(9 + b, 10 + b, 18, 19, "e")
            put(9 + b, 12, "w"); put(9 + b, 18, "w")
            rect(12 + b, 12 + b, 15, 16, "m")
        }
        if female {
            put(8 + b, 11, "e"); put(8 + b, 20, "e")
        }
        if mood != .sad {
            rect(11 + b, 11 + b, 10, 11, "c")
            rect(11 + b, 11 + b, 20, 21, "c")
        }

        // 5. Cechy rasy
        switch race {
        case .some(.elf):
            put(6 + b, 7, "s"); put(7 + b, 7, "s"); put(7 + b, 8, "s")
            put(8 + b, 8, "s"); put(9 + b, 8, "s"); put(10 + b, 8, "s")
            put(6 + b, 24, "s"); put(7 + b, 24, "s"); put(7 + b, 23, "s")
            put(8 + b, 23, "s"); put(9 + b, 23, "s"); put(10 + b, 23, "s")
        case .some(.dwarf):
            rect(11 + b, 11 + b, 12, 14, "h")
            rect(11 + b, 11 + b, 17, 19, "h")
            rect(13 + b, 15 + b, 10, 21, "h")
            rect(16 + b, 17 + b, 12, 19, "h")
            rect(18 + b, 18 + b, 14, 17, "h")
            rect(13 + b, 13 + b, 11, 20, "H")
        case .some(.orc):
            rect(8 + b, 8 + b, 11, 14, "d")
            rect(8 + b, 8 + b, 17, 20, "d")
            put(12 + b, 13, "w"); put(12 + b, 18, "w")
            put(11 + b, 13, "w"); put(11 + b, 18, "w")
        case .some(.triton):
            rect(5 + b, 9 + b, 6, 7, "f")
            rect(5 + b, 9 + b, 24, 25, "f")
            put(4 + b, 6, "f"); put(4 + b, 25, "f")
            rect(12 + b, 13 + b, 10, 10, "S")
            rect(12 + b, 13 + b, 21, 21, "S")
        default:
            break
        }

        // 6. Nakrycia glowy
        let hatColor: Color
        if let item = has(["czapk", "kapelusz", "mag", "hełm", "helm"]) {
            hatColor = named(item.colorName)
        } else {
            hatColor = Color(red: 0.20, green: 0.40, blue: 0.80)
        }
        if has(["mikoł", "mikol"]) != nil {
            rect(1 + b, 4 + b, 10, 21, "q")
            rect(2 + b, 3 + b, 22, 23, "w")
            rect(5 + b, 5 + b, 9, 22, "w")
        } else if has(["koron"]) != nil {
            rect(2 + b, 3 + b, 10, 21, "y")
            for c in stride(from: 10, through: 21, by: 3) { rect(0 + b, 1 + b, c, c, "y") }
            put(2 + b, 15, "m"); put(2 + b, 16, "m")
        } else if has(["hełm", "helm"]) != nil {
            rect(1 + b, 6 + b, 9, 22, "g")
            rect(7 + b, 8 + b, 9, 10, "g")
            rect(7 + b, 8 + b, 21, 22, "g")
            rect(6 + b, 6 + b, 11, 20, "G")
            rect(0 + b, 1 + b, 15, 16, "m")
        } else if has(["kapelusz", "mag"]) != nil {
            rect(4 + b, 4 + b, 10, 21, "a")
            rect(2 + b, 3 + b, 12, 19, "a")
            rect(0 + b, 1 + b, 14, 17, "a")
            rect(5 + b, 5 + b, 7, 24, "A")
            rect(4 + b, 4 + b, 10, 21, "y")
        } else if has(["czapk"]) != nil {
            rect(1 + b, 4 + b, 10, 21, "a")
            rect(5 + b, 5 + b, 9, 22, "A")
            rect(1 + b, 1 + b, 12, 19, "A")
        }

        // 7. Przedmioty w dloni
        let wx = tr + 4
        if has(["miecz"]) != nil {
            rect(7 + b, 19 + b, wx, wx, "w")
            rect(20 + b, 20 + b, wx - 1, wx + 1, "y")
            rect(21 + b, 23 + b, wx, wx, "b")
        } else if has(["różdż", "rozdz", "laska", "berło"]) != nil {
            rect(13 + b, 23 + b, wx, wx, "b")
            rect(10 + b, 12 + b, wx, wx, "y")
            rect(11 + b, 11 + b, wx - 1, wx + 1, "y")
        } else if has(["puchar"]) != nil {
            rect(18 + b, 21 + b, wx - 1, wx + 1, "y")
            rect(22 + b, 22 + b, wx, wx, "y")
            rect(23 + b, 23 + b, wx - 1, wx + 1, "y")
        }

        // 8. Kontur
        var outlined = g
        for r in 0..<N {
            for c in 0..<N where g[r][c] == "." {
                for (dr, dc) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                    let rr = r + dr, cc = c + dc
                    if rr >= 0 && rr < N && cc >= 0 && cc < N && g[rr][cc] != "." {
                        outlined[r][c] = "k"
                        break
                    }
                }
            }
        }
        let grid = outlined

        let eye = Color(red: 0.12, green: 0.10, blue: 0.15)
        let metal = Color(red: 0.62, green: 0.65, blue: 0.72)
        let capeColor = Color(red: 0.78, green: 0.14, blue: 0.20)
        func color(_ ch: Character) -> Color? {
            switch ch {
            case "s": return skin
            case "S": return shade(skin, 0.85)
            case "f": return shade(skin, 0.8)
            case "d": return shade(skin, 0.55)
            case "e": return eye
            case "w": return Color(red: 0.97, green: 0.96, blue: 0.90)
            case "m": return Color(red: 0.62, green: 0.24, blue: 0.24)
            case "c": return Color(red: 0.98, green: 0.62, blue: 0.62)
            case "t": return Color(red: 0.45, green: 0.70, blue: 0.98)
            case "h": return hairColor
            case "H": return shade(hairColor, 1.3)
            case "D": return shade(hairColor, 0.75)
            case "r": return shirtColor
            case "R": return shade(shirtColor, 0.75)
            case "p": return pantsColor
            case "P": return shade(pantsColor, 0.75)
            case "o": return shoesColor
            case "y": return Color(red: 0.99, green: 0.80, blue: 0.20)
            case "g": return metal
            case "G": return shade(metal, 0.65)
            case "a": return hatColor
            case "A": return shade(hatColor, 0.75)
            case "q": return Color(red: 0.85, green: 0.12, blue: 0.15)
            case "b": return Color(red: 0.45, green: 0.30, blue: 0.16)
            case "l": return Color(red: 0.70, green: 0.88, blue: 0.98)
            case "C": return capeColor
            case "Q": return shade(capeColor, 0.7)
            case "k": return Color(red: 0.12, green: 0.10, blue: 0.16)
            default: return nil
            }
        }

        let scale = max(displayScale, 1)
        return Canvas { ctx, sz in
            let px = max(1, floor(min(sz.width, sz.height) * scale / CGFloat(N)))
            let cell = px / scale
            let ox = ((sz.width - cell * CGFloat(N)) / 2 * scale).rounded() / scale
            let oy = ((sz.height - cell * CGFloat(N)) / 2 * scale).rounded() / scale
            for r in 0..<N {
                for c in 0..<N {
                    guard let col = color(grid[r][c]) else { continue }
                    let cellRect = CGRect(x: ox + CGFloat(c) * cell, y: oy + CGFloat(r) * cell, width: cell, height: cell)
                    ctx.fill(Path(cellRect), with: .color(col), style: FillStyle(antialiased: false))
                }
            }
        }
        .frame(width: size, height: size)
    }
}
