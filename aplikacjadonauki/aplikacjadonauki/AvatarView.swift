import SwiftUI

// MARK: - Sprity pixel art (siatka 16x16 dla postaci, 12x10 dla petów)
enum PixelSprites {
    static let body: [String] = [
        "................",
        "................",
        "....ssssssss....",
        "....ssssssss....",
        "....ssssssss....",
        "....ssessess....",
        "....spssssps....",
        "....sssmmsss....",
        ".....ssssss.....",
        "....ssssssss....",
        "...ssssssssss...",
        "...ssssssssss...",
        "...s.ssssss.s...",
        ".....ssssss.....",
        ".....ss..ss.....",
        "....sss..sss....",
    ]
    static let bodyHappy: [String] = [
        "................",
        "................",
        "....ssssssss....",
        "....ssssssss....",
        "....ssssssss....",
        "....ssessess....",
        "....spssssps....",
        "....smmmmmms....",
        ".....ssssss.....",
        "....ssssssss....",
        "...ssssssssss...",
        "...ssssssssss...",
        "....ssssssss....",
        ".....ssssss.....",
        ".....ss..ss.....",
        "....sss..sss....",
    ]
    static let bodySad: [String] = [
        "................",
        "................",
        "....ssssssss....",
        "....ssssssss....",
        "....ssssssss....",
        "....ssessess....",
        "....sstsstss....",
        "....sssmmsss....",
        ".....smssms.....",
        "....ssssssss....",
        "...ssssssssss...",
        "...ssssssssss...",
        "...s.ssssss.s...",
        ".....ssssss.....",
        ".....ss..ss.....",
        "....sss..sss....",
    ]
    static let armsUp: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "...a........a...",
        "...a........a...",
        "...aa......aa...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let shirt: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....hhh..hhh....",
        "...hhhhhhhhhh...",
        "...hhhhhhhhhh...",
        "....HHHHHHHH....",
        "................",
        "................",
        "................",
    ]
    static let pants: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".....pppppp.....",
        ".....pp..pp.....",
        "................",
    ]
    static let shoes: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....ooo..ooo....",
    ]
    static let robe: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....rrr..rrr....",
        "...rrrrrrrrrr...",
        "...rrrryrrrrr...",
        "...rrrrrrrrrr...",
        "....rrrrrryr....",
        "....RRRRRRRR....",
        "................",
    ]
    static let armor: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "...gggg..gggg...",
        "...gggggggggg...",
        "...gggyyyyggg...",
        "....GGGGGGGG....",
        "................",
        "................",
        "................",
    ]
    static let hairShort: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "....hhhhhhhh....",
        "....hh....hh....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairSpiky: [String] = [
        "....h..hh..h....",
        "....hhHHhhhh....",
        "....hhhhhhhh....",
        "....hhhhhhhh....",
        "....hh....hh....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairLong: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "....hhhhhhhh....",
        "....hh....hh....",
        "....h......h....",
        "....h......h....",
        "....h......h....",
        "....h......h....",
        "...hh......hh...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairPony: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "....hhhhhhhhh...",
        "....hh....hhhh..",
        ".............hh.",
        ".............hh.",
        "..............h.",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairMohawk: [String] = [
        ".......hh.......",
        ".......HH.......",
        "......hhhh......",
        "......hhhh......",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairBun: [String] = [
        "......hhhh......",
        ".....hhHHhh.....",
        "....hhhhhhhh....",
        "....hhhhhhhh....",
        "....hh....hh....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let cap: [String] = [
        "................",
        ".....cccccc.....",
        "....cccccccc....",
        "....cccccccc....",
        "....BBBBBBBB....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let crown: [String] = [
        "....y..yy..y....",
        "....yyyyyyyy....",
        "....yRyyyyRy....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let mageHat: [String] = [
        ".......pp.......",
        "......pppp......",
        ".....ppyppp.....",
        "...PPPPPPPPPP...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let helmet: [String] = [
        ".......rr.......",
        ".....GGGGGG.....",
        "....gggggggg....",
        "....gggggggg....",
        "....gg....gg....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let glasses: [String] = [
        "................",
        "................",
        "................",
        "................",
        ".....kkkkkk.....",
        ".....k.kk.k.....",
        ".....kkkkkk.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let trophy: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".............yyy",
        ".............yyy",
        "..............y.",
        ".............yyy",
        "................",
        "................",
        "................",
        "................",
    ]
    static let wand: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".............y..",
        "............yyy.",
        ".............y..",
        ".............b..",
        ".............b..",
        ".............b..",
        "................",
        "................",
        "................",
    ]
    static let sword: [String] = [
        "................",
        "................",
        "................",
        "................",
        ".............w..",
        ".............w..",
        ".............w..",
        ".............w..",
        ".............w..",
        ".............w..",
        ".............w..",
        "............yyy.",
        ".............b..",
        ".............y..",
        "................",
        "................",
    ]
    static let petCat: [String] = [
        "........o..o",
        "........oooo",
        "o.......ooen",
        "o.oooooooooo",
        "o.ooooooooo.",
        "oooooooooo..",
        ".ooowwwwoo..",
        ".o.o....o.o.",
        ".d.d....d.d.",
        "............",
    ]
    static let petDog: [String] = [
        "............",
        "........oooo",
        "o.......doen",
        ".ooooooodooo",
        "..oooooooo..",
        "..oooooooo..",
        "..wwwwwwoo..",
        "..o.o..o.o..",
        "..d.d..d.d..",
        "............",
    ]
    static let petOwl: [String] = [
        "..oo....oo..",
        "..oooooooo..",
        "..oweooewo..",
        "..ooonnooo..",
        ".oowwwwwwoo.",
        ".oowwwwwwoo.",
        "..oowwwwoo..",
        "...oooooo...",
        "....y..y....",
        "............",
    ]
    static let petDragon: [String] = [
        "........y..y",
        "...ww...gggg",
        "..wwww..ggeg",
        "g.ggggggggg.",
        "gggggggggg..",
        ".ggyyyyygg..",
        "..gggggggg..",
        "..g.g..g.g..",
        "..d.d..d.d..",
        "............",
    ]
    static let petPhoenix: [String] = [
        "..........yy",
        "rr......rrrr",
        "orr.....rreb",
        "oorrrrrrrrrr",
        ".oorwwwwrrr.",
        "..orrwwwrr..",
        "...orrrrr...",
        ".....y.y....",
        "............",
        "............",
    ]
    static let petBlob: [String] = [
        "............",
        "............",
        "............",
        "...oooooo...",
        "..oooooooo..",
        ".ooeooooeoo.",
        ".oooooooooo.",
        ".oooooooooo.",
        "..oooooooo..",
        "............",
    ]
}

extension PixelSprites {
    static let santaHat: [String] = [
        "...........ww...",
        "....rrrrrrrrww..",
        "...rrrrrrrrrr...",
        "...rrrrrrrrrr...",
        "...wwwwwwwwww...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
}

extension PixelSprites {
    static let cape: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....cccccccc....",
        "...cccccccccc...",
        "..cccccccccccc..",
        "..cccccccccccc..",
        "..cccccccccccc..",
        "..cccccccccccc..",
        ".cccccccccccccc.",
        ".CCCCCCCCCCCCCC.",
    ]
}

enum AvatarMood { case normal, happy, sad }

private func pc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

private func pixelColor(_ name: String) -> Color {
    switch name {
    case "white":  return pc(0.96, 0.96, 0.97)
    case "black":  return pc(0.17, 0.17, 0.21)
    case "brown":  return pc(0.40, 0.26, 0.14)
    case "blond":  return pc(0.95, 0.80, 0.40)
    case "ginger": return pc(0.82, 0.38, 0.14)
    case "silver": return pc(0.78, 0.80, 0.86)
    case "neonPink": return pc(0.96, 0.45, 0.70)
    case "violet":   return pc(0.60, 0.38, 0.85)
    case "aqua":     return pc(0.20, 0.72, 0.72)
    case "crimson":  return pc(0.78, 0.14, 0.20)
    case "tan":    return pc(0.93, 0.74, 0.52)
    default:       return Color.appColor(named: name)
    }
}

private func pixelShade(_ color: Color, _ factor: CGFloat) -> Color {
    let ui = UIColor(color)
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    ui.getRed(&r, green: &g, blue: &b, alpha: &a)
    return Color(red: Double(min(max(r * factor, 0), 1)),
                 green: Double(min(max(g * factor, 0), 1)),
                 blue: Double(min(max(b * factor, 0), 1)))
}

private func drawPixels(_ ctx: inout GraphicsContext, rows: [String], palette: [Character: Color],
                        origin: CGPoint, unit: CGFloat, bob: Int) {
    for (r, row) in rows.enumerated() {
        let dy = r <= 12 ? bob : 0
        for (c, ch) in row.enumerated() {
            guard ch != ".", let color = palette[ch] else { continue }
            let rect = CGRect(x: origin.x + CGFloat(c) * unit,
                              y: origin.y + CGFloat(r + dy) * unit,
                              width: unit, height: unit)
            ctx.fill(Path(rect), with: .color(color))
        }
    }
}

// MARK: - Cechy ras (uszy, broda, kły, płetwy)
private struct AvatarRaceKey: EnvironmentKey {
    static let defaultValue: PlayerRace? = nil
}

extension EnvironmentValues {
    var avatarRace: PlayerRace? {
        get { self[AvatarRaceKey.self] }
        set { self[AvatarRaceKey.self] = newValue }
    }
}

enum RaceSprites {
    static let elfEars: [String] = [
        "................",
        "................",
        "................",
        "..s..........s..",
        "..ss........ss..",
        "...s........s...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let dwarfBeard: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....bbb..bbb....",
        ".....bbbbbb.....",
        "......bbbb......",
        ".......bb.......",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let orcFace: [String] = [
        "................",
        "................",
        "................",
        "................",
        ".....dd..dd.....",
        "................",
        "................",
        "......w..w......",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let tritonFins: [String] = [
        "................",
        "................",
        "................",
        "..f..........f..",
        "..ff........ff..",
        "..ff........ff..",
        "...f........f...",
        "................",
        ".....g....g.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
}

// MARK: - Klatki animacji ras
extension RaceSprites {
    static let dwarfBeardTop: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "....bbb..bbb....",
        ".....bbbbbb.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let dwarfBeardTip: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "......bbbb......",
        ".......bb.......",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let orcBrows: [String] = [
        "................",
        "................",
        "................",
        "................",
        ".....dd..dd.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let orcTusks: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "......w..w......",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let tritonFinL: [String] = [
        "................",
        "................",
        "................",
        "..f.............",
        "..ff............",
        "..ff............",
        "...f............",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let tritonFinR: [String] = [
        "................",
        "................",
        "................",
        ".............f..",
        "............ff..",
        "............ff..",
        "............f...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let tritonGills: [String] = [
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".....g....g.....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
}

private func drawRaceFeatures(_ ctx: inout GraphicsContext, race: PlayerRace?, skin: Color, hair: Color,
                              origin: CGPoint, unit: CGFloat, bob: Int,
                              t: Double, animate: Bool, mood: AvatarMood) {
    guard let race else { return }
    switch race {
    case .human:
        break
    case .elf:
        // Uszy: drgają co kilka sekund, unoszą się ze szczęścia i opadają ze smutku
        var lift = 0
        if mood == .happy {
            lift = -1
        } else if mood == .sad {
            lift = 1
        } else if animate && t.truncatingRemainder(dividingBy: 4.2) < 0.25 {
            lift = -1
        }
        drawPixels(&ctx, rows: RaceSprites.elfEars, palette: ["s": skin],
                   origin: origin, unit: unit, bob: bob + lift)
    case .dwarf:
        // Broda: czubek kołysze się na boki
        let swayFrames = [0, 1, 0, -1]
        let sway = (animate && mood == .normal) ? swayFrames[Int(t * 1.2) % 4] : 0
        drawPixels(&ctx, rows: RaceSprites.dwarfBeardTop, palette: ["b": hair],
                   origin: origin, unit: unit, bob: bob)
        let tipOrigin = CGPoint(x: origin.x + CGFloat(sway) * unit, y: origin.y)
        drawPixels(&ctx, rows: RaceSprites.dwarfBeardTip, palette: ["b": hair],
                   origin: tipOrigin, unit: unit, bob: bob)
    case .orc:
        // Warczenie co 5 sekund: brwi opadają, kły wysuwają się w górę
        let growl = animate && t.truncatingRemainder(dividingBy: 5.0) < 0.5
        let browDrop: CGFloat = (growl || mood == .sad) ? unit : 0
        let tuskLift: CGFloat = growl ? unit : 0
        drawPixels(&ctx, rows: RaceSprites.orcBrows, palette: ["d": pixelShade(skin, 0.6)],
                   origin: CGPoint(x: origin.x, y: origin.y + browDrop), unit: unit, bob: bob)
        drawPixels(&ctx, rows: RaceSprites.orcTusks, palette: ["w": pc(0.97, 0.96, 0.90)],
                   origin: CGPoint(x: origin.x, y: origin.y - tuskLift), unit: unit, bob: bob)
    case .triton:
        // Płetwy trzepoczą, skrzela pulsują
        var spread: CGFloat = animate ? CGFloat(Int(t * 2) % 2) * unit : 0
        if mood == .happy { spread = unit }
        let gillShade: CGFloat = (animate && Int(t) % 2 == 1) ? 0.8 : 0.62
        drawPixels(&ctx, rows: RaceSprites.tritonFinL, palette: ["f": pixelShade(skin, 0.8)],
                   origin: CGPoint(x: origin.x - spread, y: origin.y), unit: unit, bob: bob)
        drawPixels(&ctx, rows: RaceSprites.tritonFinR, palette: ["f": pixelShade(skin, 0.8)],
                   origin: CGPoint(x: origin.x + spread, y: origin.y), unit: unit, bob: bob)
        drawPixels(&ctx, rows: RaceSprites.tritonGills, palette: ["g": pixelShade(skin, gillShade)],
                   origin: origin, unit: unit, bob: bob)
    }
}

// MARK: - Sprite awatara (bez tła)
struct PixelAvatarSprite: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 96
    var animated: Bool = true
    var mood: AvatarMood = .normal
    var time: Double? = nil

    var body: some View {
        PixelAvatarHD(equipped: equipped, size: size, animated: animated, mood: mood, time: time)
    }
}

struct PixelAvatarSpriteLegacy: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 96
    var animated: Bool = true
    var mood: AvatarMood = .normal
    var time: Double? = nil
    @Environment(\.avatarRace) private var race
    @ObservedObject private var cape = HeroCapeState.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let time {
            sprite(t: time, animate: true)
        } else if animated && !reduceMotion {
            TimelineView(.animation(minimumInterval: 0.2)) { timeline in
                sprite(t: timeline.date.timeIntervalSinceReferenceDate, animate: true)
            }
        } else {
            sprite(t: 0, animate: false)
        }
    }

    private var skin: Color {
        guard let body = equipped[.body] else { return pc(0.90, 0.70, 0.52) }
        switch body.colorName {
        case "tan":   return pc(0.93, 0.74, 0.52)
        case "brown": return pc(0.58, 0.38, 0.24)
        case "black": return pc(0.36, 0.23, 0.15)
        case "green": return pc(0.55, 0.78, 0.45)
        case "blue":  return pc(0.62, 0.78, 0.95)
        default:      return pc(0.99, 0.83, 0.70)
        }
    }

    private func hairRows(_ item: AvatarItem?) -> [String] {
        guard let name = item?.name else { return PixelSprites.hairShort }
        if name.contains("Łysy")      { return [] }
        if name.contains("Kolczaste") { return PixelSprites.hairSpiky }
        if name.contains("Długie")    { return PixelSprites.hairLong }
        if name.contains("Kucyk")     { return PixelSprites.hairPony }
        if name.contains("Irokez")    { return PixelSprites.hairMohawk }
        if name.contains("Kok")       { return PixelSprites.hairBun }
        if name.contains("Afro")      { return PixelSprites.hairAfro }
        if name.contains("Bob")       { return PixelSprites.hairBob }
        if name.contains("Warkocz")   { return PixelSprites.hairBraid }
        if name.contains("Loki")      { return PixelSprites.hairCurly }
        return PixelSprites.hairShort
    }

    private func sprite(t: Double, animate: Bool) -> some View {
        let bob: Int = mood == .sad ? 1 : (mood == .happy ? 0 : ((animate && Int(t * 1.8) % 2 == 1) ? 1 : 0))
        let blink = animate && mood == .normal && t.truncatingRemainder(dividingBy: 3.4) < 0.18
        let closedEyes = blink || mood == .happy
        let hasCape = cape.owned
        let skinColor = skin
        let hairColor: Color = equipped[.hair].map { pixelColor($0.colorName) } ?? pc(0.40, 0.26, 0.14)
        let moodBody: [String] = mood == .happy ? PixelSprites.bodyHappy : (mood == .sad ? PixelSprites.bodySad : PixelSprites.body)

        return Canvas { ctx, canvasSize in
            let unit = max(1, floor(min(canvasSize.width, canvasSize.height) / 16))
            let origin = CGPoint(x: (canvasSize.width - unit * 16) / 2,
                                 y: (canvasSize.height - unit * 16) / 2)

            let bodyPalette: [Character: Color] = [
                "s": skinColor,
                "e": closedEyes ? pixelShade(skinColor, 0.78) : pc(0.12, 0.10, 0.15),
                "m": pc(0.65, 0.25, 0.25),
                "p": pc(0.98, 0.62, 0.62),
                "t": pc(0.45, 0.70, 0.98),
            ]
            if hasCape {
                drawPixels(&ctx, rows: PixelSprites.cape,
                           palette: ["c": pc(0.78, 0.14, 0.20), "C": pixelShade(pc(0.78, 0.14, 0.20), 0.7)],
                           origin: origin, unit: unit, bob: bob)
            }
            drawPixels(&ctx, rows: moodBody, palette: bodyPalette, origin: origin, unit: unit, bob: bob)

            if let pants = equipped[.pants] {
                drawPixels(&ctx, rows: PixelSprites.pants, palette: ["p": pixelColor(pants.colorName)],
                           origin: origin, unit: unit, bob: bob)
            }
            if let shoes = equipped[.shoes] {
                drawPixels(&ctx, rows: PixelSprites.shoes, palette: ["o": pixelColor(shoes.colorName)],
                           origin: origin, unit: unit, bob: bob)
            }
            if let shirt = equipped[.shirt] {
                let c = pixelColor(shirt.colorName)
                if shirt.name.contains("Płaszcz") {
                    drawPixels(&ctx, rows: PixelSprites.robe,
                               palette: ["r": c, "R": pixelShade(c, 0.7), "y": pc(0.99, 0.80, 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else if shirt.name.contains("Zbroja") {
                    drawPixels(&ctx, rows: PixelSprites.armor,
                               palette: ["g": c, "G": pixelShade(c, 0.7), "y": pc(0.99, 0.80, 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else {
                    drawPixels(&ctx, rows: PixelSprites.shirt,
                               palette: ["h": c, "H": pixelShade(c, 0.78)],
                               origin: origin, unit: unit, bob: bob)
                }
            }

            drawRaceFeatures(&ctx, race: race, skin: skinColor, hair: hairColor,
                             origin: origin, unit: unit, bob: bob,
                             t: t, animate: animate, mood: mood)

            drawPixels(&ctx, rows: hairRows(equipped[.hair]),
                       palette: ["h": hairColor, "H": pixelShade(hairColor, 1.35)],
                       origin: origin, unit: unit, bob: bob)

            if let acc = equipped[.accessory] {
                let gold = pc(0.99, 0.80, 0.20)
                if acc.symbol == "trophy.fill" || acc.name.contains("Trofeum") {
                    drawPixels(&ctx, rows: PixelSprites.trophy, palette: ["y": gold],
                               origin: origin, unit: unit, bob: bob)
                } else if acc.name.contains("Różdżka") {
                    drawPixels(&ctx, rows: PixelSprites.wand, palette: ["y": gold, "b": pc(0.45, 0.30, 0.18)],
                               origin: origin, unit: unit, bob: bob)
                } else if acc.name.contains("Miecz") {
                    drawPixels(&ctx, rows: PixelSprites.sword,
                               palette: ["w": pc(0.85, 0.88, 0.94), "y": gold, "b": pc(0.45, 0.30, 0.18)],
                               origin: origin, unit: unit, bob: bob)
                } else {
                    drawPixels(&ctx, rows: PixelSprites.glasses, palette: ["k": pixelColor(acc.colorName)],
                               origin: origin, unit: unit, bob: bob)
                }
            }

            if let hat = equipped[.hat] {
                let c = pixelColor(hat.colorName)
                if hat.symbol == "crown.fill" || hat.name.contains("Korona") {
                    drawPixels(&ctx, rows: PixelSprites.crown,
                               palette: ["y": pc(0.99, 0.80, 0.20), "R": pc(0.86, 0.20, 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else if hat.name.contains("Mikołaja") {
                    drawPixels(&ctx, rows: PixelSprites.santaHat,
                               palette: ["r": pc(0.85, 0.15, 0.20), "w": pc(0.98, 0.98, 1.0)],
                               origin: origin, unit: unit, bob: bob)
                } else if hat.name.contains("Kapelusz") {
                    drawPixels(&ctx, rows: PixelSprites.mageHat,
                               palette: ["p": c, "P": pixelShade(c, 0.7), "y": pc(0.99, 0.85, 0.30)],
                               origin: origin, unit: unit, bob: bob)
                } else if hat.name.contains("Hełm") {
                    drawPixels(&ctx, rows: PixelSprites.helmet,
                               palette: ["g": c, "G": pixelShade(c, 0.75), "r": pc(0.86, 0.20, 0.20)],
                               origin: origin, unit: unit, bob: bob)
                } else {
                    drawPixels(&ctx, rows: PixelSprites.cap,
                               palette: ["c": c, "B": pixelShade(c, 0.7)],
                               origin: origin, unit: unit, bob: bob)
                }
            }

            if mood == .happy {
                drawPixels(&ctx, rows: PixelSprites.armsUp, palette: ["a": skinColor],
                           origin: origin, unit: unit, bob: 0)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Pety pixel art
enum PetKind {
    case cat, dog, owl, dragon, phoenix, blob

    init(name: String) {
        if name.contains("Kot")         { self = .cat }
        else if name.contains("Pies")   { self = .dog }
        else if name.contains("Sowa")   { self = .owl }
        else if name.contains("Smok")   { self = .dragon }
        else if name.contains("Feniks") { self = .phoenix }
        else                            { self = .blob }
    }

    var rows: [String] {
        switch self {
        case .cat:     return PixelSprites.petCat
        case .dog:     return PixelSprites.petDog
        case .owl:     return PixelSprites.petOwl
        case .dragon:  return PixelSprites.petDragon
        case .phoenix: return PixelSprites.petPhoenix
        case .blob:    return PixelSprites.petBlob
        }
    }

    var palette: [Character: Color] {
        let dark = pc(0.12, 0.10, 0.15)
        switch self {
        case .cat:
            return ["o": pc(0.96, 0.62, 0.25), "d": pc(0.55, 0.32, 0.15), "w": pc(1, 0.95, 0.85),
                    "e": dark, "n": pc(0.95, 0.50, 0.60)]
        case .dog:
            return ["o": pc(0.72, 0.50, 0.30), "d": pc(0.42, 0.27, 0.15), "w": pc(0.98, 0.92, 0.80),
                    "e": dark, "n": dark]
        case .owl:
            return ["o": pc(0.58, 0.45, 0.32), "w": pc(0.93, 0.88, 0.78), "e": dark,
                    "n": pc(0.98, 0.70, 0.20), "y": pc(0.98, 0.70, 0.20)]
        case .dragon:
            return ["g": pc(0.30, 0.72, 0.40), "w": pc(0.60, 0.87, 0.60), "y": pc(0.99, 0.85, 0.35),
                    "d": pc(0.15, 0.45, 0.25), "e": dark]
        case .phoenix:
            return ["r": pc(0.93, 0.30, 0.15), "o": pc(0.98, 0.55, 0.15), "y": pc(0.99, 0.85, 0.30),
                    "w": pc(1.0, 0.78, 0.30), "e": dark, "b": pc(0.98, 0.70, 0.20)]
        case .blob:
            return ["o": pc(0.55, 0.75, 0.95), "e": dark, "w": pc(1, 1, 1)]
        }
    }
}

struct PixelPetView: View {
    let name: String
    var size: CGFloat = 40
    var time: Double = 0

    var body: some View {
        let kind = PetKind(name: name)
        let bob = Int(abs(time)) % 2 == 1 ? 1 : 0
        return Canvas { ctx, sz in
            let unit = max(1, floor(min(sz.width / 12, sz.height / 10)))
            let ox = (sz.width - unit * 12) / 2
            let oy = (sz.height - unit * 10) / 2
            let palette = kind.palette
            for (r, row) in kind.rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard ch != ".", let color = palette[ch] else { continue }
                    let rect = CGRect(x: ox + CGFloat(c) * unit,
                                      y: oy + CGFloat(r + bob) * unit,
                                      width: unit, height: unit)
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: size, height: size * 10 / 12)
    }
}

// MARK: - Awatar w kółku (z petami, nastrojem i skokiem)
struct AvatarView: View {
    let equipped: [AvatarLayer: AvatarItem]
    var size: CGFloat = 120
    var mood: AvatarMood = .normal
    var pets: [Pet] = []
    var jump: CGFloat = 0
    var time: Double? = nil
    var circular: Bool = true
    var showsBackground: Bool = true

    var body: some View {
        ZStack {
            if showsBackground {
                LinearGradient(
                    colors: [Color(red: 0.55, green: 0.78, blue: 0.98),
                             Color(red: 0.78, green: 0.92, blue: 0.80)],
                    startPoint: .top, endPoint: .bottom
                )
                Ellipse()
                    .fill(Color.black.opacity(0.18))
                    .frame(width: size * 0.5, height: size * 0.07)
                    .offset(y: size * 0.40)
            }
            PixelAvatarHD(equipped: equipped, size: size * 0.9, animated: true, mood: mood, time: time)
                .offset(y: jump)
            petLayer
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: circular ? size / 2 : 0, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: circular ? size / 2 : 0, style: .continuous)
                .strokeBorder(Color.white.opacity(circular ? 0.5 : 0), lineWidth: 2)
        )
        .shadow(color: .black.opacity(circular ? 0.15 : 0), radius: 8, x: 0, y: 4)
    }

    @ViewBuilder
    private var petLayer: some View {
        let list = Array(pets.filter { !$0.isOnExpedition }.prefix(3))
        ForEach(Array(list.enumerated()), id: \.offset) { index, pet in
            let t = time ?? 0
            let phase = t * 0.45 + Double(index) * 2.2
            let x: CGFloat = time == nil ? CGFloat(index - 1) * size * 0.3 : CGFloat(sin(phase)) * size * 0.30
            let facingRight = time == nil ? true : cos(phase) > 0
            PixelPetView(name: pet.name, size: size * 0.30, time: t * 4 + Double(index))
                .scaleEffect(x: facingRight ? 1 : -1, y: 1)
                .offset(x: x, y: size * 0.36)
        }
    }
}

// MARK: - Żywy awatar: reaguje na questy i niskie HP
struct HeroAvatarView: View {
    @ObservedObject var vm: AppViewModel
    var size: CGFloat = 120
    var circular: Bool = true
    var showsBackground: Bool = true
    @State private var happyStart: Double? = nil

    private func jumpFraction(_ since: Double?) -> CGFloat {
        guard let since, since >= 0 else { return 0 }
        let seq: [CGFloat] = [-0.03, -0.07, -0.10, -0.11, -0.10, -0.07, -0.03, 0, -0.05, -0.08, -0.05, 0]
        let idx = Int(since / 0.12)
        return idx < seq.count ? seq[idx] : 0
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let since: Double? = happyStart.map { t - $0 }
            let happy = (since ?? 99) < 1.6
            let mood: AvatarMood = happy ? .happy : (vm.playerHP < 30 ? .sad : .normal)
            AvatarView(equipped: vm.profile.equippedAvatar,
                       size: size,
                       mood: mood,
                       pets: vm.profile.pets,
                       jump: happy ? jumpFraction(since) * size : 0,
                       time: t,
                       circular: circular,
                       showsBackground: showsBackground)
        }
        .onChange(of: vm.profile.totalTasksCompleted) { old, new in
            if new > old { happyStart = Date().timeIntervalSinceReferenceDate }
        }
    }
}

// MARK: - Nagrody za osiągnięcia
enum AvatarRewards {
    static let requirement: [String: String] = [
        "Kapelusz czarodzieja": "level_5",
        "Hełm rycerza":         "tasks_100",
        "Płaszcz maga":         "skill_master",
        "Zbroja rycerza":       "streak_12",
        "Różdżka maga":         "stats_max",
        "Miecz rycerza":        "combo_10",
    ]
}

// MARK: - Avatar Dressing Room
struct AvatarDressingRoomView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLayer: AvatarLayer = .shirt
    @State private var equipTick = 0

    private func layerIcon(_ layer: AvatarLayer) -> String {
        switch layer {
        case .body:      return "person.fill"
        case .hair:      return "scissors"
        case .shirt:     return "tshirt.fill"
        case .pants:     return "figure.walk"
        case .shoes:     return "shoeprints.fill"
        case .hat:       return "crown.fill"
        case .accessory: return "eyeglasses"
        }
    }

    private func shopItem(for item: AvatarItem) -> ShopItem? {
        vm.shopItems.first(where: { $0.id == item.shopItemId })
    }

    private func isOwned(_ item: AvatarItem) -> Bool {
        if item.name == "Czapka Mikołaja" { return GameStore.santaUnlocked }
        if let req = AvatarRewards.requirement[item.name] {
            return vm.achievements.first(where: { $0.id == req })?.isUnlocked == true
        }
        return item.shopItemId == nil || shopItem(for: item)?.isPurchased == true
    }

    private func lockLabel(_ item: AvatarItem) -> String? {
        if item.name == "Czapka Mikołaja" { return "❄️ Pokonaj Bałwana" }
        if let req = AvatarRewards.requirement[item.name] {
            let title = vm.achievements.first(where: { $0.id == req })?.title ?? "osiągnięcie"
            return "🏆 \(title)"
        }
        if let cost = shopItem(for: item)?.cost { return "🪙 \(cost)" }
        return nil
    }

    private func isSelected(_ item: AvatarItem) -> Bool {
        if vm.profile.equippedAvatar[item.layer]?.name == item.name { return true }
        return item.layer == .hair && vm.profile.equippedAvatar[.hair] == nil && item.name == "Krótkie włosy"
    }

    private var itemsForLayer: [AvatarItem] {
        AvatarItem.allItems.filter { $0.layer == selectedLayer }
    }

    private func preview(for item: AvatarItem) -> [AvatarLayer: AvatarItem] {
        var d: [AvatarLayer: AvatarItem] = [:]
        if let body = vm.profile.equippedAvatar[.body]
            ?? AvatarItem.allItems.first(where: { $0.layer == .body }) {
            d[.body] = body
        }
        if item.layer != .shirt,
           let shirt = AvatarItem.allItems.first(where: { $0.layer == .shirt && $0.shopItemId == nil }) {
            d[.shirt] = shirt
        }
        if item.layer != .hair, let hair = vm.profile.equippedAvatar[.hair] { d[.hair] = hair }
        d[item.layer] = item
        return d
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack {
                    LinearGradient(
                        colors: [Color.blue.opacity(0.18), Color.purple.opacity(0.14)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    HeroAvatarView(vm: vm, size: 170)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 230)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AvatarLayer.allCases, id: \.self) { layer in
                            FilterChip(label: layer.rawValue, icon: layerIcon(layer), color: .blue,
                                       isSelected: selectedLayer == layer) {
                                selectedLayer = layer
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }

                Divider()

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 12)], spacing: 14) {
                        if selectedLayer != .body && selectedLayer != .hair {
                            Button {
                                vm.unequipAvatar(layer: selectedLayer)
                                equipTick += 1
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        KenneyTileBackground(tint: .gray)
                                            .frame(width: 76, height: 76)
                                        Image(systemName: "xmark")
                                            .font(.title2.weight(.bold))
                                            .foregroundStyle(FocusPalette.textSecondary)
                                    }
                                    Text("Zdejmij")
                                        .font(.caption2)
                                        .foregroundStyle(FocusPalette.textSecondary)
                                }
                            }
                            .buttonStyle(PressableStyle())
                        }

                        ForEach(itemsForLayer) { item in
                            itemTile(item)
                        }
                    }
                    .padding(16)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Szatnia")
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.selection, trigger: equipTick)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }

    private func itemTile(_ item: AvatarItem) -> some View {
        let owned = isOwned(item)
        let selected = isSelected(item)

        return Button {
            guard owned else { return }
            vm.equipAvatar(item: item)
            equipTick += 1
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(selected ? Color.blue.opacity(0.18) : Color(.secondarySystemGroupedBackground))
                        .frame(width: 76, height: 76)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(selected ? Color.blue : Color(.separator).opacity(0.4),
                                              lineWidth: selected ? 2.5 : 1)
                        )
                    PixelAvatarHD(equipped: preview(for: item), size: 64, animated: false)
                        .opacity(owned ? 1 : 0.35)
                    if !owned {
                        Image(systemName: "lock.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.white)
                            .padding(6)
                            .background(Circle().fill(Color.gray))
                    }
                }
                Text(L10n.name(item.name))
                    .font(.caption2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .foregroundStyle(owned ? .primary : .secondary)
                if !owned, let label = lockLabel(item) {
                    Text(label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .buttonStyle(PressableStyle())
        .disabled(!owned)
    }
}

// MARK: - Dodatkowe przedmioty (fryzury, skóra, nagrody)
extension AvatarShopIDs {
    static func extra(_ n: Int) -> UUID {
        UUID(uuidString: String(format: "A0000001-0000-0000-0000-%012ld", n))!
    }
    static func itemID(_ n: Int) -> UUID {
        UUID(uuidString: String(format: "B0000001-0000-0000-0000-%012ld", n))!
    }
}

extension AvatarItem {
    static let extraShopTable: [(n: Int, name: String, layer: AvatarLayer, color: String, cost: Int)] = [
        (12, "Krótkie blond",     .hair, "blond",  40),
        (13, "Krótkie czarne",    .hair, "black",  40),
        (14, "Krótkie rude",      .hair, "ginger", 40),
        (15, "Kolczaste srebrne", .hair, "silver", 70),
        (16, "Długie czarne",     .hair, "black",  70),
        (17, "Długie blond",      .hair, "blond",  70),
        (18, "Kucyk różowy",      .hair, "pink",   90),
        (19, "Kok fioletowy",     .hair, "purple", 90),
        (20, "Irokez niebieski",  .hair, "blue",   110),
        (21, "Łysy",              .hair, "brown",  20),
        (22, "Opalone ciało",     .body, "tan",    50),
        (23, "Brązowe ciało",     .body, "brown",  50),
        (24, "Ciemne ciało",      .body, "black",  50),
        (25, "Zielona skóra",     .body, "green",  150),
        (26, "Lodowa skóra",      .body, "blue",   150),
        (27, "Krótkie zielone", .hair, "green", 60),
        (28, "Krótkie różowe", .hair, "pink", 60),
        (29, "Długie fioletowe", .hair, "purple", 90),
        (30, "Kolczaste czerwone", .hair, "red", 90),
        (31, "Kucyk blond", .hair, "blond", 90),
        (32, "Kok czarny", .hair, "black", 90),
        (33, "Irokez zielony", .hair, "green", 110),
        (34, "Irokez różowy", .hair, "pink", 110),
        (35, "Zielona bluza", .shirt, "green", 90),
        (36, "Żółta koszulka", .shirt, "yellow", 80),
        (37, "Różowa bluza", .shirt, "pink", 100),
        (38, "Pomarańczowa koszulka", .shirt, "orange", 80),
        (39, "Czarna bluza", .shirt, "black", 110),
        (40, "Zielone spodnie", .pants, "green", 80),
        (41, "Szare spodnie", .pants, "gray", 70),
        (42, "Fioletowe spodnie", .pants, "purple", 90),
        (43, "Niebieskie buty", .shoes, "blue", 60),
        (44, "Żółte buty", .shoes, "yellow", 60),
        (45, "Czarne buty", .shoes, "black", 60),
        (46, "Czapka czerwona", .hat, "red", 90),
        (47, "Czapka niebieska", .hat, "blue", 90),
        (48, "Czapka zielona", .hat, "green", 90),
        (49, "Okulary czerwone", .accessory, "red", 70),
        (50, "Okulary niebieskie", .accessory, "blue", 70),
    ]

    static func symbol(for layer: AvatarLayer) -> String {
        switch layer {
        case .hair:      return "scissors"
        case .body:      return "person.fill"
        case .shirt:     return "tshirt.fill"
        case .pants:     return "figure.walk"
        case .shoes:     return "shoeprints.fill"
        case .hat:       return "baseball.fill"
        case .accessory: return "eyeglasses"
        }
    }

    static func blurb(for layer: AvatarLayer) -> String {
        switch layer {
        case .hair:      return "Nowa fryzura dla awatara ✂️"
        case .body:      return "Nowy kolor skóry awatara 🎨"
        case .shirt:     return "Nowa góra dla awatara 👕"
        case .pants:     return "Nowe spodnie dla awatara 👖"
        case .shoes:     return "Nowe buty dla awatara 👟"
        case .hat:       return "Nowe nakrycie głowy dla awatara 🧢"
        case .accessory: return "Nowy dodatek dla awatara 🕶️"
        }
    }

    static let extras: [AvatarItem] = extraShopTable.map { row in
        AvatarItem(id: AvatarShopIDs.itemID(100 + row.n),
                   name: row.name,
                   layer: row.layer,
                   symbol: AvatarItem.symbol(for: row.layer),
                   colorName: row.color,
                   shopItemId: AvatarShopIDs.extra(row.n))
    }

    static let rewards: [AvatarItem] = [
        AvatarItem(id: AvatarShopIDs.itemID(201), name: "Kapelusz czarodzieja", layer: .hat,       symbol: "graduationcap.fill",     colorName: "purple", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(202), name: "Hełm rycerza",         layer: .hat,       symbol: "shield.fill",            colorName: "silver", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(203), name: "Płaszcz maga",         layer: .shirt,     symbol: "tshirt.fill",            colorName: "blue",   shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(204), name: "Zbroja rycerza",       layer: .shirt,     symbol: "shield.lefthalf.filled", colorName: "silver", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(205), name: "Różdżka maga",         layer: .accessory, symbol: "wand.and.stars",         colorName: "yellow", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(206), name: "Miecz rycerza",        layer: .accessory, symbol: "shield.fill",            colorName: "silver", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(207), name: "Czapka Mikołaja",     layer: .hat,       symbol: "snowflake",              colorName: "red",    shopItemId: nil),
    ]
}

extension ShopItem {
    static let avatarExtras: [ShopItem] = AvatarItem.extraShopTable.map { row in
        ShopItem(id: AvatarShopIDs.extra(row.n),
                 title: row.name,
                 icon: AvatarItem.symbol(for: row.layer),
                 cost: row.cost,
                 category: .avatar,
                 description: AvatarItem.blurb(for: row.layer))
    }
}

extension AppViewModel {
    func ensureAvatarExtras() {
        let existing = Set(shopItems.map { $0.id })
        let missing = ShopItem.avatarExtras.filter { !existing.contains($0.id) }
        guard !missing.isEmpty else { return }
        shopItems.append(contentsOf: missing)
    }
}

// MARK: - Wszystkie przedmioty awatara
extension AvatarItem {
    static let allItems: [AvatarItem] = [
        // Domyślne (zawsze dostępne)
        AvatarItem(id: AvatarShopIDs.itemID(1), name: "Białe ciało",     layer: .body,  symbol: "person.fill", colorName: "white", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(2), name: "Biała koszulka",  layer: .shirt, symbol: "tshirt.fill", colorName: "white", shopItemId: nil),
        AvatarItem(id: AvatarShopIDs.itemID(3), name: "Krótkie włosy",   layer: .hair,  symbol: "scissors",    colorName: "brown", shopItemId: nil),

        // Do kupienia w sklepie
        AvatarItem(id: AvatarShopIDs.itemID(4),  name: "Niebieska bluza",   layer: .shirt,     symbol: "tshirt.fill",     colorName: "blue",   shopItemId: AvatarShopIDs.blueShirt),
        AvatarItem(id: AvatarShopIDs.itemID(5),  name: "Czerwona koszulka", layer: .shirt,     symbol: "tshirt.fill",     colorName: "red",    shopItemId: AvatarShopIDs.redShirt),
        AvatarItem(id: AvatarShopIDs.itemID(6),  name: "Fioletowa bluza",   layer: .shirt,     symbol: "tshirt.fill",     colorName: "purple", shopItemId: AvatarShopIDs.purpleShirt),
        AvatarItem(id: AvatarShopIDs.itemID(7),  name: "Czarne spodnie",    layer: .pants,     symbol: "figure.walk",     colorName: "black",  shopItemId: AvatarShopIDs.blackPants),
        AvatarItem(id: AvatarShopIDs.itemID(8),  name: "Niebieskie jeansy", layer: .pants,     symbol: "figure.walk",     colorName: "blue",   shopItemId: AvatarShopIDs.blueJeans),
        AvatarItem(id: AvatarShopIDs.itemID(9),  name: "Białe buty",        layer: .shoes,     symbol: "shoeprints.fill", colorName: "white",  shopItemId: AvatarShopIDs.whiteShoes),
        AvatarItem(id: AvatarShopIDs.itemID(10), name: "Czerwone buty",     layer: .shoes,     symbol: "shoeprints.fill", colorName: "red",    shopItemId: AvatarShopIDs.redShoes),
        AvatarItem(id: AvatarShopIDs.itemID(11), name: "Czapka z daszkiem", layer: .hat,       symbol: "baseball.fill",   colorName: "black",  shopItemId: AvatarShopIDs.cap),
        AvatarItem(id: AvatarShopIDs.itemID(12), name: "Korona 👑",          layer: .hat,       symbol: "crown.fill",      colorName: "yellow", shopItemId: AvatarShopIDs.crown),
        AvatarItem(id: AvatarShopIDs.itemID(13), name: "Okulary",           layer: .accessory, symbol: "eyeglasses",      colorName: "black",  shopItemId: AvatarShopIDs.glasses),
        AvatarItem(id: AvatarShopIDs.itemID(14), name: "Trofeum",           layer: .accessory, symbol: "trophy.fill",     colorName: "orange", shopItemId: AvatarShopIDs.sword),
    ] + extras + rewards
}

// MARK: - ID przedmiotów sklepowych awatara (alias dla zgodności wstecznej)
typealias AvatarShopItems = AvatarShopIDs


// MARK: - Dodatkowe fryzury
extension PixelSprites {
    static let hairAfro: [String] = [
        ".....hhhhhh.....",
        "...hhhHHHHhhh...",
        "..hhhhhhhhhhhh..",
        "..hhhhhhhhhhhh..",
        "..hhhh....hhhh..",
        "..hh........hh..",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairBob: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "...hhhhhhhhhh...",
        "...hhh....hhh...",
        "...hh......hh...",
        "...hh......hh...",
        "...hh......hh...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairBraid: [String] = [
        "................",
        ".....HHHHHH.....",
        "....hhhhhhhh....",
        "...hhhhhhhhh....",
        "..hhhh....hh....",
        ".hh.............",
        ".hh.............",
        "..h.............",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
    static let hairCurly: [String] = [
        "....h.hh.hh.h...",
        "...hhHhhHhhh....",
        "...hhhhhhhhhh...",
        "...hhhhhhhhhh...",
        "...hhh....hhh...",
        "...h........h...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ]
}
