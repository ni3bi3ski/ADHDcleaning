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
    static let heroNumber = Font.system(size: 54, weight: .heavy, design: .rounded).monospacedDigit()
    static let button = Font.system(.headline, design: .rounded).weight(.bold)
}

// MARK: - Dopamine: paleta, tło i dekoracje
enum Dopamine {
    static func rgb(_ hex: UInt32, _ opacity: Double = 1) -> Color {
        Color(.sRGB,
              red: Double((hex >> 16) & 0xFF) / 255,
              green: Double((hex >> 8) & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255,
              opacity: opacity)
    }

    static let candy = rgb(0xFF4F9A)
    static let tangerine = rgb(0xFF8A1F)
    static let lemon = rgb(0xFFE14D)
    static let cobalt = rgb(0x2F4BFF)
    static let mint = rgb(0x7FE0B5)

    static let butter = rgb(0xFFE9A8)
    static let blush = rgb(0xFFC9DE)
    static let periwinkle = rgb(0xBFD0FF)
    static let ink = rgb(0x1B1340)

    static func isDark(_ scheme: ColorScheme) -> Bool {
        scheme == .dark || GameStore.shared.theme == .fantasy
    }

    static func cardFill(_ scheme: ColorScheme) -> Color {
        isDark(scheme) ? rgb(0x241A4A) : rgb(0xFFFBF2)
    }
}

struct DopamineBackground: View {
    var accent: Color = Dopamine.cobalt

    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var game = GameStore.shared

    private var dark: Bool { scheme == .dark || game.theme == .fantasy }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Dopamine.rgb(0x1B1340), Dopamine.rgb(0x2B1B5E), Dopamine.rgb(0x3A1B52)]
                    : [Dopamine.butter, Dopamine.blush, Dopamine.periwinkle],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Dopamine.mint.opacity(dark ? 0.18 : 0.55))
                        .frame(width: 260, height: 260)
                        .blur(radius: 50)
                        .position(x: geo.size.width * 0.9, y: 120)
                    Circle()
                        .fill(Dopamine.tangerine.opacity(dark ? 0.16 : 0.35))
                        .frame(width: 300, height: 300)
                        .blur(radius: 60)
                        .position(x: 0, y: geo.size.height * 0.55)
                    Circle()
                        .fill(Dopamine.candy.opacity(dark ? 0.14 : 0.28))
                        .frame(width: 280, height: 280)
                        .blur(radius: 60)
                        .position(x: geo.size.width * 0.85, y: geo.size.height * 0.9)
                }
            }
            PixelConfetti(dark: dark)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct PixelConfetti: View {
    var dark: Bool

    private let colors: [Color] = [
        Dopamine.candy, Dopamine.tangerine, Dopamine.lemon, Dopamine.cobalt, Dopamine.mint
    ]

    var body: some View {
        Canvas { ctx, size in
            let w = Double(size.width)
            let h = Double(size.height)
            for i in 0..<40 {
                let a = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                let b = abs(sin(Double(i) * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
                let leftSide = i % 2 == 0
                let rawX = leftSide ? a * 0.07 * w : w * (0.93 + a * 0.07)
                let x = (rawX / 4).rounded(.down) * 4
                let y = (b * h / 4).rounded(.down) * 4
                let color = colors[i % colors.count].opacity(dark ? 0.35 : 0.55)
                if i % 7 == 0 {
                    let u: Double = 4
                    ctx.fill(Path(CGRect(x: x, y: y - u, width: u, height: u * 3)), with: .color(color))
                    ctx.fill(Path(CGRect(x: x - u, y: y, width: u * 3, height: u)), with: .color(color))
                } else {
                    let s: Double = i % 4 == 0 ? 8 : 5
                    ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)), with: .color(color))
                }
            }
            let cloud = Color.white.opacity(dark ? 0.06 : 0.55)
            for (cx, cy) in [(0.06, 0.06), (0.74, 0.04)] {
                let x = w * cx
                let y = h * cy
                ctx.fill(Path(CGRect(x: x + 8, y: y, width: 40, height: 8)), with: .color(cloud))
                ctx.fill(Path(CGRect(x: x, y: y + 8, width: 64, height: 8)), with: .color(cloud))
                ctx.fill(Path(CGRect(x: x + 16, y: y - 8, width: 24, height: 8)), with: .color(cloud))
            }
        }
    }
}

enum FocusPalette {
    static let gold = Color(red: 0.93, green: 0.74, blue: 0.30)
    static let onGold = Color(red: 0.16, green: 0.10, blue: 0.02)

    static let canvas = adaptive(
        light: Dopamine.rgb(0xFFF1DC),
        dark: Color(red: 0.06, green: 0.06, blue: 0.08),
        fantasy: Color(red: 0.05, green: 0.03, blue: 0.10)
    )

    static let surface = adaptive(
        light: Dopamine.rgb(0xFFFBF2),
        dark: Color(red: 0.11, green: 0.11, blue: 0.13),
        fantasy: Color(red: 0.10, green: 0.07, blue: 0.16)
    )

    static let surfaceRaised = adaptive(
        light: Dopamine.rgb(0xFFF3E0),
        dark: Color(red: 0.15, green: 0.15, blue: 0.18),
        fantasy: Color(red: 0.14, green: 0.10, blue: 0.22)
    )

    static let heroFill = adaptive(
        light: Dopamine.rgb(0xFFF0B0),
        dark: Color(red: 0.15, green: 0.15, blue: 0.18),
        fantasy: Color(red: 0.14, green: 0.10, blue: 0.22)
    )

    static let text = adaptive(
        light: Dopamine.ink,
        dark: .white,
        fantasy: Color(red: 0.98, green: 0.95, blue: 0.88)
    )

    static let textSecondary = adaptive(
        light: Dopamine.rgb(0x4A4270),
        dark: Color(red: 0.78, green: 0.78, blue: 0.82),
        fantasy: Color(red: 0.82, green: 0.77, blue: 0.68)
    )

    static let border = adaptive(
        light: Dopamine.ink.opacity(0.14),
        dark: Color.white.opacity(0.10),
        fantasy: gold.opacity(0.34)
    )

    static let action = adaptive(
        light: Dopamine.cobalt,
        dark: Color(red: 0.43, green: 0.62, blue: 1.0),
        fantasy: gold
    )

    static let onAction = adaptive(
        light: .white,
        dark: Color(red: 0.04, green: 0.06, blue: 0.12),
        fantasy: onGold
    )

    static let success = adaptive(
        light: Color(red: 0.04, green: 0.48, blue: 0.29),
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
        light: Dopamine.ink.opacity(0.10),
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

    private var fill: Color {
        switch emphasis {
        case .primary: return FocusPalette.heroFill
        case .quiet:   return FocusPalette.canvas
        case .standard: return FocusPalette.surface
        }
    }

    func body(content: Content) -> some View {
        content
            .padding(FocusSpace.l)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .fill(fill)
                    .shadow(
                        color: emphasis == .primary ? accent.opacity(0.25) : Color.black.opacity(0.08),
                        radius: emphasis == .primary ? 16 : 8,
                        x: 0,
                        y: emphasis == .primary ? 8 : 3
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .strokeBorder(
                        emphasis == .primary ? accent.opacity(0.55) : FocusPalette.border,
                        lineWidth: emphasis == .primary ? 1.5 : 1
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

/// Kolorowy przycisk drugorzędny: pastelowe tło i zawsze ciemny granatowy tekst (kontrast ponad 4,5:1).
struct FocusTintedButtonStyle: ButtonStyle {
    var tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FocusType.metaStrong)
            .foregroundStyle(Dopamine.ink)
            .frame(minHeight: 44)
            .padding(.horizontal, FocusSpace.m)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(tint)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(Dopamine.ink.opacity(0.18), lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}

// MARK: - Gradienty poziomów
enum LevelPalette {
    static let novice     = [Dopamine.cobalt, Dopamine.mint]
    static let apprentice = [Dopamine.mint, Dopamine.mint.opacity(0.7)]
    static let adept      = [Dopamine.candy, Dopamine.cobalt]
    static let expert     = [Dopamine.tangerine, Dopamine.lemon]
    static let master     = [Dopamine.candy, Dopamine.tangerine]
    static let legend     = [Dopamine.lemon, Dopamine.tangerine]
}
