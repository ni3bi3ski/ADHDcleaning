import SwiftUI

struct StatCardView: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: FMSpace.s) {
            Rectangle().fill(color).frame(height: 4)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(FMColor.secondaryText)
                .multilineTextAlignment(.center)
            Text(value)
                .font(FMFont.number)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .fmPanel(accent: color, padding: FMSpace.m)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack { StatCardView(title: "Zadania", value: "128", color: .blue)
             StatCardView(title: "Seria", value: "7", color: .orange) }
        .padding()
}
