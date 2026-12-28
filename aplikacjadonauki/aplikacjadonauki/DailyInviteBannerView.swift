import SwiftUI

/// Poranne zaproszenie zamiast kary: jedna minuta zamiast utraty HP.
struct DailyInviteBannerView: View {
    var onStart: () -> Void = {}

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            Image(systemName: "sunrise.fill")
                .font(Theme.Typo.section)
                .foregroundStyle(Theme.Palette.action)

            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text("Zacznij od 1 minuty")
                    .font(Theme.Typo.bodyStrong)
                    .foregroundStyle(Theme.Palette.text)
                Text("Nowy dzień, nowa szansa. Jedno małe zadanie wystarczy.")
                    .font(Theme.Typo.meta)
                    .foregroundStyle(Theme.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(Theme.Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(.primary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Zacznij od 1 minuty. Nowy dzień, nowa szansa.")
    }
}
