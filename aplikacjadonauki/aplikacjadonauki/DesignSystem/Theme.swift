import SwiftUI

/// Jedno źródło tokenów wizualnych.
/// Nie zastępuje FocusPalette — opakowuje je w semantyczne nazwy.
enum Theme {

    // MARK: - Przestrzeń (skala 4/8)
    enum Space {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        /// Minimalny obszar dotykowy wg HIG.
        static let touch: CGFloat = 44
        /// Wysokość głównego przycisku akcji.
        static let primaryAction: CGFloat = 56
    }

    // MARK: - Promienie
    enum Radius {
        static let chip: CGFloat = 999
        static let control: CGFloat = 14
        static let card: CGFloat = 20
        static let sheet: CGFloat = 28
    }

    // MARK: - Typografia (Dynamic Type)
    enum Typo {
        static let display = Font.system(.largeTitle, design: .rounded).weight(.bold)
        static let screenTitle = Font.system(.title, design: .rounded).weight(.bold)
        static let title = Font.system(.title2, design: .rounded).weight(.bold)
        static let section = Font.system(.headline, design: .rounded).weight(.bold)
        static let body = Font.body
        static let bodyStrong = Font.body.weight(.semibold)
        static let meta = Font.caption
        static let metaStrong = Font.caption.weight(.semibold)
        static let number = Font.system(.title2, design: .rounded).weight(.bold).monospacedDigit()
        static let button = Font.system(.headline, design: .rounded).weight(.bold)
    }

    // MARK: - Kolory semantyczne
    enum Palette {
        static let canvas = FocusPalette.canvas
        static let surface = FocusPalette.surface
        static let raised = FocusPalette.surfaceRaised
        static let hero = FocusPalette.heroFill
        static let text = FocusPalette.text
        static let textSecondary = FocusPalette.textSecondary
        static let border = FocusPalette.border
        static let action = FocusPalette.action
        static let onAction = FocusPalette.onAction
        static let success = FocusPalette.success
        static let warning = FocusPalette.warning
        static let danger = FocusPalette.danger
        static let progressTrack = FocusPalette.progressTrack
    }

    // MARK: - Akcent
    /// Jedno źródło koloru akcentu: złoto w fantasy, wybrany kolor w standardzie.
    static func accent(_ name: String) -> Color {
        if GameStore.shared.theme == .fantasy {
            return FocusPalette.gold
        }
        return FocusPalette.brand(named: name)
    }

    // MARK: - Cienie
    enum Shadow {
        static let card = Color.black.opacity(0.06)
        static let raised = Color.black.opacity(0.12)
    }
}
