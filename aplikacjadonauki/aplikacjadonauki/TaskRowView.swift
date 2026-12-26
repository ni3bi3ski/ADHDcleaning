import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    private var tint: Color {
        category.swiftUIColor
    }

    private var stars: Int {
        switch difficulty {
        case .easy: return 1
        case .medium: return 2
        case .hard: return 3
        }
    }

    private var stateText: String {
        isDone ? "ukończone" : "do zrobienia"
    }

    private var hintText: String {
        isDone
            ? "Podwójne dotknięcie oznacza zadanie jako nieukończone"
            : "Podwójne dotknięcie oznacza zadanie jako ukończone"
    }

    var body: some View {
        Button {
            if !isDone {
                SoundManager.shared.playCoin()
            }
            onToggle()
        } label: {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isDone ? FocusPalette.success : tint)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: FocusSpace.xs) {
                    Text(title)
                        .font(isDone ? FocusType.body : FocusType.bodyStrong)
                        .foregroundStyle(isDone ? FocusPalette.textSecondary : FocusPalette.text)
                        .strikethrough(isDone, color: FocusPalette.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: FocusSpace.xs) {
                        Image(systemName: category.icon)
                        Text(category.rawValue)
                        Text("·")
                        Text(String(repeating: "★", count: stars))
                    }
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                }

                Spacer(minLength: FocusSpace.s)

                if !isDone {
                    Text("+\(exp) XP")
                        .font(FocusType.metaStrong)
                        .foregroundStyle(tint)
                        .padding(.horizontal, FocusSpace.s)
                        .padding(.vertical, FocusSpace.xs)
                        .background {
                            Capsule()
                                .fill(tint.opacity(0.12))
                        }
                }
            }
            .padding(.horizontal, FocusSpace.m)
            .padding(.vertical, FocusSpace.s)
            .frame(minHeight: 64)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(isDone ? FocusPalette.canvas : FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(
                        isDone ? Color.clear : FocusPalette.border,
                        lineWidth: 1
                    )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(
            isDone ? .success : .impact(weight: .light),
            trigger: isDone
        )
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(category.rawValue), trudność \(stars) z 3, \(exp) XP, \(stateText)")
        .accessibilityHint(hintText)
    }
}
