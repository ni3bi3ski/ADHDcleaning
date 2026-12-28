import SwiftUI

struct AttributesCard: View {
    @ObservedObject var vm: AppViewModel
    @State private var allocTick = 0

    private func color(for stat: PlayerStat) -> Color {
        switch stat {
        case .strength:     return .red
        case .intelligence: return .blue
        case .dexterity:    return .green
        case .perception:   return .teal
        case .willpower:    return .orange
        case .charisma:     return .pink
        }
    }

    var body: some View {
        let points = vm.profile.pointsToAllocate
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label("Atrybuty", systemImage: "chart.bar.xaxis")
                    .font(.headline)
                Spacer(minLength: 0)
                if points > 0 {
                    Text("\(points) pkt")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(Color.black.opacity(0.8))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Dopamine.lemon))
                }
            }

            ForEach(PlayerStat.allCases, id: \.self) { stat in
                let value = vm.profile.stats[stat] ?? 1
                let c = color(for: stat)
                HStack(spacing: 10) {
                    PixelOrEmojiView(emoji: stat.icon, size: 18)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(c.opacity(0.14)))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(stat.rawValue)
                            .font(.subheadline.weight(.bold))
                        ProgressView(value: Double(min(value, 10)), total: 10)
                            .tint(c)
                    }

                    Spacer(minLength: 4)

                    Text(value >= 10 ? "MAX" : "\(value)")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(c)
                        .contentTransition(.numericText())
                        .frame(minWidth: 30, alignment: .trailing)

                    if points > 0 {
                        Button {
                            HapticManager.impact(.light)
                            vm.allocatePoint(to: stat)
                            allocTick += 1
                        } label: {
                            Image(systemName: "plus")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(Color.white)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(c.gradient))
                        }
                        .buttonStyle(.plain)
                        .disabled(value >= 10)
                        .opacity(value >= 10 ? 0.35 : 1)
                        .accessibilityLabel("Dodaj punkt do \(stat.rawValue)")
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .sensoryFeedback(.impact(weight: .medium), trigger: allocTick)
    }
}
