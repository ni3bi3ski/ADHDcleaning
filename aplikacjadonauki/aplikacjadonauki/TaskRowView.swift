import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    private var tint: Color { category.swiftUIColor }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 14) {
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
                        Text("\(difficulty.icon) \(difficulty.rawValue)")
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if isDone {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green.opacity(0.55))
                } else {
                    Text("+\(exp) XP")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule().fill(
                                LinearGradient(colors: [tint, tint.opacity(0.7)],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                        )
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 66)
            .background { rowBackground }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(isDone ? SensoryFeedback.success : SensoryFeedback.impact(weight: .light),
                         trigger: isDone)
        .animation(.snappy, value: isDone)
    }

    private var checkbox: some View {
        ZStack {
            Circle()
                .strokeBorder(isDone ? Color.green : tint.opacity(0.55), lineWidth: 2.5)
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
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(isDone ? Color.green.opacity(0.07) : Color(.secondarySystemGroupedBackground))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(isDone ? Color.green.opacity(0.5) : tint)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .padding(.leading, 6)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(tint.opacity(isDone ? 0 : 0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(isDone ? 0 : 0.06), radius: 8, x: 0, y: 3)
    }
}
