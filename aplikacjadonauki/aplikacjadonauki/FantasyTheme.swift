import Charts
import Combine
import SwiftUI
import UserNotifications

private func gc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

// MARK: - Motyw fantasy
struct FantasyBackdrop: View {
    private let stars: [(x: Double, y: Double, s: CGFloat)] = (0..<70).map { i in
        let a = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
        let b = abs(sin(Double(i) * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
        return (a, b, i % 5 == 0 ? 3 : 2)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [gc(0.07, 0.04, 0.15), gc(0.13, 0.07, 0.24), gc(0.05, 0.05, 0.12)],
                startPoint: .top, endPoint: .bottom
            )
            GeometryReader { geo in
                ZStack {
                    Canvas { ctx, size in
                        for star in stars {
                            let rect = CGRect(x: star.x * Double(size.width), y: star.y * Double(size.height),
                                              width: Double(star.s), height: Double(star.s))
                            ctx.fill(Path(rect), with: .color(Color.white.opacity(0.35)))
                        }
                    }
                    Circle()
                        .fill(gc(0.95, 0.85, 0.55).opacity(0.14))
                        .frame(width: 180, height: 180)
                        .blur(radius: 30)
                        .position(x: geo.size.width * 0.82, y: 90)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct FantasyFrame: View {
    var body: some View {
        Canvas { ctx, size in
            let outer = CGRect(origin: .zero, size: size).insetBy(dx: 3, dy: 3)
            ctx.stroke(Path(roundedRect: outer, cornerRadius: 48),
                       with: .color(FantasyPalette.gold.opacity(0.75)), lineWidth: 1.5)
            let inner = outer.insetBy(dx: 5, dy: 5)
            ctx.stroke(Path(roundedRect: inner, cornerRadius: 43),
                       with: .color(FantasyPalette.gold.opacity(0.28)), lineWidth: 1)
            let points = [
                CGPoint(x: size.width / 2, y: 3), CGPoint(x: size.width / 2, y: size.height - 3),
                CGPoint(x: 3, y: size.height / 2), CGPoint(x: size.width - 3, y: size.height / 2),
            ]
            for p in points {
                var d = Path()
                d.move(to: CGPoint(x: p.x, y: p.y - 6))
                d.addLine(to: CGPoint(x: p.x + 6, y: p.y))
                d.addLine(to: CGPoint(x: p.x, y: p.y + 6))
                d.addLine(to: CGPoint(x: p.x - 6, y: p.y))
                d.closeSubpath()
                ctx.fill(d, with: .color(FantasyPalette.gold))
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct EmberField: View {
    @AppStorage(Calm.key) private var calm = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !calm && !reduceMotion {
            TimelineView(.animation(minimumInterval: 0.06)) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let w = Double(size.width)
                    let h = Double(size.height)
                    for i in 0..<18 {
                        let seed = Double(i) * 12.9898
                        let rx = abs(sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                        let ry = abs(sin(seed * 1.7) * 24634.6345).truncatingRemainder(dividingBy: 1)
                        let speed = 14 + ry * 22
                        let span = h + 20
                        let progress = (t * speed + ry * h).truncatingRemainder(dividingBy: span) / span
                        let y = h - progress * span
                        let x = rx * w + sin(t * 0.8 + seed) * 10
                        let s: Double = i % 3 == 0 ? 3 : 2
                        let alpha = max(0, 1 - progress) * 0.7
                        ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)),
                                 with: .color(Color.orange.opacity(alpha)))
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Sekcja ustawień
struct GameSettingsSection: View {
    @ObservedObject private var game = GameStore.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Calm.key) private var calm = true

    var body: some View {
        Group {
            Section("Motyw") {
                Picker("Motyw", selection: $game.theme) {
                    ForEach(GameTheme.allCases) { theme in
                        Text(theme.title).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                Toggle("Tryb spokojny", isOn: $calm)
            } header: {
                Text("Wygląd")
            } footer: {
                Text("Ogranicza animacje tła, iskry, konfetti i pływające nagrody. Przydatne przy wrażliwości na ruch lub gdy chcesz mniej bodźców.")
            }

            Section {
                Toggle("Efekty dźwiękowe", isOn: $game.sfxOn)
                Toggle("Muzyka w tle", isOn: $game.musicOn)
                HapticToggleRow()
            } header: {
                Text("Dźwięk")
            } footer: {
                Text("Dźwięki respektują przełącznik wyciszenia w telefonie.")
            }

            Section("Gra") {
                Button {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        GameStore.shared.showRewards = true
                    }
                } label: {
                    Label("Nagrody i skrzynie", systemImage: "gift.fill")
                }
                Button {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        withAnimation { GameStore.shared.showTutorial = true }
                    }
                } label: {
                    Label("Pokaż samouczek ponownie", systemImage: "questionmark.bubble.fill")
                }
            }
        }
    }
}
