import SwiftUI

/// Wspólna karta aplikacji. Zastępuje kolejne warianty `.card`, `.focusCard`, `.kenneyCard`.
struct CardStyle: ViewModifier {

    enum Emphasis {
        /// Zwykła karta listy.
        case standard
        /// Karta jednej akcji na ekran (np. „TERAZ”).
        case primary
        /// Karta pomocnicza, bez cienia.
        case quiet
    }

    var emphasis: Emphasis = .standard
    var accent: Color = Theme.Palette.action

    private var fill: Color {
        switch emphasis {
        case .primary: return Theme.Palette.hero
        case .quiet:   return Theme.Palette.canvas
        case .standard: return Theme.Palette.surface
        }
    }

    private var stroke: Color {
        emphasis == .primary ? accent.opacity(0.55) : Theme.Palette.border
    }

    func body(content: Content) -> some View {
        content
            .padding(Theme.Space.l)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(fill)
                    .shadow(
                        color: emphasis == .primary
                            ? accent.opacity(0.22)
                            : Theme.Shadow.card,
                        radius: emphasis == .primary ? 16 : 8,
                        x: 0,
                        y: emphasis == .primary ? 8 : 3
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(stroke, lineWidth: emphasis == .primary ? 1.5 : 1)
            }
    }
}

extension View {
    /// Nowa karta. Nazwa `appCard` unika kolizji z istniejącym `.card(accent:padding:)`.
    func appCard(
        _ emphasis: CardStyle.Emphasis = .standard,
        accent: Color = Theme.Palette.action
    ) -> some View {
        modifier(CardStyle(emphasis: emphasis, accent: accent))
    }
}

#Preview("Warianty karty") {
    ScrollView {
        VStack(spacing: Theme.Space.m) {
            Text("Primary").frame(maxWidth: .infinity, alignment: .leading)
                .appCard(.primary)
            Text("Standard").frame(maxWidth: .infinity, alignment: .leading)
                .appCard(.standard)
            Text("Quiet").frame(maxWidth: .infinity, alignment: .leading)
                .appCard(.quiet)
        }
        .padding()
    }
    .background(Theme.Palette.canvas)
}
