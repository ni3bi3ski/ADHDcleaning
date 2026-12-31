import SwiftUI

enum RowVariant {
    case standard
    case compact
    case focus
}

/// Jeden wiersz zadania dla Głównej, Questów i arkusza zadań.
struct TaskRow: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    var variant: RowVariant = .standard
    let onToggle: () -> Void

    private var tint: Color { category.swiftUIColor }

    private var difficultyText: String {
        switch difficulty {
        case .easy: L10n.name("łatwe")
        case .medium: L10n.name("średnie")
        case .hard: L10n.name("trudne")
        }
    }

    private var rowHeight: CGFloat {
        switch variant {
        case .focus: 72
        case .standard: 64
        case .compact: 56
        }
    }

    private var titleFont: Font {
        variant == .focus ? Theme.Typo.title : Theme.Typo.bodyStrong
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: Theme.Space.m) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(variant == .focus ? .title : .title2)
                    .foregroundStyle(isDone ? Theme.Palette.success : tint)
                    .frame(width: Theme.Space.touch, height: Theme.Space.touch)

                VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                    Text(L10n.name(title))
                        .font(titleFont)
                        .foregroundStyle(isDone ? Theme.Palette.textSecondary : Theme.Palette.text)
                        .strikethrough(isDone, color: Theme.Palette.textSecondary)
                        .lineLimit(variant == .compact ? 1 : 2)
                        .multilineTextAlignment(.leading)

                    Text("\(L10n.name(category.rawValue)) · \(difficultyText)")
                        .font(Theme.Typo.meta)
                        .foregroundStyle(Theme.Palette.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: Theme.Space.s)

                if !isDone && variant != .compact {
                    Text("+\(exp) XP")
                        .font(Theme.Typo.metaStrong)
                        .foregroundStyle(Theme.Palette.text)
                        .padding(.horizontal, Theme.Space.s)
                        .padding(.vertical, Theme.Space.xxs)
                        .background(Capsule().fill(tint.opacity(0.22)))
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.s)
            .frame(minHeight: rowHeight)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .fill(Theme.Palette.surface)
                    if !isDone {
                        RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                            .fill(tint.opacity(0.12))
                    }
                }
            }
            .overlay(alignment: .leading) {
                if !isDone {
                    Capsule()
                        .fill(tint)
                        .frame(width: 5)
                        .padding(.vertical, Theme.Space.m)
                        .padding(.leading, Theme.Space.xs)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                    .strokeBorder(isDone ? Color.clear : tint.opacity(0.35), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(category.rawValue), trudność \(difficultyText), \(exp) XP")
        .accessibilityHint(isDone ? "Oznacza zadanie jako nieukończone" : "Oznacza zadanie jako ukończone")
        .accessibilityValue(isDone ? "Ukończone" : "Nieukończone")
    }
}

#Preview("Warianty") {
    VStack(spacing: Theme.Space.s) {
        TaskRow(title: "Pozmywać naczynia", exp: 25, isDone: false,
                category: .kitchen, difficulty: .medium) {}
        TaskRow(title: "Odkurzyć salon", exp: 15, isDone: false,
                category: .living, difficulty: .easy, variant: .compact) {}
        TaskRow(title: "Umyć okna", exp: 40, isDone: true,
                category: .kitchen, difficulty: .hard) {}
        TaskRow(title: "Teraz: wynieść śmieci", exp: 10, isDone: false,
                category: .general, difficulty: .easy, variant: .focus) {}
    }
    .padding()
    .background(Theme.Palette.canvas)
}

#Preview(L10n.name("Duży font")) {
    TaskRow(title: "Pozmywać naczynia i wytrzeć blaty", exp: 25, isDone: false,
            category: .kitchen, difficulty: .medium) {}
        .padding()
        .dynamicTypeSize(.accessibility2)
        .background(Theme.Palette.canvas)
}
