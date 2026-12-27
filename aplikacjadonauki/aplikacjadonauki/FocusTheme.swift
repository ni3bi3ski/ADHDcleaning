import SwiftUI

extension FocusSpace {
    static let touch: CGFloat = 44
    static let primaryAction: CGFloat = 56
}

extension FocusRadius {
    static let hero: CGFloat = 24
}

extension FocusType {
    static let taskTitle = Font.system(.title3, design: .rounded).weight(.semibold)
}

extension FocusPalette {
    static func brand(named name: String) -> Color {
        switch name.lowercased() {
        case "niebieski", "blue": return .blue
        case "fioletowy", "purple": return .purple
        case "różowy", "pink": return .pink
        case "czerwony", "red": return .red
        case "pomarańczowy", "orange": return .orange
        case "żółty", "yellow": return .yellow
        case "zielony", "green": return .green
        case "miętowy", "mint": return .mint
        case "turkusowy", "teal": return .teal
        case "indygo", "indigo": return .indigo
        default: return .blue
        }
    }

    static func fantasyAccent(named name: String) -> Color {
        let base = UIColor(brand(named: name))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        base.getRed(&r, green: &g, blue: &b, alpha: &a)

        let goldUI = UIColor(gold)
        var gr: CGFloat = 0, gg: CGFloat = 0, gb: CGFloat = 0, ga: CGFloat = 0
        goldUI.getRed(&gr, green: &gg, blue: &gb, alpha: &ga)

        let t: CGFloat = 0.25
        return Color(
            red: Double(r + (gr - r) * t),
            green: Double(g + (gg - g) * t),
            blue: Double(b + (gb - b) * t)
        )
    }
}

enum FocusAccent {
    static func color(for name: String) -> Color {
        if GameStore.shared.theme == .fantasy {
            return FocusPalette.fantasyAccent(named: name)
        }
        return FocusPalette.brand(named: name)
    }
}

struct FocusMotion {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var cardSpring: Animation { reduceMotion ? .linear(duration: 0) : .snappy }

    var celebration: Animation {
        reduceMotion ? .linear(duration: 0) : .spring(response: 0.4, dampingFraction: 0.8)
    }

    var decorationsEnabled: Bool { !reduceMotion }
}

extension FocusPalette {
    static let textSecondaryFantasyLift = Color(red: 0.86, green: 0.82, blue: 0.74)

    static let goldTitle = Color(red: 0.86, green: 0.71, blue: 0.26)
    static let goldTitleLight = Color(red: 0.97, green: 0.88, blue: 0.58)
    static let titleBackdrop: [Color] = [
        Color(red: 0.05, green: 0.05, blue: 0.07),
        Color(red: 0.11, green: 0.10, blue: 0.14)
    ]
}

// MARK: - Gradienty poziomów
extension FocusPalette {
    static let masterGoldDeep = Color(red: 0.55, green: 0.35, blue: 0.0)
    static let masterGoldLight = Color(red: 0.80, green: 0.55, blue: 0.0)

    static func levelGradient(_ level: Int) -> [Color] {
        if level >= 10 { return [masterGoldDeep, masterGoldLight] }
        switch level {
        case 1...2:
            return [Color(red: 0.18, green: 0.48, blue: 0.90),
                    Color(red: 0.10, green: 0.72, blue: 0.85)]
        case 3...4:
            return [Color(red: 0.30, green: 0.70, blue: 0.40),
                    Color(red: 0.10, green: 0.85, blue: 0.65)]
        case 5...6:
            return [Color(red: 0.60, green: 0.20, blue: 0.90),
                    Color(red: 0.30, green: 0.50, blue: 1.00)]
        case 7...8:
            return [Color(red: 0.90, green: 0.35, blue: 0.20),
                    Color(red: 1.00, green: 0.65, blue: 0.10)]
        case 9:
            return [Color(red: 0.85, green: 0.10, blue: 0.50),
                    Color(red: 0.95, green: 0.40, blue: 0.10)]
        default:
            return [.yellow, .orange]
        }
    }
}
