import SwiftUI

// MARK: - Motywy pod uwagę i pobudzenie

enum AppTheme: String, CaseIterable, Identifiable {
    case focus, calm, energy, night

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus:  return "Skupienie"
        case .calm:   return "Spokój"
        case .energy: return "Energia"
        case .night:  return "Noc"
        }
    }

    var subtitle: String {
        switch self {
        case .focus:  return "Mało bodźców, dużo kontrastu"
        case .calm:   return "Ciepłe kolory i wyłączony ruch"
        case .energy: return "Żywe akcenty, gdy potrzebujesz kopa"
        case .night:  return "Ciemno i cicho na wieczór"
        }
    }

    var icon: String {
        switch self {
        case .focus:  return "scope"
        case .calm:   return "leaf.fill"
        case .energy: return "bolt.fill"
        case .night:  return "moon.stars.fill"
        }
    }

    var accentName: String {
        switch self {
        case .focus:  return "Niebieski"
        case .calm:   return "Miętowy"
        case .energy: return "Pomarańczowy"
        case .night:  return "Indygo"
        }
    }

    /// Tryb spokojny włączony domyślnie dla motywów o niskiej stymulacji.
    var calmByDefault: Bool {
        switch self {
        case .focus, .calm, .night: return true
        case .energy:               return false
        }
    }

    var tint: Color {
        switch self {
        case .focus:  return .blue
        case .calm:   return .mint
        case .energy: return .orange
        case .night:  return .indigo
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [tint.opacity(0.85), tint],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Zastosowanie motywu

extension SettingsStore {
    func apply(_ theme: AppTheme) {
        accentColorName = theme.accentName
        UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
    }

    static var storedTheme: AppTheme {
        let raw = UserDefaults.standard.string(forKey: themeKey) ?? ""
        return AppTheme(rawValue: raw) ?? .focus
    }
}

private extension SettingsStore {
    static let themeKey = "app.theme"
}
