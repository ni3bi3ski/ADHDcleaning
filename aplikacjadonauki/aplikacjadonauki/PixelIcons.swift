import Charts
import Combine
import SwiftUI
import UserNotifications

private func gc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

// MARK: - Pixelowe ikony
enum PixelIconKind { case heart, bolt, coin, flame }

struct PixelIconView: View {
    let kind: PixelIconKind
    var size: CGFloat = 14

    private var rows: [String] {
        switch kind {
        case .heart: return PixelIconSprites.heart
        case .bolt:  return PixelIconSprites.bolt
        case .coin:  return PixelIconSprites.coin
        case .flame: return PixelIconSprites.flame
        }
    }

    private var palette: [Character: Color] {
        switch kind {
        case .heart: return ["r": gc(0.92, 0.22, 0.28), "w": gc(1.0, 0.75, 0.78)]
        case .bolt:  return ["y": gc(1.0, 0.82, 0.20)]
        case .coin:  return ["y": gc(1.0, 0.82, 0.25), "o": gc(0.78, 0.52, 0.10), "w": gc(1.0, 0.96, 0.70)]
        case .flame: return ["r": gc(0.95, 0.30, 0.15), "o": gc(1.0, 0.60, 0.15), "y": gc(1.0, 0.90, 0.35)]
        }
    }

    var body: some View {
        PixelGridView(rows: rows, palette: palette, size: size)
    }
}

enum PixelIconSprites {
    static let heart: [String] = [
        ".rr..rr.",
        "rrrrrrrr",
        "rwrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
        "...rr...",
        "........",
    ]
    static let bolt: [String] = [
        "....yyy.",
        "...yyy..",
        "..yyy...",
        ".yyyyyy.",
        "...yyy..",
        "..yy....",
        ".yy.....",
        "y.......",
    ]
    static let coin: [String] = [
        "..oooo..",
        ".oyyyyo.",
        "oywyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        ".oyyyyo.",
        "..oooo..",
    ]
    static let flame: [String] = [
        "...r....",
        "..rr.r..",
        "..rrrr..",
        ".rrooor.",
        ".rooyyor",
        ".rooyyor",
        ".rrooorr",
        "..rrrrr.",
    ]
}

enum PixelTabIcon {
    enum Kind { case home, quests, stats, shop, profile }

    private static func rows(_ kind: Kind) -> [String] {
        switch kind {
        case .home:    return TabIconSprites.home
        case .quests:  return TabIconSprites.quests
        case .stats:   return TabIconSprites.stats
        case .shop:    return TabIconSprites.shop
        case .profile: return TabIconSprites.profile
        }
    }

    static func image(_ kind: Kind) -> Image {
        let grid = rows(kind)
        let unit: CGFloat = 2
        let side = unit * 12
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let ui = renderer.image { context in
            UIColor.black.setFill()
            for (r, row) in grid.enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    context.cgContext.fill(CGRect(x: CGFloat(c) * unit, y: CGFloat(r) * unit, width: unit, height: unit))
                }
            }
        }
        return Image(uiImage: ui.withRenderingMode(.alwaysTemplate))
    }
}

enum TabIconSprites {
    static let home: [String] = [
        "............",
        ".....##.....",
        "....####....",
        "...######...",
        "..########..",
        ".##########.",
        "..########..",
        "..###..###..",
        "..###..###..",
        "..###..###..",
        "............",
        "............",
    ]
    static let quests: [String] = [
        ".#..........",
        ".#####......",
        ".#######....",
        ".#########..",
        ".#######....",
        ".#####......",
        ".#..........",
        ".#..........",
        ".#..........",
        ".#..........",
        ".#..........",
        ".###........",
    ]
    static let stats: [String] = [
        "............",
        "............",
        "............",
        "........##..",
        "........##..",
        ".....##.##..",
        ".....##.##..",
        "..##.##.##..",
        "..##.##.##..",
        "..##.##.##..",
        "............",
        "############",
    ]
    static let shop: [String] = [
        "............",
        "....####....",
        "...#....#...",
        "...#....#...",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "............",
    ]
    static let profile: [String] = [
        "............",
        "....####....",
        "...######...",
        "...######...",
        "...######...",
        "....####....",
        "............",
        "..########..",
        ".##########.",
        ".##########.",
        ".##########.",
        "............",
    ]
}

// MARK: - Animowane pixelowe niebo
struct PixelSkyScene: View {
    @ObservedObject private var game = GameStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let cloud: [String] = [
        "....####........",
        "..########......",
        ".############...",
        "################",
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: Calm.isOn || reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let hour = Calendar.current.component(.hour, from: Date())
                let night = game.theme == .fantasy || hour >= 20 || hour < 6
                let px: Double = 4
                let w = Double(size.width)
                let h = Double(size.height)

                let top: (r: Double, g: Double, b: Double) = night ? (r: 0.05, g: 0.04, b: 0.17) : (r: 0.42, g: 0.70, b: 0.97)
                let bottom: (r: Double, g: Double, b: Double) = night ? (r: 0.24, g: 0.14, b: 0.38) : (r: 0.82, g: 0.93, b: 0.96)
                let bands = 14
                for i in 0..<bands {
                    let f = Double(i) / Double(bands - 1)
                    let color = Color(red: top.r + (bottom.r - top.r) * f,
                                      green: top.g + (bottom.g - top.g) * f,
                                      blue: top.b + (bottom.b - top.b) * f)
                    ctx.fill(Path(CGRect(x: 0, y: h * Double(i) / Double(bands), width: w, height: h / Double(bands) + 1)),
                             with: .color(color))
                }

                if night {
                    for i in 0..<36 {
                        let a = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                        let b = abs(sin(Double(i) * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
                        let alpha = 0.35 + 0.65 * abs(sin(t * 1.3 + Double(i)))
                        let sx = (a * w / px).rounded() * px
                        let sy = (b * h * 0.7 / px).rounded() * px
                        ctx.fill(Path(CGRect(x: sx, y: sy, width: px, height: px)),
                                 with: .color(Color.white.opacity(alpha * 0.8)))
                    }
                }

                let cx = w * 0.82
                let cy = 62.0
                for dy in -6...6 {
                    for dx in -6...6 where dx * dx + dy * dy <= 36 {
                        if night && ((dx - 3) * (dx - 3) + (dy + 1) * (dy + 1) <= 20) { continue }
                        let color = night ? Color(red: 0.95, green: 0.94, blue: 0.80) : Color(red: 1.0, green: 0.88, blue: 0.35)
                        ctx.fill(Path(CGRect(x: cx + Double(dx) * px, y: cy + Double(dy) * px, width: px, height: px)),
                                 with: .color(color))
                    }
                }

                for k in 0..<3 {
                    let speed = 6.0 + Double(k) * 4
                    let span = w + 140
                    let x = (t * speed + Double(k) * 130).truncatingRemainder(dividingBy: span) - 80
                    let y = 40.0 + Double(k) * 36
                    for (r, row) in Self.cloud.enumerated() {
                        for (c, ch) in row.enumerated() where ch == "#" {
                            ctx.fill(Path(CGRect(x: x + Double(c) * px, y: y + Double(r) * px, width: px, height: px)),
                                     with: .color(Color.white.opacity(night ? 0.12 : 0.85)))
                        }
                    }
                }

                var xx = 0.0
                while xx < w {
                    let far = 26 + 10 * sin(xx * 0.02) + 6 * sin(xx * 0.05 + 1.3)
                    let near = 14 + 8 * sin(xx * 0.03 + 2.0) + 4 * sin(xx * 0.08)
                    ctx.fill(Path(CGRect(x: xx, y: h - far - 8, width: px, height: far)),
                             with: .color(night ? Color(red: 0.12, green: 0.10, blue: 0.26) : Color(red: 0.55, green: 0.80, blue: 0.55)))
                    ctx.fill(Path(CGRect(x: xx, y: h - near - 8, width: px, height: near)),
                             with: .color(night ? Color(red: 0.08, green: 0.07, blue: 0.18) : Color(red: 0.38, green: 0.68, blue: 0.42)))
                    xx += px
                }

                if GameStore.isWinterEvent {
                    for i in 0..<40 {
                        let seed = Double(i) * 37.17
                        let rx = abs(sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                        let ry = abs(sin(seed * 1.9) * 24634.6345).truncatingRemainder(dividingBy: 1)
                        let speed = 18 + ry * 26
                        let y = (t * speed + ry * h).truncatingRemainder(dividingBy: h + 10)
                        let x = rx * w + sin(t * 0.6 + seed) * 12
                        let s: Double = i % 4 == 0 ? 4 : 3
                        let rect = CGRect(x: (x / 3).rounded() * 3, y: (y / 3).rounded() * 3 - 10, width: s, height: s)
                        ctx.fill(Path(rect), with: .color(Color.white.opacity(0.85)))
                    }
                }

                if game.theme == .fantasy {
                    let base = h - 30
                    let castle = Color(red: 0.06, green: 0.05, blue: 0.14)
                    ctx.fill(Path(CGRect(x: w * 0.10, y: base - 36, width: 36, height: 36)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 - 8, y: base - 56, width: 16, height: 56)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 + 28, y: base - 52, width: 16, height: 52)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 - 8, y: base - 64, width: 16, height: 8)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 + 28, y: base - 60, width: 16, height: 8)), with: .color(castle))
                }
            }
        }
        .frame(height: 230)
        .mask(
            LinearGradient(stops: [.init(color: .black, location: 0),
                                   .init(color: .black, location: 0.7),
                                   .init(color: .clear, location: 1)],
                           startPoint: .top, endPoint: .bottom)
        )
        .opacity(0.9)
        .allowsHitTesting(false)
    }
}

struct HUDPlacement: ViewModifier {
    @ObservedObject var vm: AppViewModel
    var accent: Color

    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content.safeAreaInset(edge: .bottom, spacing: 0) {
                GameHUD(vm: vm, accent: accent, atTop: false)
            }
        } else {
            content.safeAreaInset(edge: .top, spacing: 0) {
                GameHUD(vm: vm, accent: accent, atTop: true)
            }
        }
    }
}

struct PadReadable: ViewModifier {
    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGroupedBackground).ignoresSafeArea())
        } else {
            content
        }
    }
}
