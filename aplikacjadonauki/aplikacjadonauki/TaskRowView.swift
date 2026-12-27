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

    private var difficultyText: String {
        switch difficulty {
        case .easy: return "łatwe"
        case .medium: return "średnie"
        case .hard: return "trudne"
        }
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 28))
                    .foregroundStyle(isDone ? Dopamine.lemon : Color.white)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(isDone ? 0.55 : 1))
                        .strikethrough(isDone, color: Color.white.opacity(0.55))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(category.swiftUIColor)
                            .frame(width: 8, height: 8)
                        Text("\(category.rawValue) · \(difficultyText)")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }

                Spacer(minLength: 8)

                if !isDone {
                    Text("\(exp) XP")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.85))
                }
            }
            .frame(minHeight: 64)
            .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.white.opacity(0.18))
                    .frame(height: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(category.rawValue), trudność \(difficultyText), \(exp) XP, \(isDone ? "ukończone" : "do zrobienia")")
        .accessibilityHint(isDone
            ? "Podwójne dotknięcie oznacza zadanie jako nieukończone"
            : "Podwójne dotknięcie oznacza zadanie jako ukończone")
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

    private var tint: Color { category.swiftUIColor }

    private var difficultyText: String {
        switch difficulty {
        case .easy: return "łatwe"
        case .medium: return "średnie"
        case .hard: return "trudne"
        }
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isDone ? FocusPalette.success : tint)
                    .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isDone ? FocusPalette.textSecondary : FocusPalette.text)
                        .strikethrough(isDone, color: FocusPalette.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("\(category.rawValue) · \(difficultyText)")
                        .font(.caption)
                        .foregroundStyle(FocusPalette.textSecondary)
                }

                Spacer(minLength: 8)

                if !isDone {
                    Text("+\(exp) XP")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FocusPalette.text)
                        .padding(.horizontal, FocusSpace.s)
                        .padding(.vertical, FocusSpace.xxs)
                        .background(Capsule().fill(tint.opacity(0.22)))
                }
            }
            .frame(minHeight: 52)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(category.rawValue), trudność \(difficultyText), \(exp) XP, \(isDone ? "ukończone" : "do zrobienia")")
        .accessibilityHint(isDone
            ? "Podwójne dotknięcie oznacza zadanie jako nieukończone"
            : "Podwójne dotknięcie oznacza zadanie jako ukończone")
    }
}
