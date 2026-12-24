import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    private var tint: Color { category.swiftUIColor }

    private var rarity: (name: String, color: Color, icon: String) {
        switch difficulty {
        case .easy:   return ("Zwykłe", .green, "circle.fill")
        case .medium: return ("Rzadkie", .blue, "diamond.fill")
        case .hard:   return ("Epickie", .purple, "star.fill")
        }
    }

    private var starCount: Int {
        switch difficulty {
        case .easy:   return 1
        case .medium: return 2
        case .hard:   return 3
        }
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: 14) {
                KenneyCheckbox(isOn: isDone, size: 30)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.body.weight(isDone ? .regular : .semibold))
                        .strikethrough(isDone, color: .secondary)
                        .foregroundStyle(isDone ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.primary))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 6) {
                        Image(systemName: category.icon)
                        Text(category.rawValue)
                        Text("·")
                        KenneyStarRating(count: starCount, size: 10)
                        Text(rarity.name).foregroundStyle(rarity.color)
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if isDone {
                    Image("kenneyCheckmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .opacity(0.75)
                } else {
                    KenneyStatusBadge(text: "+\(exp) XP", color: rarity.color)
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 66)
            .background { rowBackground }
            .contentShape(Rectangle())
        }
        .buttonStyle(KenneyPressStyle())
        .sensoryFeedback(isDone ? SensoryFeedback.success : SensoryFeedback.impact(weight: .light),
                         trigger: isDone)
        .animation(.snappy, value: isDone)
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
            .fill(isDone ? Color.green.opacity(0.07) : Color(.secondarySystemGroupedBackground))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(isDone ? Color.green.opacity(0.5) : rarity.color)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .padding(.leading, 6)
            }
            .overlay(
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(rarity.color.opacity(isDone ? 0 : (difficulty == .hard ? 0.55 : 0.2)),
                                  lineWidth: difficulty == .hard ? 1.5 : 1)
            )
            .shadow(color: isDone ? Color.clear : (difficulty == .hard ? Color.purple.opacity(0.28) : Color.black.opacity(0.06)),
                    radius: difficulty == .hard ? 12 : 8, x: 0, y: 3)
    }
}
