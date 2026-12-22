import SwiftUI

struct AchievementsView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss

    enum Filter: String, CaseIterable {
        case all = "Wszystkie"
        case unlocked = "Zdobyte"
        case locked = "Do zdobycia"
    }

    @State private var filter: Filter = .all

    private var unlockedCount: Int { vm.achievements.filter { $0.isUnlocked }.count }
    private var totalCount: Int { max(vm.achievements.count, 1) }
    private var progress: Double { Double(unlockedCount) / Double(totalCount) }
    private var earnedXP: Int { vm.achievements.filter { $0.isUnlocked }.reduce(0) { $0 + $1.xpReward } }

    private var shown: [Achievement] {
        let base: [Achievement]
        switch filter {
        case .all: base = vm.achievements
        case .unlocked: base = vm.achievements.filter { $0.isUnlocked }
        case .locked: base = vm.achievements.filter { !$0.isUnlocked }
        }
        return base.sorted { a, b in
            if a.isUnlocked != b.isUnlocked { return a.isUnlocked }
            return (a.unlockedDate ?? .distantPast) > (b.unlockedDate ?? .distantPast)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    summaryCard

                    Picker("Filtr", selection: $filter.animation(.snappy)) {
                        ForEach(Filter.allCases, id: \.self) { f in Text(f.rawValue).tag(f) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if shown.isEmpty {
                        FMStateView(
                            kind: filter == .locked ? .success : .empty,
                            title: filter == .unlocked ? "Pierwsze trofeum przed Tobą" : "Wszystko odblokowane",
                            message: filter == .unlocked ? "Ukończ pierwsze zadanie, aby zdobyć osiągnięcie." : "Masz wszystkie osiągnięcia. Legenda!" ,
                            accent: .purple
                        )
                        .padding(.horizontal)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: FMSpacing.sm)], spacing: FMSpacing.sm) {
                            ForEach(shown) { achievement in
                                AchievementCell(achievement: achievement)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical, 12)
                .padding(.bottom, 24)
            }
            .background(AppBackground(accent: .purple))
            .navigationTitle("Osiągnięcia")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }.fontWeight(.semibold)
                }
            }
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle().stroke(Color.purple.opacity(0.15), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
                VStack(spacing: 0) {
                    Text("\(Int(progress * 100))%").font(.title2.weight(.heavy)).contentTransition(.numericText())
                    Text("ukończone").font(.caption2.weight(.medium)).foregroundStyle(.secondary)
                }
            }
            .frame(width: 100, height: 100)

            VStack(alignment: .leading, spacing: 8) {
                Text("\(unlockedCount) z \(vm.achievements.count)").font(.title3.weight(.bold))
                Text("odblokowanych osiągnięć").font(.subheadline).foregroundStyle(.secondary)
                Label("+\(earnedXP) XP zdobyte", systemImage: "bolt.fill")
                    .font(.caption.weight(.bold)).foregroundColor(.blue)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(Color.blue.opacity(0.12)))
            }
            Spacer(minLength: 0)
        }
        .fmCard(accent: .purple, padding: 18)
        .padding(.horizontal)
    }
}

struct AchievementCell: View {
    let achievement: Achievement
    private var tint: Color { achievement.swiftUIColor }

    var body: some View {
        VStack(spacing: FMSpacing.sm) {
            FMAchievementMedallion(unlocked: achievement.isUnlocked, tint: tint, icon: achievement.icon)

            VStack(spacing: 4) {
                Text(achievement.title)
                    .font(FMFont.cardTitle())
                    .foregroundStyle(achievement.isUnlocked ? FMTheme.primaryText : FMTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                Text(achievement.description)
                    .font(FMFont.caption())
                    .foregroundStyle(FMTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if achievement.isUnlocked {
                VStack(spacing: 3) {
                    Label("+\(achievement.xpReward) XP", systemImage: "bolt.fill")
                        .font(FMFont.captionStrong())
                        .foregroundStyle(tint)
                    if let date = achievement.unlockedDate {
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                            .font(FMFont.caption())
                            .foregroundStyle(FMTheme.secondaryText)
                    }
                }
            } else {
                Label("Zablokowane", systemImage: "lock.fill")
                    .font(FMFont.captionStrong())
                    .foregroundStyle(FMTheme.secondaryText)
            }
        }
        .padding(FMSpacing.md)
        .frame(maxWidth: .infinity, minHeight: 190)
        .background { RoundedRectangle(cornerRadius: FMRadius.large, style: .continuous).fill(FMTheme.surface) }
        .overlay {
            RoundedRectangle(cornerRadius: FMRadius.large, style: .continuous)
                .strokeBorder(achievement.isUnlocked ? tint.opacity(0.38) : FMTheme.hairline, lineWidth: achievement.isUnlocked ? 1.5 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(achievement.title)
        .accessibilityValue(achievement.isUnlocked ? "Odblokowane, nagroda \(achievement.xpReward) XP" : "Zablokowane. \(achievement.description)")
    }
}
