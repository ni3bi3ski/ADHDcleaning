import SwiftUI

struct TaskRowView: View {
    let title: String
    let exp: Int
    let isDone: Bool
    let category: TaskCategory
    let difficulty: TaskDifficulty
    let onToggle: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    private var tint: Color { category.swiftUIColor }
    private var rarity: FMRarity { FMRarity(difficulty) }

    var body: some View {
        Button {
            if !isDone { SoundManager.shared.playCoin() }
            onToggle()
        } label: {
            HStack(spacing: FMSpace.m) {
                checkbox

                VStack(alignment: .leading, spacing: FMSpace.xs) {
                    Text(title)
                        .font(.body.weight(isDone ? .regular : .semibold))
                        .strikethrough(isDone, color: FMColor.secondaryText)
                        .foregroundStyle(isDone ? FMColor.secondaryText : Color.primary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: FMSpace.m) { categoryLabel; FMRarityBadge(rarity: rarity) }
                        VStack(alignment: .leading, spacing: 2) { categoryLabel; FMRarityBadge(rarity: rarity) }
                    }
                }

                Spacer(minLength: FMSpace.s)
                trailing
            }
            .padding(.horizontal, FMSpace.m)
            .padding(.vertical, FMSpace.m)
            .frame(minHeight: 64)
            .background { rowBackground }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(isDone ? SensoryFeedback.success : SensoryFeedback.impact(weight: .light),
                         trigger: isDone)
        .animation(.snappy, value: isDone)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(isDone ? "Zrobione" : "Do zrobienia"), \(exp) XP, \(rarity.title), \(category.rawValue)")
        .accessibilityHint(isDone ? "Dotknij dwa razy, aby cofnąć" : "Dotknij dwa razy, aby oznaczyć jako zrobione")
        .accessibilityAddTraits(.isButton)
    }

    private var categoryLabel: some View {
        Label {
            Text(category.rawValue)
        } icon: {
            Image(systemName: category.icon)
        }
        .font(.footnote)
        .foregroundStyle(FMColor.secondaryText)
    }

    @ViewBuilder private var trailing: some View {
        if isDone {
            Label("Zrobione", systemImage: "checkmark.seal.fill")
                .labelStyle(DoneLabelStyle(iconOnly: typeSize.isAccessibilitySize))
        } else {
            Text("+\(exp) XP")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.primary)
                .padding(.horizontal, FMSpace.m)
                .frame(minHeight: 32)
                .background(FMNotchedRect(notch: 3).fill(rarity.tint.opacity(0.22)))
                .overlay(FMNotchedRect(notch: 3).stroke(rarity.tint, lineWidth: 2))
        }
    }

    private var checkbox: some View {
        ZStack {
            FMNotchedRect(notch: 4).fill(isDone ? FMColor.success : Color.clear)
            FMNotchedRect(notch: 4).stroke(isDone ? FMColor.success : tint, lineWidth: 3)
            if isDone {
                Image(systemName: "checkmark")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .symbolEffect(.bounce, value: isDone)
            }
        }
        .frame(width: 32, height: 32)
        .frame(width: 44, height: 44)
    }

    private var rowBackground: some View {
        ZStack {
            if !isDone { FMNotchedRect(notch: 4).fill(Color.black.opacity(0.2)).offset(y: 3) }
            FMNotchedRect(notch: 4).fill(isDone ? FMColor.doneSurface : FMColor.surface)
            FMNotchedRect(notch: 4).stroke(
                isDone ? FMColor.success.opacity(0.6) : rarity.tint.opacity(rarity == .epic ? 1 : 0.65),
                lineWidth: rarity == .epic ? 3 : 2)
        }
    }
}

private struct DoneLabelStyle: LabelStyle {
    let iconOnly: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            if !iconOnly { configuration.title }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(FMColor.success)
    }
}
