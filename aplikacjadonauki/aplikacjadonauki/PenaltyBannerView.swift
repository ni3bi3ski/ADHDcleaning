import SwiftUI

struct PenaltyBannerView: View {
    let hpLost: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "sunrise.fill")
                .foregroundColor(.blue)
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text("Nowy dzień, nowy start 🌱")
                    .font(.headline).bold()
                Text("Wczoraj zabrakło kilku zadań (−\(hpLost) HP). Dziś możesz zacząć od najmniejszego.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.blue.opacity(0.1)))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.blue.opacity(0.25), lineWidth: 1)
        )
    }
}
