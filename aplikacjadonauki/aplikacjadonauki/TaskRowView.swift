import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    @Environment(\.dsPalette) private var p

    private var tint: Color { category.swiftUIColor }

    private var rarity: (name: String, color: Color, icon: String) {
        switch difficulty {
        case .easy:   return ("Zwykłe", p.success, "circle.fill")
        case .medium: return ("Rzadkie", p.info, "diamond.fill")
        case .hard:   return ("Epickie", p.epic, "star.fill")
        }
    }

    private var metaLine: some View {
        HStack(spacing: 6) {
            Image(systemName: category.icon)
            Text(category.rawValue)
            Text("·")
            Image(systemName: rarity.icon)
                .foregroundStyle(rarity.color)
            Text(rarity.name)
        }
        .font(.footnote)
        .foregroundStyle(p.textSecondary)
        .lineLimit(1)
    }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: 14) {
                checkbox

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.body.weight(isDone ? .regular : .semibold))
                        .strikethrough(isDone, color: p.textSecondary)
                        .foregroundStyle(isDone ? p.textSecondary : p.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)

                    ViewThatFits(in: .horizontal) {
                        metaLine
                        metaLine
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Spacer(minLength: 8)

                trailingBadge
            }
            .padding(.leading, 20)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
            .frame(minHeight: DS.Size.rowMin)
            .background { rowBackground }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(isDone ? SensoryFeedback.success : SensoryFeedback.impact(weight: .light),
                         trigger: isDone)
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isDone ? "Zrobione" : "Do zrobienia, \(exp) XP, \(rarity.name)")
        .accessibilityHint(isDone ? "Podwójnie dotknij, aby cofnąć" : "Podwójnie dotknij, aby oznaczyć jako zrobione")
        .accessibilityAddTraits(isDone ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }

    @ViewBuilder
    private var trailingBadge: some View {
        if isDone {
            Image(systemName: "checkmark.seal.fill")
                .font(.title3)
                .foregroundStyle(p.success)
                .accessibilityHidden(true)
        } else {
            Text("+\(exp) XP")
                .font(.footnote.weight(.bold))
                .foregroundStyle(rarity.color.dsReadableOn)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .fixedSize()
                .background(
                    Capsule().fill(
                        LinearGradient(colors: [rarity.color, rarity.color.opacity(0.8)],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                )
                .accessibilityHidden(true)
        }
    }

    private var checkbox: some View {
        ZStack {
            Circle()
                .strokeBorder(isDone ? p.success : tint.opacity(0.55), lineWidth: 2.5)
                .frame(width: 30, height: 30)
            if isDone {
                Circle()
                    .fill(p.success)
                    .frame(width: 30, height: 30)
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(p.success.dsReadableOn)
                    .symbolEffect(.bounce, value: isDone)
            }
        }
        .accessibilityHidden(true)
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
            .fill(isDone ? p.track : p.surface)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(isDone ? p.textSecondary : rarity.color)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .padding(.leading, 6)
            }
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                    .strokeBorder(rarity.color.opacity(isDone ? 0 : (difficulty == .hard ? 0.55 : 0.25)),
                                  lineWidth: difficulty == .hard ? 1.5 : 1)
            )
    }
}
