import SwiftUI

struct PenaltyBannerView: View {
    let hpLost: Int

    @Environment(\.dsPalette) private var p

    var body: some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: "battery.25")
                .font(.title3)
                .foregroundStyle(p.warning)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Energia spadła o \(hpLost) HP")
                    .font(.dsLabel)
                Text("Zaległe zadania kosztowały trochę energii. Jutro wystarczy jedno małe zadanie, żeby ruszyć dalej.")
                    .font(.dsMeta)
                    .foregroundStyle(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .dsCard(padding: DS.Space.s)
        .accessibilityElement(children: .combine)
    }
}
