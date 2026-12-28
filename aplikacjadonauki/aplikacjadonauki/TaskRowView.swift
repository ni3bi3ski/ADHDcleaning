import SwiftUI

enum TaskRowVariant {
    case standard
    case compact
    case focus
}

@available(*, deprecated, message: "Użyj TaskRow z DesignSystem.")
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

    private var rowHeight: CGFloat {
        variant == .focus ? 72 : 64
    }

    private var borderColor: Color {
        isDone ? Color.clear : tint.opacity(0.35)
    }

    private var rowFill: Color {
        isDone ? FocusPalette.canvas : FocusPalette.surface
    }

    private var iconName: String {
        isDone ? "checkmark.circle.fill" : "circle"
    }

    private var iconFont: Font {
        variant == .focus ? .title : .title2
    }

    private var iconColor: Color {
        isDone ? FocusPalette.success : tint
    }

    private var titleFont: Font {
        variant == .focus ? FocusType.taskTitle : FocusType.bodyStrong
    }

    private var titleColor: Color {
        isDone ? FocusPalette.textSecondary : FocusPalette.text
    }

    private var titleLines: Int {
        variant == .compact ? 1 : 2
    }

    private var accessibilityText: String {
        let name = title
        let cat = category.rawValue
        let diff = difficultyText
        let points = exp
        let state = stateText
        return name + ", " + cat + ", trudność " + diff + ", " + String(points) + " XP, " + state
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
                Image(systemName: iconName)
                    .font(iconFont)
                    .foregroundStyle(iconColor)
                    .frame(width: FocusSpace.touch, height: FocusSpace.touch)

                VStack(alignment: .leading, spacing: FocusSpace.xxs) {
                    Text(title)
                        .font(titleFont)
                        .foregroundStyle(titleColor)
                        .strikethrough(isDone, color: FocusPalette.textSecondary)
                        .lineLimit(titleLines)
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
            .frame(minHeight: rowHeight)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                        .fill(rowFill)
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
                        borderColor,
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
        .accessibilityLabel(accessibilityText)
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


// MARK: - Wiersz listy bez kafelka (zakładka Questy)

struct PlainQuestRow: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    var body: some View {
        TaskRow(title: title, exp: exp, isDone: isDone,
                category: category, difficulty: difficulty,
                variant: .compact, onToggle: onToggle)
    }
}

// MARK: - Wiersz wewnątrz karty sekcji (zakładka Questy)

struct CardQuestRow: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    var body: some View {
        TaskRow(title: title, exp: exp, isDone: isDone,
                category: category, difficulty: difficulty,
                variant: .standard, onToggle: onToggle)
    }
}
