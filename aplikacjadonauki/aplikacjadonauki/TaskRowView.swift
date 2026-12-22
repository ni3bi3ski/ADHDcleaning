import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    private var tint: Color { category.swiftUIColor }

    private var rarity: FMRarity {
        switch difficulty {
        case .easy: return .common
        case .medium: return .rare
        case .hard: return .epic
        }
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: 10) {
                checkbox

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
                        FMRarityGlyph(rarity: rarity, size: 14)
                        Text(rarity.rawValue).foregroundStyle(rarity.color)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if isDone {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green.opacity(0.65))
                } else {
                    Text("+\(exp) XP")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(rarity.color.gradient))
                }
            }
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .padding(.vertical, 8)
            .frame(minHeight: 68)
            .background { rowBackground }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(isDone ? SensoryFeedback.success : SensoryFeedback.impact(weight: .light), trigger: isDone)
        .animation(.snappy, value: isDone)
        .accessibilityLabel(title)
        .accessibilityValue(isDone ? "Ukończone, \(exp) XP" : "Do zrobienia, \(exp) XP, \(rarity.rawValue)")
        .accessibilityHint(isDone ? "Oznacza jako niewykonane" : "Oznacza jako wykonane")
    }

    private var checkbox: some View {
        ZStack {
            Circle()
                .strokeBorder(isDone ? Color.green : tint.opacity(0.65), lineWidth: 2.5)
                .frame(width: 30, height: 30)

            if isDone {
                Circle()
                    .fill(Color.green)
                    .frame(width: 30, height: 30)

                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .symbolEffect(.bounce, value: isDone)
            }
        }
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(isDone ? Color.green.opacity(0.07) : Color(.secondarySystemGroupedBackground))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(isDone ? Color.green.opacity(0.5) : rarity.color)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .padding(.leading, 4)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(rarity.color.opacity(isDone ? 0 : (difficulty == .hard ? 0.55 : 0.22)), lineWidth: difficulty == .hard ? 1.5 : 1)
            )
            .shadow(color: isDone ? Color.clear : Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }
}
