import SwiftUI
import UIKit

// MARK: - Skala
enum DS {
    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }
    enum Radius {
        static let card: CGFloat = 20
        static let row: CGFloat = 14
        static let control: CGFloat = 12
    }
    enum Size {
        static let touch: CGFloat = 44
        static let primaryButton: CGFloat = 52
        static let rowMin: CGFloat = 64
    }
    enum Layout {
        static let readableWidth: CGFloat = 640
    }
}

// MARK: - Typografia (Dynamic Type, bez stałych rozmiarów i .caption2)
extension Font {
    static let dsTitle    = Font.title3.weight(.bold)
    static let dsHeadline = Font.headline
    static let dsBody     = Font.body
    static let dsLabel    = Font.subheadline.weight(.semibold)
    static let dsMeta     = Font.footnote
    static let dsNumber   = Font.system(.title3, design: .rounded).weight(.heavy).monospacedDigit()
}

// MARK: - Kolor pomocniczy
extension Color {
    init(light: Color, dark: Color) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }

    var dsLuminance: Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self)
            .resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
            .getRed(&r, green: &g, blue: &b, alpha: &a)
        func lin(_ c: CGFloat) -> Double {
            let v = Double(c)
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }

    /// Biały lub ciemny tekst — ten, który daje lepszy kontrast na tym kolorze.
    var dsReadableOn: Color {
        dsLuminance > 0.179 ? Color(red: 0.10, green: 0.07, blue: 0.16) : .white
    }
}

// MARK: - Paleta semantyczna
struct DSPalette {
    var fantasy: Bool
    var accent: Color
    var onAccent: Color
    var surface: Color
    var border: Color
    var track: Color
    var textPrimary: Color
    var textSecondary: Color
    var success: Color
    var info: Color
    var epic: Color
    var warning: Color
    var danger: Color

    static func resolve(accent: Color, fantasy: Bool) -> DSPalette {
        DSPalette(
            fantasy: fantasy,
            accent: accent,
            onAccent: accent.dsReadableOn,
            surface: fantasy
                ? Color(red: 0.14, green: 0.10, blue: 0.24)
                : Color(.secondarySystemGroupedBackground),
            border: fantasy ? FantasyPalette.gold.opacity(0.6) : Color(.separator),
            track: Color(.systemFill),
            textPrimary: .primary,
            textSecondary: .secondary,
            success: Color(light: Color(red: 0.00, green: 0.45, blue: 0.20), dark: Color(red: 0.35, green: 0.85, blue: 0.50)),
            info:    Color(light: Color(red: 0.00, green: 0.35, blue: 0.80), dark: Color(red: 0.45, green: 0.70, blue: 1.00)),
            epic:    Color(light: Color(red: 0.45, green: 0.15, blue: 0.70), dark: Color(red: 0.78, green: 0.58, blue: 1.00)),
            warning: Color(light: Color(red: 0.65, green: 0.35, blue: 0.00), dark: Color(red: 1.00, green: 0.75, blue: 0.30)),
            danger:  Color(light: Color(red: 0.75, green: 0.10, blue: 0.10), dark: Color(red: 1.00, green: 0.50, blue: 0.50))
        )
    }
}

private struct DSPaletteKey: EnvironmentKey {
    static let defaultValue = DSPalette.resolve(accent: .blue, fantasy: false)
}

extension EnvironmentValues {
    var dsPalette: DSPalette {
        get { self[DSPaletteKey.self] }
        set { self[DSPaletteKey.self] = newValue }
    }
}

/// Wstrzykuje paletę. `fantasy: nil` = czyta z GameStore (produkcja), wartość = nadpisanie (Previews).
struct DSThemeModifier: ViewModifier {
    var accent: Color
    var fantasy: Bool?
    @ObservedObject private var game = GameStore.shared

    func body(content: Content) -> some View {
        content.environment(
            \.dsPalette,
            DSPalette.resolve(accent: accent, fantasy: fantasy ?? (game.theme == .fantasy))
        )
    }
}

extension View {
    func dsTheme(accent: Color, fantasy: Bool? = nil) -> some View {
        modifier(DSThemeModifier(accent: accent, fantasy: fantasy))
    }
}

// MARK: - Karta
struct DSCardModifier: ViewModifier {
    enum Emphasis { case plain, highlight }
    var emphasis: Emphasis = .plain
    var padding: CGFloat = DS.Space.m
    @Environment(\.dsPalette) private var p
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
        content
            .padding(padding)
            .background(shape.fill(p.surface))
            .overlay(
                shape.strokeBorder(
                    emphasis == .highlight ? p.accent : p.border,
                    lineWidth: emphasis == .highlight || p.fantasy || contrast == .increased ? 1.5 : 1
                )
            )
    }
}

extension View {
    func dsCard(_ emphasis: DSCardModifier.Emphasis = .plain, padding: CGFloat = DS.Space.m) -> some View {
        modifier(DSCardModifier(emphasis: emphasis, padding: padding))
    }
}

// MARK: - Przyciski
struct DSPrimaryButtonStyle: ButtonStyle {
    var accent: Color
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dsHeadline)
            .foregroundStyle(accent.dsReadableOn)
            .frame(maxWidth: .infinity, minHeight: DS.Size.primaryButton)
            .padding(.horizontal, DS.Space.m)
            .background(RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous).fill(accent))
            .opacity(enabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: configuration.isPressed)
    }
}

struct DSSecondaryButtonStyle: ButtonStyle {
    var accent: Color
    @Environment(\.dsPalette) private var p
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dsLabel)
            .foregroundStyle(p.textPrimary)
            .frame(maxWidth: .infinity, minHeight: DS.Size.touch)
            .padding(.horizontal, DS.Space.s)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
                    .strokeBorder(accent, lineWidth: 1.5)
            )
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }
}

// MARK: - Pasek postępu
struct DSProgressBar: View {
    let value: Double
    let total: Double
    var label: String
    @Environment(\.dsPalette) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let f = total > 0 ? min(max(value / total, 0), 1) : 0
        Capsule()
            .fill(p.track)
            .frame(height: 10)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(p.accent).frame(width: g.size.width * f)
                }
            }
            .animation(reduceMotion ? nil : .snappy, value: f)
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue("\(Int(f * 100)) procent")
    }
}

// MARK: - Dekoracje (tryb spokojny + Reduce Motion w jednym miejscu)
struct DSDecorative: ViewModifier {
    @AppStorage(Calm.key) private var calm = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ViewBuilder
    func body(content: Content) -> some View {
        if !calm && !reduceMotion { content }
    }
}

extension View {
    /// Pokazuje widok tylko, gdy tryb spokojny jest wyłączony i Reduce Motion nie jest aktywne.
    func dsDecorative() -> some View { modifier(DSDecorative()) }
}
