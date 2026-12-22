import SwiftUI

enum FMSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum FMRadius {
    static let small: CGFloat = 12
    static let medium: CGFloat = 16
    static let large: CGFloat = 22
    static let pill: CGFloat = 999
}

enum FMFont {
    static func screenTitle() -> Font { .system(.largeTitle, design: .rounded, weight: .heavy) }
    static func sectionTitle() -> Font { .system(.title3, design: .rounded, weight: .bold) }
    static func cardTitle() -> Font { .system(.headline, design: .rounded, weight: .bold) }
    static func body() -> Font { .system(.body, design: .rounded, weight: .regular) }
    static func bodyStrong() -> Font { .system(.body, design: .rounded, weight: .semibold) }
    static func caption() -> Font { .system(.caption, design: .rounded, weight: .medium) }
    static func captionStrong() -> Font { .system(.caption, design: .rounded, weight: .bold) }
    static func number() -> Font { .system(.title2, design: .rounded, weight: .heavy) }
    static func bigNumber() -> Font { .system(.largeTitle, design: .rounded, weight: .black) }
}

enum FMTheme {
    static let background = Color(.systemGroupedBackground)
    static let surface = Color(.secondarySystemGroupedBackground)
    static let elevated = Color(.tertiarySystemGroupedBackground)
    static let hairline = Color(.separator).opacity(0.55)
    static let primaryText = Color(.label)
    static let secondaryText = Color(.secondaryLabel)
    static let tertiaryText = Color(.tertiaryLabel)

    static func fantasySurface(_ enabled: Bool) -> Color {
        enabled ? Color(red: 0.14, green: 0.10, blue: 0.24).opacity(0.96) : surface
    }

    static func fantasyBorder(_ enabled: Bool, accent: Color) -> Color {
        enabled ? Color(red: 0.86, green: 0.68, blue: 0.28).opacity(0.55) : accent.opacity(0.24)
    }
}

enum FMRarity: String, CaseIterable {
    case common = "Zwykłe"
    case rare = "Rzadkie"
    case epic = "Epickie"
    case legendary = "Legendarne"

    var color: Color {
        switch self {
        case .common: return .green
        case .rare: return .blue
        case .epic: return .purple
        case .legendary: return .orange
        }
    }

    var symbol: String {
        switch self {
        case .common: return "circle.fill"
        case .rare: return "diamond.fill"
        case .epic: return "star.fill"
        case .legendary: return "crown.fill"
        }
    }
}

struct FMCardModifier: ViewModifier {
    var accent: Color
    var padding: CGFloat
    @ObservedObject private var game = GameStore.shared

    func body(content: Content) -> some View {
        let fantasy = game.theme == .fantasy

        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: FMRadius.large, style: .continuous)
                    .fill(FMTheme.fantasySurface(fantasy))
                    .shadow(color: fantasy ? accent.opacity(0.18) : Color.black.opacity(0.06), radius: 12, x: 0, y: 5)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FMRadius.large, style: .continuous)
                    .strokeBorder(FMTheme.fantasyBorder(fantasy, accent: accent), lineWidth: fantasy ? 1.5 : 1)
            }
    }
}

extension View {
    func fmCard(accent: Color = .blue, padding: CGFloat = FMSpacing.md) -> some View {
        modifier(FMCardModifier(accent: accent, padding: padding))
    }
}

struct FMProgressBar: View {
    let value: Double
    let total: Double
    let tint: Color
    var height: CGFloat = 10
    var label: String? = nil

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FMSpacing.xxs) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemFill))
                    Capsule()
                        .fill(LinearGradient(colors: [tint, tint.opacity(0.72)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(height, geo.size.width * progress))
                        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: progress)
                }
            }
            .frame(height: height)

            if let label {
                Text(label).font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label ?? "Postęp")
        .accessibilityValue("\(Int(progress * 100)) procent")
    }
}

struct FMPrimaryButtonStyle: ButtonStyle {
    var tint: Color = .blue

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FMFont.bodyStrong())
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, FMSpacing.md)
            .background { RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous).fill(tint.gradient) }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct FMSecondaryButtonStyle: ButtonStyle {
    var tint: Color = .blue

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FMFont.bodyStrong())
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, FMSpacing.md)
            .background { RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous).fill(tint.opacity(0.12)) }
            .overlay { RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous).strokeBorder(tint.opacity(0.35), lineWidth: 1) }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct FMIconButton: View {
    let systemName: String
    let label: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tint.gradient))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

struct FMSectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var tint: Color = .blue
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: FMSpacing.xs) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 24, height: 24)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(FMFont.sectionTitle()).foregroundStyle(FMTheme.primaryText)
                if let subtitle {
                    Text(subtitle).font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                }
            }

            Spacer(minLength: FMSpacing.xs)

            if let trailing {
                Text(trailing)
                    .font(FMFont.captionStrong())
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(tint.opacity(0.12)))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct FMRarityBadge: View {
    let rarity: FMRarity
    var compact = false

    var body: some View {
        HStack(spacing: 5) {
            FMRarityGlyph(rarity: rarity, size: compact ? 14 : 18)
            Text(rarity.rawValue)
                .font(compact ? FMFont.captionStrong() : FMFont.caption())
                .foregroundStyle(FMTheme.primaryText)
        }
        .padding(.horizontal, compact ? 7 : 9)
        .padding(.vertical, compact ? 3 : 5)
        .background(Capsule().fill(rarity.color.opacity(0.16)))
        .overlay(Capsule().strokeBorder(rarity.color.opacity(0.35), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rzadkość: \(rarity.rawValue)")
    }
}

enum FMStateKind { case loading, empty, error, success }

struct FMStateView: View {
    let kind: FMStateKind
    let title: String
    let message: String
    var actionTitle: String? = nil
    var accent: Color = .blue
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: FMSpacing.md) {
            stateArtwork
                .frame(width: 148, height: 116)
                .accessibilityHidden(true)

            VStack(spacing: FMSpacing.xs) {
                Text(title)
                    .font(FMFont.sectionTitle())
                    .foregroundStyle(FMTheme.primaryText)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(FMFont.body())
                    .foregroundStyle(FMTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(FMPrimaryButtonStyle(tint: accent))
                    .frame(maxWidth: 280)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, FMSpacing.xxl)
        .padding(.horizontal, FMSpacing.lg)
        .fmCard(accent: accent, padding: FMSpacing.lg)
    }

    @ViewBuilder
    private var stateArtwork: some View {
        switch kind {
        case .loading:
            VStack(spacing: FMSpacing.sm) {
                ProgressView().controlSize(.large).tint(accent)
                Text("Ładowanie...").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
            }
        case .empty:
            FMEmptyIllustration(kind: .emptyChest, accent: accent)
        case .error:
            FMEmptyIllustration(kind: .brokenMap, accent: .red)
        case .success:
            FMEmptyIllustration(kind: .trophy, accent: .orange)
        }
    }
}

struct FMStatPill: View {
    let icon: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        HStack(spacing: FMSpacing.xs) {
            Image(systemName: icon)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(Circle().fill(tint.opacity(0.14)))

            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(FMFont.captionStrong()).foregroundStyle(FMTheme.primaryText).monospacedDigit()
                Text(label).font(.system(.caption2, design: .rounded)).foregroundStyle(FMTheme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: FMRadius.small).fill(tint.opacity(0.08)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
    }
}
