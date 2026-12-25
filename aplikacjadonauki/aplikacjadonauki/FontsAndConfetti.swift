import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Czcionka w motywie Fantasy
enum FantasyFont: String, CaseIterable, Identifiable {
    case standard, serif, rounded, mono
    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standardowa"
        case .serif:    return "Szeryfowa (dawna)"
        case .rounded:  return "Zaokrąglona"
        case .mono:     return "Maszynowa"
        }
    }

    var design: Font.Design {
        switch self {
        case .standard: return .default
        case .serif:    return .serif
        case .rounded:  return .rounded
        case .mono:     return .monospaced
        }
    }
}

struct FantasyFontSection: View {
    @AppStorage("fantasy.font") private var choice = FantasyFont.standard.rawValue

    var body: some View {
        Section {
            Picker("Czcionka", selection: $choice) {
                ForEach(FantasyFont.allCases) { f in
                    Text(f.title).tag(f.rawValue)
                }
            }
            Text("Bohater ratuje królestwo przed kurzem")
                .font(.system(.body, design: (FantasyFont(rawValue: choice) ?? .standard).design))
        } header: {
            Text("Czcionka w motywie Fantasy")
        } footer: {
            Text("Zmiana działa tylko w motywie Fantasy.")
        }
    }
}

struct ConfettiBurst: View {
    let trigger: Int
    @State private var phase = 0
    @AppStorage(Calm.key) private var calm = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
            guard !calm, !reduceMotion else { return }
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                withAnimation(.easeOut(duration: 1.0)) { phase = 2 }
            }
        }
    }
}
