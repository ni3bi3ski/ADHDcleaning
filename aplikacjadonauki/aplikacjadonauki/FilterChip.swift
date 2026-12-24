import SwiftUI

struct FilterChip: View {
    let label: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.caption.weight(.semibold))
                Text(label).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isSelected ? Color.white : color)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    Image("kenneyButtonBlue")
                        .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
                } else {
                    Capsule().fill(color.opacity(0.12))
                }
            }
            .clipShape(Capsule())
            .shadow(color: isSelected ? color.opacity(0.35) : Color.clear, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(KenneyPressStyle())
        .animation(.snappy, value: isSelected)
    }
}
