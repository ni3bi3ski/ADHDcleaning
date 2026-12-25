import SwiftUI
import Charts

struct StatsTabView: View {
    @ObservedObject var vm: AppViewModel
    @State private var allocTick = 0
    @AppStorage("stats.page") private var page = 0
    @State private var showWeeklyReport = false
    @Environment(\.isPresented) private var isPresented // HUD-bez-naglowkow

    private let skillInfo: [(name: String, icon: String, text: String, color: Color)] = [
        ("TurboClean",  "bolt.circle.fill",         "+50% XP za każde zadanie",     .yellow),
        ("GoldRush",    "dollarsign.circle.fill",   "+50% złota za zadanie",        .orange),
        ("FocusMaster", "brain.head.profile",       "+10 XP za każdą sesję Pomodoro",       .teal),
        ("IronWill",    "shield.lefthalf.filled",   "Kary HP zmniejszone o 50%",    .blue),
        ("LuckyStrike", "sparkles",                 "10% szansy na potrójne XP",    .green),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("Widok", selection: $page) {
                        Text(vm.profile.pointsToAllocate > 0 ? "Postać •" : "Postać").tag(0)
                        Text("Postęp").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if page == 0 {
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
                        skillsSection
                        if vm.profile.characterCreated != true { classSection }
                    } else {
                        weekCard
                        weeklyReportButton
                        ProgressTimelineCard(vm: vm)
                        historyCard
                        lifetimeCard
                        categoryCard
                        focusSummaryCard
                    }
                }
                .padding(.top, isPresented ? 12 : hudTopInset)
                .padding(.bottom, 24)
            }
            .background(AppBackground(accent: .purple))
            .navigationTitle(isPresented ? "Statystyki" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .sensoryFeedback(.impact(weight: .medium), trigger: allocTick)
            .sheet(isPresented: $showWeeklyReport) { WeeklyReportView(vm: vm) }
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
                                .accessibilityHidden(true)
                            Text(stat.rawValue)
                                .font(.footnote.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("+1")
                                .font(.caption.weight(.heavy))
                                .foregroundStyle(c.dsReadableOn)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(c.gradient))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous).fill(c.opacity(0.12)))
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                            .strokeBorder(c.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(vm.profile.pointsToAllocate == 0)
                    .accessibilityLabel("Dodaj punkt do \(stat.rawValue)")
                }
            }
        }
        .card(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - Ostatnie 7 dni
    private var weekCard: some View {
        let activity = vm.profile.last7DaysActivity
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ostatnie 7 dni", systemImage: "calendar.badge.checkmark")
                    .font(.headline)
                Spacer()
                Text("\(activity.filter { $0 }.count)/7")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.purple)
            }
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let active = i < activity.count ? activity[i] : false
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(active ? AnyShapeStyle(Color.purple.gradient) : AnyShapeStyle(Color(.systemFill)))
                                .frame(width: 34, height: 34)
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Color.purple.dsReadableOn)
                            }
                        }
                        Text(dayLabel(for: i))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("\(dayLabel(for: i)): \(active ? "aktywny" : "brak aktywności")")
                }
            }
            if vm.profile.consecutiveDailyDays > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill").foregroundColor(.orange).font(.caption)
                    Text("Seria dzienna: \(vm.profile.consecutiveDailyDays) dni")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text("Rekord: \(vm.profile.longestStreak)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
    }

    private func dayLabel(for index: Int) -> String {
        let days = ["Pn", "Wt", "Śr", "Cz", "Pt", "Sb", "Nd"]
        let today = Calendar.current.component(.weekday, from: Date())
        let todayIdx = (today + 5) % 7
        let dayIdx = (todayIdx - 6 + index + 7) % 7
        return days[dayIdx]
    }

    // MARK: - Atrybuty
    private var statsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Atrybuty", systemImage: "chart.bar.xaxis")
                .font(.headline)
            ForEach(PlayerStat.allCases, id: \.self) { stat in
                let value = vm.profile.stats[stat] ?? 1
                let c = color(for: stat)
                HStack(spacing: 12) {
                    Text(stat.icon)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(c.opacity(0.14)))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(stat.rawValue).font(.subheadline.weight(.bold))
                            Spacer()
                            Text(value >= 10 ? "MAX" : "\(value)")
                                .font(.headline.weight(.heavy))
                                .foregroundColor(c)
                                .contentTransition(.numericText())
                        }
                        Text(stat.description)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        ProgressView(value: Double(min(value, 10)), total: 10)
                            .tint(c)
                    }
                }
                .animation(.snappy, value: value)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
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
                            .background(RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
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
                        RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                            .fill(isSelected ? Color.blue.opacity(0.08) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.Radius.row, style: .continuous)
                            .strokeBorder(isSelected ? Color.blue.opacity(0.4) : Color(.separator).opacity(0.4), lineWidth: 1)
                    )
                    .animation(.snappy, value: isSelected)
                }
                .buttonStyle(PressableStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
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
                        .foregroundStyle(owned ? skill.color.dsReadableOn : Color.secondary)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(owned ? AnyShapeStyle(skill.color.gradient) : AnyShapeStyle(Color(.systemFill))))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(skill.name).font(.subheadline.weight(.bold))
                        Text(skill.text).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if owned {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(.green)
                            .accessibilityLabel("Posiadane")
                    } else {
                        Text("W sklepie")
                            .font(.caption.weight(.semibold))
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
                .accessibilityLabel("Wykres ukończonych zadań w tygodniach")

                ForEach(vm.weekHistory.prefix(3)) { week in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tydzień \(week.weekNumber)")
                                .font(.subheadline.weight(.semibold))
                            Text(week.startDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(week.tasksCompleted) zadań")
                                .font(.subheadline.weight(.semibold))
                            Text("+\(week.expEarned) XP")
                                .font(.caption)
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

    // MARK: - Raport tygodnia
    private var weeklyReportButton: some View {
        Button { showWeeklyReport = true } label: {
            HStack(spacing: 12) {
                Text("📊").font(.title2)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Raport tygodnia")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                    Text("Podsumowanie ostatnich dni")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .card(accent: .purple, padding: 12)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Całe życie bohatera
    private var lifetimeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Całe życie bohatera", systemImage: "chart.bar.fill")
                .font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                LifetimeStatCard(icon: "checkmark.circle.fill", color: .green,
                                 label: "Zadania", value: "\(vm.profile.totalTasksCompleted)")
                LifetimeStatCard(icon: "bolt.fill", color: .blue,
                                 label: "XP total", value: "\(vm.experience)")
                LifetimeStatCard(icon: "dollarsign.circle.fill", color: .yellow,
                                 label: "Gold zdobyty", value: "\(vm.profile.totalGoldEarned)")
                LifetimeStatCard(icon: "star.fill", color: .purple,
                                 label: "Wyzwania", value: "\(vm.profile.challengesCompleted)")
                if let fav = vm.profile.favoriteCategory {
                    LifetimeStatCard(icon: fav.icon, color: fav.swiftUIColor,
                                     label: "Ulubiona kat.", value: fav.rawValue)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Zadania wg kategorii
    private var categoryCard: some View {
        let items: [(TaskCategory, Int)] = [
            (.kitchen,  vm.profile.kitchenTasksCompleted),
            (.bathroom, vm.profile.bathroomTasksCompleted),
            (.health,   vm.profile.healthTasksCompleted),
            (.fitness,  vm.profile.fitnessTasksCompleted),
            (.focus,    vm.profile.focusTasksCompleted),
            (.finance,  vm.profile.financeTasksCompleted),
            (.social,   vm.profile.socialTasksCompleted),
            (.selfcare, vm.profile.selfcareTasksCompleted),
            (.work,     vm.profile.workTasksCompleted),
        ]
        let maxVal = items.map { $0.1 }.max() ?? 1
        return VStack(alignment: .leading, spacing: 12) {
            Label("Zadania wg kategorii", systemImage: "square.grid.3x3.fill")
                .font(.headline)
            VStack(spacing: 8) {
                ForEach(items.filter { $0.1 > 0 }, id: \.0) { cat, count in
                    HStack(spacing: 10) {
                        Image(systemName: cat.icon)
                            .font(.caption).foregroundColor(cat.swiftUIColor)
                            .frame(width: 20)
                        Text(cat.rawValue)
                            .font(.caption.bold())
                            .frame(width: 80, alignment: .leading)
                        GeometryReader { geo in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(cat.swiftUIColor.opacity(0.2))
                                .frame(height: 14)
                                .overlay(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(cat.swiftUIColor)
                                        .frame(width: geo.size.width * (Double(count) / Double(max(maxVal, 1))),
                                               height: 14)
                                }
                        }
                        .frame(height: 14)
                        Text("\(count)")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)
                    }
                }
                if items.allSatisfy({ $0.1 == 0 }) {
                    Text("Ukończ zadania, żeby zobaczyć statystyki!")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Skupienie
    private var focusSummaryCard: some View {
        let sessions = vm.profile.focusSessions
        let longest = sessions.map { $0.duration }.max() ?? 0
        let total = sessions.reduce(0) { $0 + $1.duration }

        return VStack(alignment: .leading, spacing: 12) {
            Label("Skupienie", systemImage: "timer")
                .font(.headline)
            HStack(spacing: 10) {
                focusStat("Sesji", "\(sessions.count)")
                focusStat("Łącznie", "\(Int(total / 60)) min")
                focusStat("Najdłuższa", "\(Int(longest / 60)) min")
            }
            Text("Sesje liczą się z Pomodoro (Główna → Narzędzia).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .teal)
        .padding(.horizontal)
    }

    private func focusStat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.heavy))
            Text(title).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous).fill(Color(.systemFill)))
        .accessibilityElement(children: .combine)
    }
}
