import SwiftUI
import Charts

struct StatsTabView: View {
    @ObservedObject var vm: AppViewModel
    @State private var allocTick = 0
    @Environment(\.isPresented) private var isPresented

    private let skillInfo: [(name: String, icon: String, text: String, color: Color)] = [
        ("TurboClean",  "bolt.circle.fill",         "+50% XP za każde zadanie",     .yellow),
        ("GoldRush",    "dollarsign.circle.fill",   "+50% złota za zadanie",        .orange),
        ("FocusMaster", "brain.head.profile",       "Focus Timer daje 30 XP",       .teal),
        ("IronWill",    "shield.lefthalf.filled",   "Kary HP zmniejszone o 50%",    .blue),
        ("LuckyStrike", "sparkles",                 "10% szansy na potrójne XP",    .green),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if !isPresented {
                        TabTitleHeader(title: "Statystyki")
                    }
                    HeaderCardView(
                        level: vm.level,
                        streak: vm.streak,
                        experience: vm.experience,
                        levelProgress: vm.levelProgress,
                        xpForNextLevel: vm.xpForNextLevel
                    )
                    .padding(.horizontal)

                    if vm.profile.pointsToAllocate > 0 {
                        allocateSection
                    }

                    statsGrid
                    classSection
                    skillsSection
                    historyCard
                    ProgressTimelineCard(vm: vm)
                    focusCard
                }
                .padding(.top, isPresented ? 12 : hudTopInset)
                .padding(.bottom, 24)
            }
            .background(AppBackground(accent: .purple))
            .navigationTitle(isPresented ? "Statystyki" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .sensoryFeedback(.impact(weight: .medium), trigger: allocTick)
        }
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

    // MARK: - Alokacja punktów
    private var allocateSection: some View {
        VStack(spacing: 14) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundColor(.yellow)
                Text("\(vm.profile.pointsToAllocate) pkt do rozdania!")
                    .font(.headline)
                Spacer()
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(PlayerStat.allCases, id: \.self) { stat in
                    let c = color(for: stat)
                    Button {
                        vm.allocatePoint(to: stat)
                        allocTick += 1
                    } label: {
                        VStack(spacing: 4) {
                            Text(stat.icon).font(.title2)
                            Text(stat.rawValue)
                                .font(.caption.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("+1")
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(c.gradient))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(c.opacity(0.12)))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(c.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(vm.profile.pointsToAllocate == 0)
                }
            }
        }
        .card(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - Atrybuty
    private var statsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Atrybuty", systemImage: "chart.bar.xaxis")
                .font(.headline)
                .padding(.horizontal)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                ForEach(PlayerStat.allCases, id: \.self) { stat in
                    let value = vm.profile.stats[stat] ?? 1
                    let c = color(for: stat)
                    VStack(spacing: 8) {
                        Text(stat.icon)
                            .font(.system(size: 30))
                            .frame(width: 56, height: 56)
                            .background(Circle().fill(c.opacity(0.14)))
                        Text(stat.rawValue)
                            .font(.subheadline.weight(.bold))
                        Text(stat.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .frame(minHeight: 28)
                        Text(value >= 10 ? "MAX" : "\(value)")
                            .font(.title2.weight(.heavy))
                            .foregroundColor(c)
                            .contentTransition(.numericText())
                        ProgressView(value: Double(min(value, 10)), total: 10)
                            .tint(c)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemGroupedBackground))
                            .shadow(color: c.opacity(0.14), radius: 8, x: 0, y: 3)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(c.opacity(0.18), lineWidth: 1)
                    )
                    .animation(.snappy, value: value)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Klasa
    private var classSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Klasa", systemImage: "shield.lefthalf.filled")
                .font(.headline)
            ForEach(PlayerClass.allCases, id: \.self) { cls in
                let isSelected = vm.profile.playerClass == cls
                Button { if vm.profile.characterCreated != true { vm.profile.playerClass = cls } } label: {
                    HStack(spacing: 12) {
                        Text(cls.icon)
                            .font(.title2)
                            .frame(width: 44, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? Color.blue.opacity(0.15) : Color(.systemFill)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cls.rawValue).font(.subheadline.weight(.bold)).foregroundColor(.primary)
                            Text(cls.description).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundColor(isSelected ? .blue : Color(.tertiaryLabel))
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isSelected ? Color.blue.opacity(0.08) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(isSelected ? Color.blue.opacity(0.4) : Color(.separator).opacity(0.4), lineWidth: 1)
                    )
                    .animation(.snappy, value: isSelected)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .blue)
        .padding(.horizontal)
    }

    // MARK: - Skille
    private var skillsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Skille", systemImage: "bolt.circle.fill")
                    .font(.headline)
                Spacer()
                Text("\(skillInfo.filter { vm.profile.skills.contains($0.name) }.count)/\(skillInfo.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            ForEach(skillInfo, id: \.name) { skill in
                let owned = vm.profile.skills.contains(skill.name)
                HStack(spacing: 12) {
                    Image(systemName: owned ? skill.icon : "lock.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(owned ? Color.white : Color.secondary)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(owned ? AnyShapeStyle(skill.color.gradient) : AnyShapeStyle(Color(.systemFill))))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(skill.name).font(.subheadline.weight(.bold))
                        Text(skill.text).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if owned {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(.green)
                    } else {
                        Text("W sklepie")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .opacity(owned ? 1 : 0.6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - Historia tygodni
    private var historyCard: some View {
        let weeks = Array(vm.weekHistory.prefix(8).reversed())
        return VStack(alignment: .leading, spacing: 12) {
            Label("Historia tygodni", systemImage: "chart.bar.fill")
                .font(.headline)
            if weeks.isEmpty {
                Text("Brak historii, graj dalej! 🚀")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Chart(weeks) { week in
                    BarMark(
                        x: .value("Tydzień", "T\(week.weekNumber)"),
                        y: .value("Zadania", week.tasksCompleted)
                    )
                    .foregroundStyle(Color.purple.gradient)
                    .cornerRadius(6)
                }
                .frame(height: 150)

                ForEach(vm.weekHistory.prefix(3)) { week in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tydzień \(week.weekNumber)")
                                .font(.subheadline.weight(.semibold))
                            Text(week.startDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(week.tasksCompleted) zadań")
                                .font(.subheadline.weight(.semibold))
                            Text("+\(week.expEarned) XP")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Divider()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Focus Timer
    private var focusCard: some View {
        let active = vm.focusTimerActive
        let elapsed = vm.focusTimeElapsed
        let target: Double = 25 * 60
        let longest = vm.profile.focusSessions.map { $0.duration }.max() ?? 0

        return VStack(spacing: 16) {
            HStack {
                Label("Focus Timer", systemImage: "timer")
                    .font(.headline)
                Spacer()
                if !vm.profile.focusSessions.isEmpty {
                    Text("\(vm.profile.focusSessions.count) sesji")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }

            ZStack {
                Circle()
                    .stroke(Color.teal.opacity(0.15), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: active ? min(1, elapsed / target) : 0)
                    .stroke(
                        LinearGradient(colors: [.teal, .mint],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: elapsed)
                VStack(spacing: 4) {
                    Text(formatDuration(active ? elapsed : 0))
                        .font(.system(size: 38, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                    Text(active ? "Fokusuj się! 🧠" : "Min. 10 min daje bonus XP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 190, height: 190)

            Button {
                if active { vm.stopFocusTimer() } else { vm.startFocusTimer() }
            } label: {
                Label(active ? "Zakończ sesję" : "Start",
                      systemImage: active ? "stop.fill" : "play.fill")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        Capsule().fill(LinearGradient(
                            colors: active ? [.red, .orange] : [.teal, .mint],
                            startPoint: .leading, endPoint: .trailing))
                    )
                    .shadow(color: (active ? Color.red : Color.teal).opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PressableStyle())

            if longest > 0 {
                Text("Najdłuższa sesja: \(formatDuration(longest))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .card(accent: .teal)
        .padding(.horizontal)
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
