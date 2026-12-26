import SwiftUI

enum FocusSpace {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum FocusRadius {
    static let chip: CGFloat = 999
    static let control: CGFloat = 14
    static let card: CGFloat = 20
    static let sheet: CGFloat = 28
}

enum FocusType {
    static let display = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let screenTitle = Font.system(.title, design: .rounded).weight(.bold)
    static let section = Font.system(.headline, design: .rounded).weight(.bold)
    static let body = Font.body
    static let bodyStrong = Font.body.weight(.semibold)
    static let meta = Font.caption
    static let metaStrong = Font.caption.weight(.semibold)
    static let number = Font.system(.title2, design: .rounded).weight(.bold).monospacedDigit()
    static let button = Font.system(.headline, design: .rounded).weight(.bold)
}

enum FocusPalette {
    static let gold = Color(red: 0.93, green: 0.74, blue: 0.30)
    static let onGold = Color(red: 0.16, green: 0.10, blue: 0.02)

    static let canvas = adaptive(
        light: Color(red: 0.96, green: 0.96, blue: 0.97),
        dark: Color(red: 0.06, green: 0.06, blue: 0.08),
        fantasy: Color(red: 0.05, green: 0.03, blue: 0.10)
    )

    static let surface = adaptive(
        light: .white,
        dark: Color(red: 0.11, green: 0.11, blue: 0.13),
        fantasy: Color(red: 0.10, green: 0.07, blue: 0.16)
    )

    static let surfaceRaised = adaptive(
        light: Color(red: 0.98, green: 0.98, blue: 0.99),
        dark: Color(red: 0.15, green: 0.15, blue: 0.18),
        fantasy: Color(red: 0.14, green: 0.10, blue: 0.22)
    )

    static let text = adaptive(
        light: .black,
        dark: .white,
        fantasy: Color(red: 0.98, green: 0.95, blue: 0.88)
    )

    static let textSecondary = adaptive(
        light: Color(red: 0.32, green: 0.32, blue: 0.36),
        dark: Color(red: 0.78, green: 0.78, blue: 0.82),
        fantasy: Color(red: 0.78, green: 0.72, blue: 0.62)
    )

    static let border = adaptive(
        light: Color.black.opacity(0.08),
        dark: Color.white.opacity(0.10),
        fantasy: gold.opacity(0.34)
    )

    static let action = adaptive(
        light: Color(red: 0.13, green: 0.33, blue: 0.78),
        dark: Color(red: 0.43, green: 0.62, blue: 1.0),
        fantasy: gold
    )

    static let onAction = adaptive(
        light: .white,
        dark: Color(red: 0.04, green: 0.06, blue: 0.12),
        fantasy: onGold
    )

    static let success = adaptive(
        light: Color(red: 0.10, green: 0.55, blue: 0.32),
        dark: Color(red: 0.30, green: 0.82, blue: 0.55),
        fantasy: Color(red: 0.45, green: 0.78, blue: 0.46)
    )

    static let warning = adaptive(
        light: Color(red: 0.75, green: 0.42, blue: 0.03),
        dark: Color(red: 1.0, green: 0.70, blue: 0.25),
        fantasy: Color(red: 0.98, green: 0.68, blue: 0.25)
    )

    static let danger = adaptive(
        light: Color(red: 0.72, green: 0.12, blue: 0.16),
        dark: Color(red: 1.0, green: 0.36, blue: 0.38),
        fantasy: Color(red: 0.95, green: 0.34, blue: 0.30)
    )

    static let progressTrack = adaptive(
        light: Color.black.opacity(0.08),
        dark: Color.white.opacity(0.12),
        fantasy: Color.white.opacity(0.10)
    )

    private static func adaptive(light: Color, dark: Color, fantasy: Color) -> Color {
        Color(uiColor: UIColor { trait in
            if GameStore.shared.theme == .fantasy {
                return UIColor(fantasy)
            }
            return UIColor(trait.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

enum FocusCardEmphasis {
    case standard
    case primary
    case quiet
}

struct FocusCardModifier: ViewModifier {
    var accent: Color = FocusPalette.action
    var emphasis: FocusCardEmphasis = .standard

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(FocusSpace.l)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .fill(emphasis == .quiet ? FocusPalette.canvas : FocusPalette.surface)
                    .shadow(
                        color: emphasis == .primary ? accent.opacity(0.20) : Color.black.opacity(0.06),
                        radius: emphasis == .primary ? 16 : 8,
                        x: 0,
                        y: emphasis == .primary ? 8 : 3
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .strokeBorder(
                        emphasis == .primary ? accent.opacity(0.45) : FocusPalette.border,
                        lineWidth: 1
                    )
            }
    }
}

extension View {
    func focusCard(
        accent: Color = FocusPalette.action,
        emphasis: FocusCardEmphasis = .standard
    ) -> some View {
        modifier(FocusCardModifier(accent: accent, emphasis: emphasis))
    }
}

struct FocusPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FocusType.button)
            .foregroundStyle(FocusPalette.onAction)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, FocusSpace.l)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(FocusPalette.action)
            }
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}

struct FocusSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FocusType.metaStrong)
            .foregroundStyle(FocusPalette.text)
            .frame(minHeight: 44)
            .padding(.horizontal, FocusSpace.m)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(FocusPalette.surfaceRaised)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(FocusPalette.border, lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}
