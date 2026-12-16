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

