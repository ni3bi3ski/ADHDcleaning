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
            .background(Capsule().fill(isSelected ? color : color.opacity(0.12)))
            .shadow(color: isSelected ? color.opacity(0.35) : Color.clear, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PressableStyle())
        .animation(.snappy, value: isSelected)
    }
}
