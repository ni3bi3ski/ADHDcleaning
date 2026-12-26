import SwiftUI

enum TaskRowVariant {
    case standard
    case compact
    case focus
}

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    var variant: TaskRowVariant = .standard
    let onToggle: () -> Void

    private var tint: Color {
        category.swiftUIColor
    }

    private var difficultyText: String {
        switch difficulty {
        case .easy: return "łatwe"
        case .medium: return "średnie"
        case .hard: return "trudne"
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
                    .font(variant == .focus ? .title : .title2)
                    .foregroundStyle(isDone ? FocusPalette.success : tint)
                    .frame(width: FocusSpace.touch, height: FocusSpace.touch)

                VStack(alignment: .leading, spacing: FocusSpace.xxs) {
                    Text(title)
                        .font(variant == .focus ? FocusType.taskTitle : FocusType.bodyStrong)
                        .foregroundStyle(isDone ? FocusPalette.textSecondary : FocusPalette.text)
                        .strikethrough(isDone, color: FocusPalette.textSecondary)
                        .lineLimit(variant == .compact ? 1 : 2)
                        .multilineTextAlignment(.leading)

                    if variant != .compact {
                        Text("\(category.rawValue) · \(difficultyText)")
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                }

                Spacer(minLength: FocusSpace.s)

                if !isDone && variant == .standard {
                    Text("+\(exp) XP")
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.text)
                        .padding(.horizontal, FocusSpace.s)
                        .padding(.vertical, FocusSpace.xxs)
                        .background {
                            Capsule()
                                .fill(tint.opacity(0.22))
                        }
                }
            }
            .padding(.horizontal, FocusSpace.m)
            .padding(.vertical, FocusSpace.s)
            .frame(minHeight: variant == .focus ? 72 : 64)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                        .fill(isDone ? FocusPalette.canvas : FocusPalette.surface)
                    if !isDone {
                        RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                            .fill(tint.opacity(0.12))
                    }
                }
            }
            .overlay(alignment: .leading) {
                if !isDone {
                    Capsule()
                        .fill(tint)
                        .frame(width: 5)
                        .padding(.vertical, FocusSpace.m)
                        .padding(.leading, FocusSpace.xs)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(
                        isDone ? Color.clear : tint.opacity(0.35),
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
        .accessibilityLabel("\(title), \(category.rawValue), trudność \(difficultyText), \(exp) XP, \(stateText)")
        .accessibilityHint(hintText)
    }
}

#Preview("Warianty") {
    VStack(spacing: FocusSpace.s) {
        TaskRowView(title: "Pozmywać naczynia", exp: 25, isDone: false,
                    category: .kitchen, difficulty: .medium, onToggle: {})
        TaskRowView(title: "Odkurzyć salon", exp: 15, isDone: false,
                    category: .living, difficulty: .easy, variant: .compact, onToggle: {})
        TaskRowView(title: "Umyć okna", exp: 40, isDone: true,
                    category: .kitchen, difficulty: .hard, onToggle: {})
    }
    .padding()
    .background(FocusPalette.canvas)
}
