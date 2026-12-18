import Charts
import Combine
import SwiftUI
import UserNotifications

private func gc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

// MARK: - Pixel grid (skrzynie, maskotka)
struct PixelGridView: View {
    let rows: [String]
    let palette: [Character: Color]
    var size: CGFloat = 64

    var body: some View {
        let cols = max(1, rows.first?.count ?? 1)
        let count = max(1, rows.count)
        let height = size * CGFloat(count) / CGFloat(cols)
        return Canvas { ctx, sz in
            let unit = max(1, floor(min(sz.width / CGFloat(cols), sz.height / CGFloat(count))))
            let ox = (sz.width - unit * CGFloat(cols)) / 2
            let oy = (sz.height - unit * CGFloat(count)) / 2
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard ch != ".", let color = palette[ch] else { continue }
                    let rect = CGRect(x: ox + CGFloat(c) * unit, y: oy + CGFloat(r) * unit, width: unit, height: unit)
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: size, height: height)
    }
}

enum GameSprites {
    static let chestClosed: [String] = [
        "................",
        "..LLLLLLLLLLLL..",
        ".LLLLLLLLLLLLLL.",
        ".LLLLLLLLLLLLLL.",
        ".BBBBBBBBBBBBBB.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".BBBBBBBBBBBBBB.",
        "................",
        "................",
    ]
    static let chestOpen: [String] = [
        "..LLLLLLLLLLLL..",
        "..LBBBBBBBBBBL..",
        "..LLLLLLLLLLLL..",
        "................",
        ".kkkkkkkkkkkkkk.",
        ".kkyyyyyyyyyykk.",
        ".bbbbbbbbbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".BBBBBBBBBBBBBB.",
        "................",
    ]
    static let mascot: [String] = [
        "................",
        ".......bb.......",
        ".......bb.......",
        ".......bb.......",
        ".......bb.......",
        "......BBBB......",
        ".....yyyyyy.....",
        "....yyyyyyyy....",
        "...yyyeyyeyyy...",
        "...yyyyyyyyyy...",
        "...yyyymmyyyy...",
        "..yyyyyyyyyyyy..",
        "..yyyyyyyyyyyy..",
        "..dyyyyyyyyyyd..",
        "..d.dd.dd.dd.d..",
        "................",
    ]
}

struct PixelChestView: View {
    let tier: ChestTier
    var open: Bool = false
    var size: CGFloat = 64

    var body: some View {
        PixelGridView(rows: open ? GameSprites.chestOpen : GameSprites.chestClosed,
                      palette: tier.palette, size: size)
    }
}

struct PixelMascotView: View {
    var size: CGFloat = 96
    @State private var bob = false

    var body: some View {
        PixelGridView(
            rows: GameSprites.mascot,
            palette: ["b": gc(0.55, 0.36, 0.18), "B": gc(0.85, 0.25, 0.25), "y": gc(0.98, 0.82, 0.35),
                      "d": gc(0.86, 0.64, 0.20), "e": gc(0.12, 0.10, 0.15), "m": gc(0.80, 0.30, 0.30)],
            size: size
        )
        .offset(y: bob ? -6 : 4)
        .rotationEffect(.degrees(bob ? -4 : 4))
        .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: bob)
        .onAppear { bob = !Calm.isOn }
    }
}
