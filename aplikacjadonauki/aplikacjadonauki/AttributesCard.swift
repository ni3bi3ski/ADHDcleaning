import SwiftUI

struct AttributesCard: View {
    @ObservedObject var vm: AppViewModel
    @State private var allocTick = 0
    @State private var showSkills = false

    private let skillInfo: [(name: String, icon: String, text: String, color: Color)] = [
        ("TurboClean",  "bolt.circle.fill",       "+50% XP za każde zadanie",       .yellow),
        ("GoldRush",    "dollarsign.circle.fill", "+50% złota za zadanie",          .orange),
        ("FocusMaster", "brain.head.profile",     "+10 XP za każdą sesję Pomodoro", .teal),
        ("IronWill",    "shield.lefthalf.filled", "Kary HP zmniejszone o 50%",      .blue),
        ("LuckyStrike", "sparkles",               "10% szansy na potrójne XP",      .green),
    ]

    private var ownedSkills: Int {
        skillInfo.filter { vm.profile.skills.contains($0.name) }.count
    }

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
                    Text(L10n.isEnglish ? "\(points) pts" : "\(points) pkt")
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
                        Text(L10n.name(stat.rawValue))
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
                        .accessibilityLabel(L10n.isEnglish ? "Add a point to \(L10n.name(stat.rawValue))" : "Dodaj punkt do \(stat.rawValue)")
                    }
                }
                .padding(.vertical, 1)
            }

            Divider().padding(.vertical, 4)

            DisclosureGroup(isExpanded: $showSkills) {
                VStack(spacing: 10) {
                    ForEach(skillInfo, id: \.name) { skill in
                        let owned = vm.profile.skills.contains(skill.name)
                        HStack(spacing: 10) {
                            Image(systemName: owned ? skill.icon : "lock.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(owned ? Color.white : FocusPalette.textSecondary)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(
                                    owned ? AnyShapeStyle(skill.color.gradient)
                                          : AnyShapeStyle(FocusPalette.surfaceRaised)
                                ))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.name(skill.name)).font(.subheadline.weight(.bold))
                                Text(L10n.name(skill.text))
                                    .font(.caption2)
                                    .foregroundStyle(FocusPalette.textSecondary)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: owned ? "checkmark.seal.fill" : "lock.fill")
                                .font(.caption)
                                .foregroundStyle(owned ? Color.green : FocusPalette.textSecondary)
                        }
                        .opacity(owned ? 1 : 0.65)
                    }
                }
                .padding(.top, 8)
            } label: {
                HStack {
                    Label("Skille", systemImage: "bolt.circle.fill")
                        .font(.headline)
                    Spacer()
                    Text("\(ownedSkills)/\(skillInfo.count)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FocusPalette.textSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .sensoryFeedback(.impact(weight: .medium), trigger: allocTick)
    }
}
