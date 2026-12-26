import SwiftUI

struct PenaltyBannerView: View {
    let hpLost: Int

    var body: some View {
        HStack(spacing: FocusSpace.m) {
            Image(systemName: "sunrise.fill")
                .foregroundStyle(FocusPalette.action)
                .font(.title2)
            VStack(alignment: .leading, spacing: FocusSpace.xxs) {
                Text("Nowy dzień, nowy start")
                    .font(FocusType.section)
                    .foregroundStyle(FocusPalette.text)
                Text("Dziś wystarczy jedno małe zadanie. HP wraca z każdym questem. (Wczoraj: −\(hpLost) HP)")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .padding(FocusSpace.m)
        .background(RoundedRectangle(cornerRadius: FocusRadius.control).fill(FocusPalette.action.opacity(0.10)))
        .overlay(
            RoundedRectangle(cornerRadius: FocusRadius.control)
                .strokeBorder(FocusPalette.action.opacity(0.25), lineWidth: 1)
        )
    }
}
