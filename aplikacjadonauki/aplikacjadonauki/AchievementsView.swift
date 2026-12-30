import SwiftUI

struct AchievementsView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) var dismiss

    enum Filter: String, CaseIterable {
        case all      = "Wszystkie"
        case unlocked = "Zdobyte"
        case locked   = "Do zdobycia"
    }

    @State private var filter: Filter = .all

    private var unlockedCount: Int { vm.achievements.filter { $0.isUnlocked }.count }
    private var totalCount: Int { max(vm.achievements.count, 1) }
    private var progress: Double { Double(unlockedCount) / Double(totalCount) }
    private var earnedXP: Int {
        vm.achievements.filter { $0.isUnlocked }.reduce(0) { $0 + $1.xpReward }
    }

    private var shown: [Achievement] {
        let base: [Achievement]
        switch filter {
        case .all:      base = vm.achievements
        case .unlocked: base = vm.achievements.filter { $0.isUnlocked }
        case .locked:   base = vm.achievements.filter { !$0.isUnlocked }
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
                        ForEach(Filter.allCases, id: \.self) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if shown.isEmpty {
                        VStack(spacing: 12) {
                            Image(filter == .unlocked ? "kenneyStarOutline" : "kenneyStar")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 54, height: 54)
                            Text(filter == .unlocked ? "Jeszcze nic nie zdobyłeś, ale to dopiero początek! " : "Masz wszystko, jesteś legendą! ")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(30)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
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
            .background(KenneyBackground(accent: .purple))
            .navigationTitle("Osiągnięcia")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Podsumowanie
    private var summaryCard: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.purple.opacity(0.15), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(colors: [.purple, .pink],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
                VStack(spacing: 0) {
                    Text("\(Int(progress * 100))%")
                        .font(.title2.weight(.heavy))
                        .contentTransition(.numericText())
                    Text("ukończone")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 100, height: 100)

            VStack(alignment: .leading, spacing: 8) {
                Text("\(unlockedCount) z \(vm.achievements.count)")
                    .font(.title3.weight(.bold))
                Text("odblokowanych osiągnięć")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Label("+\(earnedXP) XP zdobyte", systemImage: "bolt.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.blue.opacity(0.12)))
            }
            Spacer(minLength: 0)
        }
        .kenneyCard(accent: .purple, padding: 18)
        .padding(.horizontal)
    }
}

// MARK: - Kafelek osiągnięcia
struct AchievementCell: View {
    let achievement: Achievement

    private var tint: Color { achievement.swiftUIColor }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                if achievement.isUnlocked {
                    Circle()
                        .fill(tint.opacity(0.35))
                        .frame(width: 64, height: 64)
                        .blur(radius: 10)
                }
                Image("kenneyButtonSquare")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .opacity(achievement.isUnlocked ? 0.90 : 0.22)
                    .colorMultiply(achievement.isUnlocked ? tint : .gray)
                Image(systemName: achievement.icon)
                    .font(.title2)
                    .foregroundStyle(achievement.isUnlocked ? Color.white : Color.secondary)
                if !achievement.isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.white)
                        .padding(5)
                        .background(Circle().fill(Color.gray))
                        .offset(x: 22, y: 22)
                }
            }
            .frame(height: 66)

            VStack(spacing: 4) {
                Text(L10n.name(achievement.title))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(achievement.isUnlocked ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(achievement.description)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if achievement.isUnlocked {
                VStack(spacing: 2) {
                    Text("+\(achievement.xpReward) XP")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(tint)
                    if let date = achievement.unlockedDate {
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Nagroda: +\(achievement.xpReward) XP")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 200)
        .background { AchievementCardBackground(isUnlocked: achievement.isUnlocked, tint: tint) }
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(achievement.isUnlocked ? tint.opacity(0.35) : Color.gray.opacity(0.12), lineWidth: 1)
        )
        .opacity(achievement.isUnlocked ? 1 : 0.75)
    }
}

// MARK: - Tło kafla osiągnięcia
private struct AchievementCardBackground: View {
    var isUnlocked: Bool
    var tint: Color
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            Image("kenneyPanel")
                .resizable(capInsets: KenneyTheme.panelCap, resizingMode: .stretch)
                .opacity(isUnlocked ? 0.14 : 0.07)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isUnlocked ? tint.opacity(0.05) : Color.clear)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: isUnlocked ? tint.opacity(0.20) : KenneyTheme.shadow(for: colorScheme),
                radius: 8, x: 0, y: 3)
    }
}
