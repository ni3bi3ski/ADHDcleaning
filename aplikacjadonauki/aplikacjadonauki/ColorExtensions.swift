import SwiftUI

extension Color {
    /// Appkowe kolory po nazwie (Achievement.color, TaskCategory.colorName)
    static func appColor(named name: String) -> Color {
        switch name {
        case "red":     return .red
        case "orange":  return .orange
        case "yellow":  return .yellow
        case "green":   return .green
        case "mint":    return .mint
        case "teal":    return .teal
        case "cyan":    return .cyan
        case "blue":    return .blue
        case "indigo":  return .indigo
        case "purple":  return .purple
        case "pink":    return .pink
        case "gray":    return .gray
        default:        return .accentColor
        }
    }

    /// Inicjalizator z hex
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        let scanner = Scanner(string: hex)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: "#")
        var value: UInt64 = 0
        guard scanner.scanHexInt64(&value) else { return nil }
        let r = Double((value >> 16) & 0xff) / 255.0
        let g = Double((value >> 8)  & 0xff) / 255.0
        let b = Double(value & 0xff)          / 255.0
        self = Color(red: r, green: g, blue: b)
    }
}

extension TaskFrequency {
    var swiftUIColor: Color {
        switch self {
        case .daily:   return Color.appColor(named: "orange")
        case .weekly:  return Color.appColor(named: "blue")
        case .monthly: return Color.appColor(named: "purple")
        }
    }
}

// NOWE – dla WeeklyChallengeCardView
extension TaskCategory {
    var swiftUIColor: Color {
        Color.appColor(named: colorName)
    }
}

extension Achievement {
    var swiftUIColor: Color {
        Color.appColor(named: color)
    }
}

// MARK: - Design system

struct GameHUD: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().stroke(accent.opacity(0.2), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: vm.isMasterLevel ? 1 : vm.levelProgress)
                    .stroke(
                        LinearGradient(colors: [accent, accent.opacity(0.6)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: vm.levelProgress)
                Text("\(vm.level)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .contentTransition(.numericText())
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                hudBar(value: Double(vm.playerHP) / 100,
                       color: vm.playerHP < 30 ? .red : .green,
                       icon: "heart.fill",
                       text: "\(vm.playerHP)")
                hudBar(value: vm.isMasterLevel ? 1 : vm.levelProgress,
                       color: .blue,
                       icon: "bolt.fill",
                       text: vm.isMasterLevel ? "MAX" : "\(Int(Double(vm.xpForNextLevel) * vm.levelProgress))/\(vm.xpForNextLevel)")
            }

            hudChip(icon: "🪙", text: "\(vm.gold)", color: .yellow)
                .animation(.snappy, value: vm.gold)
            hudChip(icon: "🔥", text: "\(vm.streak)", color: .orange)
                .animation(.snappy, value: vm.streak)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .top)
        .overlay(alignment: .bottom) { Divider() }
    }

    private func hudBar(value: Double, color: Color, icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 12)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemFill))
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * CGFloat(max(0, min(1, value))))
                        .animation(.spring(response: 0.5), value: value)
                }
            }
            .frame(height: 8)
            Text(text)
                .font(.system(size: 10, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .trailing)
        }
    }

    private func hudChip(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Text(icon).font(.system(size: 13))
            Text(text)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.14)))
    }
}

struct TitleScreenView: View {
    let name: String
    let level: Int
    let streak: Int
    let onStart: () -> Void

    @State private var appear = false
    @State private var float = false
    @State private var blink = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.07, green: 0.09, blue: 0.25),
                         Color(red: 0.32, green: 0.12, blue: 0.50),
                         Color(red: 0.90, green: 0.40, blue: 0.30)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            SparkleField(color: .white)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                Text("🧹")
                    .font(.system(size: 96))
                    .rotationEffect(.degrees(float ? 8 : -8))
                    .offset(y: float ? -10 : 10)
                    .shadow(color: Color.yellow.opacity(0.6), radius: 24)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: float)

                VStack(spacing: 4) {
                    Text("MISTRZ")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .tracking(8)
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text("CZYSTOŚCI")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.yellow, .orange],
                                                        startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color.orange.opacity(0.6), radius: 12)
                }

                Text("Zamień sprzątanie w grę")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.75))

                Spacer()

                VStack(spacing: 10) {
                    Text("Witaj, \(name)!")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.white)
                    HStack(spacing: 10) {
                        titleChip("⭐️ Poziom \(level)")
                        titleChip("🔥 Seria \(streak) tyg.")
                    }
                }

                Text("DOTKNIJ, ABY ZACZĄĆ")
                    .font(.footnote.weight(.heavy))
                    .tracking(3)
                    .foregroundStyle(Color.white)
                    .opacity(blink ? 1 : 0.35)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: blink)
                    .padding(.bottom, 50)
            }
            .opacity(appear ? 1 : 0)
            .scaleEffect(appear ? 1 : 0.92)
            .animation(.easeOut(duration: 0.8), value: appear)
        }
        .contentShape(Rectangle())
        .onTapGesture { onStart() }
        .onAppear {
            appear = true
            float = true
            blink = true
        }
    }

    private func titleChip(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.bold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.15)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
    }
}

struct PulseRing: View {
    var color: Color
    @State private var animate = false
    var body: some View {
        Circle()
            .stroke(color.opacity(0.55), lineWidth: 3)
            .scaleEffect(animate ? 1.55 : 1)
            .opacity(animate ? 0 : 0.8)
            .animation(.easeOut(duration: 1.8).repeatForever(autoreverses: false), value: animate)
            .onAppear { animate = true }
    }
}

struct SparkleField: View {
    var color: Color
    @State private var on = false

    private struct Spot {
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let delay: Double
    }

    private let spots: [Spot] = [
        Spot(x: 0.10, y: 70,  size: 11, delay: 0.0),
        Spot(x: 0.86, y: 90,  size: 15, delay: 0.4),
        Spot(x: 0.52, y: 58,  size: 9,  delay: 0.8),
        Spot(x: 0.28, y: 170, size: 10, delay: 1.2),
        Spot(x: 0.93, y: 230, size: 9,  delay: 0.2),
        Spot(x: 0.06, y: 290, size: 13, delay: 0.6),
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(spots.indices, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: spots[i].size))
                    .foregroundStyle(color.opacity(0.6))
                    .scaleEffect(on ? 1.2 : 0.55)
                    .opacity(on ? 1 : 0.2)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true).delay(spots[i].delay), value: on)
                    .position(x: geo.size.width * spots[i].x, y: spots[i].y)
            }
        }
        .allowsHitTesting(false)
        .onAppear { on = true }
    }
}

struct MascotView: View {
    let emoji: String
    let message: String
    var accent: Color = .blue
    @State private var bob = false

    var body: some View {
        HStack(spacing: 14) {
            Text(emoji)
                .font(.system(size: 44))
                .offset(y: bob ? -5 : 5)
                .rotationEffect(.degrees(bob ? -5 : 5))
                .animation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true), value: bob)
                .frame(width: 66, height: 66)
                .background(Circle().fill(accent.opacity(0.15)))

            Text(message)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(accent.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(accent.opacity(0.22), lineWidth: 1)
                )
                .animation(.snappy, value: message)
        }
        .onAppear { bob = true }
    }
}

struct GainPop: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let dx: CGFloat
}

private struct GainPopLabel: View {
    let pop: GainPop
    @State private var up = false
    var body: some View {
        Text(pop.text)
            .font(.headline.weight(.heavy))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(pop.color.gradient))
            .shadow(color: pop.color.opacity(0.45), radius: 8, x: 0, y: 4)
            .scaleEffect(up ? 1.1 : 0.8)
            .offset(x: pop.dx, y: up ? -120 : 0)
            .opacity(up ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 1.3)) { up = true }
            }
    }
}

struct GainPopOverlay: View {
    let experience: Int
    let gold: Int
    @State private var pops: [GainPop] = []

    var body: some View {
        ZStack {
            ForEach(pops) { pop in
                GainPopLabel(pop: pop)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: experience) { old, new in
            if new > old { add("+\(new - old) XP", .blue, -62) }
        }
        .onChange(of: gold) { old, new in
            if new > old { add("+\(new - old) 🪙", .orange, 62) }
        }
    }

    private func add(_ text: String, _ color: Color, _ dx: CGFloat) {
        let pop = GainPop(text: text, color: color, dx: dx)
        pops.append(pop)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            pops.removeAll { $0.id == pop.id }
        }
    }
}

struct AppBackground: View {
    var accent: Color = .blue
    var body: some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground)
            LinearGradient(
                colors: [accent.opacity(0.24), accent.opacity(0.06), .clear],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 380)
            Circle()
                .fill(accent.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 60)
                .offset(x: 130, y: -110)
        }
        .ignoresSafeArea()
    }
}

struct CardModifier: ViewModifier {
    var accent: Color
    var padding: CGFloat
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: accent.opacity(0.14), radius: 12, x: 0, y: 5)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(accent.opacity(0.18), lineWidth: 1)
            )
    }
}

extension View {
    func card(accent: Color = .gray, padding: CGFloat = 16) -> some View {
        modifier(CardModifier(accent: accent, padding: padding))
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct ConfettiBurst: View {
    let trigger: Int
    @State private var phase = 0

    private struct Piece {
        let angle: Double
        let distance: CGFloat
        let color: Color
        let size: CGFloat
    }

    private let pieces: [Piece] = {
        let colors: [Color] = [.red, .orange, .yellow, .green, .mint, .blue, .purple, .pink]
        return (0..<30).map { i in
            Piece(angle: Double(i) / 30.0 * 2 * Double.pi,
                  distance: CGFloat.random(in: 80...170),
                  color: colors[i % colors.count],
                  size: CGFloat.random(in: 6...10))
        }
    }()

    var body: some View {
        ZStack {
            ForEach(pieces.indices, id: \.self) { i in
                let p = pieces[i]
                RoundedRectangle(cornerRadius: 2)
                    .fill(p.color)
                    .frame(width: p.size, height: p.size * 1.6)
                    .rotationEffect(.degrees(phase == 2 ? Double(i) * 47 : 0))
                    .offset(x: phase == 2 ? CGFloat(cos(p.angle)) * p.distance : 0,
                            y: phase == 2 ? CGFloat(sin(p.angle)) * p.distance + 50 : 0)
                    .opacity(phase == 1 ? 1 : 0)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                withAnimation(.easeOut(duration: 1.0)) { phase = 2 }
            }
        }
    }
}

