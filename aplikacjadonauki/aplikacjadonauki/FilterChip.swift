import SwiftUI

struct FilterChip: View {
    let label: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.dsPalette) private var p

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isSelected ? p.onAccent : color)
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? p.onAccent : p.textPrimary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(minHeight: 44)
            .background(Capsule().fill(isSelected ? color : color.opacity(0.12)))
            .overlay(
                Capsule().strokeBorder(color.opacity(isSelected ? 0 : 0.45), lineWidth: 1)
            )
        }
        .buttonStyle(PressableStyle())
        .animation(.snappy, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
