import SwiftUI

/// Scena bohatera przeniesiona z HomeTabView bez zmian wizualnych (250 pt).
struct HeroScene: View {
    @ObservedObject var vm: AppViewModel
    var showsAvatar: Bool = true
    var clipsToCard: Bool = true
    var sceneHeight: CGFloat = 250
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var season: Int {
        let m = Calendar.current.component(.month, from: Date())
        switch m {
        case 12, 1, 2: return 0
        case 3, 4, 5: return 1
        case 6, 7, 8: return 2
        default: return 3
        }
    }

    private var isNight: Bool {
        let h = Calendar.current.component(.hour, from: Date())
        return !(6..<21).contains(h)
    }

    private var skyColors: [Color] {
        if isNight {
            switch season {
            case 0: return [Color(red: 0.10, green: 0.14, blue: 0.30),
                            Color(red: 0.28, green: 0.34, blue: 0.52)]
            case 1: return [Color(red: 0.08, green: 0.10, blue: 0.24),
                            Color(red: 0.26, green: 0.30, blue: 0.46)]
            case 2: return [Color(red: 0.06, green: 0.08, blue: 0.20),
                            Color(red: 0.24, green: 0.22, blue: 0.42)]
            default: return [Color(red: 0.08, green: 0.07, blue: 0.18),
                             Color(red: 0.30, green: 0.20, blue: 0.30)]
            }
        }
        switch season {
        case 0: return [Color(red: 0.62, green: 0.74, blue: 0.88),
                        Color(red: 0.90, green: 0.94, blue: 0.98)]
        case 1: return [Color(red: 0.38, green: 0.62, blue: 0.92),
                        Color(red: 0.76, green: 0.92, blue: 0.82)]
        case 2: return [Color(red: 0.28, green: 0.55, blue: 0.92),
                        Color(red: 0.72, green: 0.90, blue: 0.98)]
        default: return [Color(red: 0.46, green: 0.42, blue: 0.70),
                         Color(red: 0.98, green: 0.76, blue: 0.52)]
        }
    }

    private var groundColors: [Color] {
        switch season {
        case 0: return [Color.white.opacity(0.95),
                        Color(red: 0.86, green: 0.90, blue: 0.96)]
        case 1: return [Color(red: 0.52, green: 0.82, blue: 0.52),
                        Color(red: 0.34, green: 0.66, blue: 0.38)]
        case 2: return [Color(red: 0.46, green: 0.78, blue: 0.42),
                        Color(red: 0.26, green: 0.58, blue: 0.30)]
        default: return [Color(red: 0.86, green: 0.62, blue: 0.32),
                         Color(red: 0.62, green: 0.40, blue: 0.22)]
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: skyColors, startPoint: .top, endPoint: .bottom)

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                LinearGradient(colors: groundColors, startPoint: .top, endPoint: .bottom)
                    .frame(height: 24)
            }

            HeroSceneScenery(season: season, isNight: isNight)

            if showsAvatar {
                GeometryReader { geo in
                    HeroAvatarView(vm: vm,
                                   size: geo.size.height / 1.15,
                                   circular: false,
                                   showsBackground: false)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .offset(y: 8)
                }
            }

        }
        .frame(height: sceneHeight)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: clipsToCard ? FocusRadius.card : 0, style: .continuous))
        .overlay(alignment: .bottomLeading) {
            ActiveSkillsStrip(vm: vm)
                .padding(.leading, 8)
                .padding(.bottom, 28)
        }
        .opacity(appeared ? 1 : 0)
        .onAppear {
            guard !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { appeared = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Scena bohatera")
    }
}

private struct HeroSceneScenery: View {
    let season: Int
    let isNight: Bool

    private var canopy: Color {
        switch season {
        case 0: return Color(red: 0.58, green: 0.74, blue: 0.66)
        case 1: return Color(red: 0.44, green: 0.76, blue: 0.46)
        case 2: return Color(red: 0.30, green: 0.64, blue: 0.34)
        default: return Color(red: 0.84, green: 0.52, blue: 0.24)
        }
    }

    private var grass: Color {
        switch season {
        case 0: return Color(red: 0.90, green: 0.94, blue: 0.98)
        case 1: return Color(red: 0.36, green: 0.70, blue: 0.38)
        case 2: return Color(red: 0.28, green: 0.60, blue: 0.32)
        default: return Color(red: 0.70, green: 0.46, blue: 0.24)
        }
    }

    var body: some View {
        Canvas { ctx, size in
            let groundY = size.height - 24
            if isNight {
                var seed: UInt64 = 7
                func rnd() -> CGFloat {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    return CGFloat((seed >> 33) % 1000) / 1000
                }
                for _ in 0..<26 {
                    let x = rnd() * size.width
                    let y = rnd() * groundY * 0.72
                    let d: CGFloat = rnd() > 0.72 ? 3 : 2
                    ctx.fill(Path(CGRect(x: x, y: y, width: d, height: d)),
                             with: .color(.white.opacity(0.35 + 0.55 * rnd())))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: size.width - 62, y: 16, width: 26, height: 26)),
                         with: .color(.white.opacity(0.92)))
            } else {
                ctx.fill(Path(ellipseIn: CGRect(x: size.width - 66, y: 16, width: 30, height: 30)),
                         with: .color(Color(red: 1.0, green: 0.90, blue: 0.55).opacity(0.9)))
                cloud(ctx: ctx, x: size.width * 0.30, y: groundY * 0.30, w: 54)
                cloud(ctx: ctx, x: size.width * 0.66, y: groundY * 0.16, w: 40)
            }
            tree(ctx: ctx, x: size.width * 0.12, h: 62, groundY: groundY)
            tree(ctx: ctx, x: size.width * 0.88, h: 52, groundY: groundY)
            for (i, f) in [0.22, 0.38, 0.58, 0.74].enumerated() {
                let h: CGFloat = i % 2 == 0 ? 7 : 5
                ctx.fill(Path(CGRect(x: size.width * f, y: groundY - h + 2, width: 2, height: h)),
                         with: .color(grass))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func tree(ctx: GraphicsContext, x: CGFloat, h: CGFloat, groundY: CGFloat) {
        let w = h * 0.40
        ctx.fill(Path(CGRect(x: x - 3, y: groundY - h * 0.26, width: 6, height: h * 0.26)),
                 with: .color(Color(red: 0.44, green: 0.31, blue: 0.20)))
        let rect = CGRect(x: x - w / 2, y: groundY - h, width: w, height: h * 0.76)
        ctx.fill(Path(roundedRect: rect, cornerRadius: w * 0.32), with: .color(canopy))
    }

    private func cloud(ctx: GraphicsContext, x: CGFloat, y: CGFloat, w: CGFloat) {
        let color = Color.white.opacity(0.85)
        ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: w * 0.34), cornerRadius: w * 0.17),
                 with: .color(color))
        ctx.fill(Path(roundedRect: CGRect(x: x + w * 0.18, y: y - w * 0.18, width: w * 0.44, height: w * 0.36),
                      cornerRadius: w * 0.18),
                 with: .color(color))
    }
}

private extension View {
    func heroSceneShadow() -> some View {
        shadow(color: Color.black.opacity(0.45), radius: 3, x: 0, y: 1)
    }
}

// MARK: - Aktywne skille na kafelku bohatera
struct ActiveSkillsStrip: View {
    @ObservedObject var vm: AppViewModel

    private struct Entry: Identifiable {
        let id: String
        let icon: String
        let left: TimeInterval
    }

    private static let catalog: [(key: String, icon: String)] = [
        ("TurboClean", "\u{26A1}"), ("GoldRush", "\u{1F4B0}"), ("FocusMaster", "\u{1F9E0}"),
        ("IronWill", "\u{1F6E1}"), ("LuckyStrike", "\u{1F340}"),
    ]

    private func entries(at now: Date) -> [Entry] {
        Self.catalog.compactMap { item in
            guard vm.profile.skills.contains(item.key),
                  let expiry = vm.profile.activeBoosts[item.key], expiry > now else { return nil }
            return Entry(id: item.key, icon: item.icon, left: expiry.timeIntervalSince(now))
        }
    }

    private static func format(_ t: TimeInterval) -> String {
        let total = max(0, Int(t))
        let h = total / 3600
        let m = (total % 3600) / 60
        return h > 0 ? "\(h) h \(m) min" : "\(max(m, 1)) min"
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let list = entries(at: context.date)
            if !list.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(list) { entry in
                        HStack(spacing: 4) {
                            Text(entry.icon).font(.caption2)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(entry.id)
                                    .font(.system(size: 10, weight: .bold))
                                Text(Self.format(entry.left))
                                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.black.opacity(0.35)))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(entry.id), pozostało \(Self.format(entry.left))")
                    }
                }
            }
        }
    }
}
