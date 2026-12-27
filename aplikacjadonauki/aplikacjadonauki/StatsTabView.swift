import SwiftUI
import Charts

struct StatsTabView: View {
    @ObservedObject var vm: AppViewModel
    @State private var showWeekSummary = false
    @ObservedObject private var premium = PremiumStore.shared
    @State private var allocTick = 0
    @State private var showWeeklyReport = false
    @State private var showPaywall = false
    @AppStorage("stats.page") private var page = 0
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
                    if page == 0 {
                        quickStatsCard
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
                    }
                    VStack(spacing: 18) {
                        weekCard

                        Button {
                            HapticManager.impact(.light)
                            showWeekSummary = true
                        } label: {
                            HStack(spacing: FocusSpace.m) {
                                Image(systemName: "chart.bar.doc.horizontal.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.white)
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(Color.purple.gradient))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Twój tydzień")
                                        .font(FocusType.bodyStrong)
                                        .foregroundStyle(FocusPalette.text)
                                    Text("Podsumowanie siedmiu dni i karta do udostępnienia")
                                        .font(FocusType.meta)
                                        .foregroundStyle(FocusPalette.textSecondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer(minLength: FocusSpace.s)

                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(FocusSpace.m)
                            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                            .background {
                                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                                    .fill(FocusPalette.surface)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                                    .strokeBorder(Color.purple.opacity(0.25), lineWidth: 1)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, FocusSpace.l)
                        .accessibilityHint("Otwiera podsumowanie ostatnich siedmiu dni")
                        .sheet(isPresented: $showWeekSummary) {
                            WeekSummaryView(vm: vm)
                        }
                        weeklyReportButton
                        if premium.isPremium {
                            ProgressTimelineCard(vm: vm)
                            historyCard
                            lifetimeCard
                            categoryCard
                            focusSummaryCard
                        } else {
                            lockedStatsCard
                        }
                    }
                }
                .padding(.top, isPresented ? 12 : hudTopInset)
                .padding(.bottom, 24)
            }
            .background(KenneyBackground(accent: .purple))
            .navigationTitle(isPresented ? "Statystyki" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .sensoryFeedback(.impact(weight: .medium), trigger: allocTick)
            .sheet(isPresented: $showWeeklyReport) { WeeklyReportView(vm: vm) }
            .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
        }
    }

    // MARK: - Trzy liczby na start

    private var todayXP: Int {
        let cal = Calendar.current
        return vm.dailyStats
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.expEarned }
    }

    private var quickStatsCard: some View {
        HStack(spacing: FocusSpace.s) {
            quickStat(
                value: "\(vm.todayTasksCompleted)/\(max(vm.todayTotalTasks, vm.todayTasksCompleted))",
                label: "Zadania dziś",
                icon: "checkmark.circle.fill",
                tint: FocusPalette.success
            )
            quickStat(
                value: "+\(todayXP)",
                label: "XP dziś",
                icon: "bolt.fill",
                tint: FocusPalette.action
            )
            quickStat(
                value: "\(vm.streak)",
                label: vm.streak == 1 ? "Tydzień serii" : "Tygodnie serii",
                icon: "flame.fill",
                tint: FocusPalette.warning
            )
        }
        .padding(.horizontal)
        .accessibilityElement(children: .contain)
    }

    private func quickStat(value: String, label: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
            Text(value)
                .font(FocusType.number)
                .foregroundStyle(FocusPalette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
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

    // MARK: - Statystyki za bramką Premium
    private var lockedStatsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.purple)
                Text("Pełne statystyki")
                    .font(.headline)
                Spacer(minLength: 0)
            }
            Text("Historia tygodni, całe życie bohatera, zadania wg kategorii i podsumowanie skupienia są dostępne w Premium. Ostatnie 7 dni zostaje bezpłatnie.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showPaywall = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                    Text("Odblokuj statystyki")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .fill(Color.purple))
            }
            .buttonStyle(PressableStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Alokacja punktów
    private var allocateSection: some View {
        VStack(spacing: 14) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.yellow)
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
                            PixelOrEmojiView(emoji: stat.icon, size: 24)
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
        .kenneyCard(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - Ostatnie 7 dni (przeniesione z Profilu)
    private var weekCard: some View {
        let activity = vm.profile.last7DaysActivity
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ostatnie 7 dni", systemImage: "calendar.badge.checkmark")
                    .font(.headline)
                Spacer()
                Text("\(activity.filter { $0 }.count)/7")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.purple)
            }
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let active = i < activity.count ? activity[i] : false
                    VStack(spacing: 5) {
                        ZStack {
                            Circle()
                                .fill(active ? Color.purple : Color(.systemFill))
                                .frame(width: 34, height: 34)
                                .opacity(active ? 1 : 0.9)
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Color.white)
                            }
                        }
                        Text(dayLabel(for: i))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            if vm.profile.consecutiveDailyDays > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill").foregroundStyle(.orange).font(.caption)
                    Text("Seria dzienna: \(vm.profile.consecutiveDailyDays) dni")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text("Rekord: \(vm.profile.longestStreak)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    private func dayLabel(for index: Int) -> String {
        let days = ["Pn", "Wt", "Śr", "Cz", "Pt", "Sb", "Nd"]
        let today = Calendar.current.component(.weekday, from: Date())
        let todayIdx = (today + 5) % 7
        let dayIdx = (todayIdx - 6 + index + 7) % 7
        return days[dayIdx]
    }

    // MARK: - Atrybuty (kompaktowa lista)
    private var statsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Atrybuty", systemImage: "chart.bar.xaxis")
                .font(.headline)
            ForEach(PlayerStat.allCases, id: \.self) { stat in
                let value = vm.profile.stats[stat] ?? 1
                let c = color(for: stat)
                HStack(spacing: 12) {
                    PixelOrEmojiView(emoji: stat.icon, size: 22)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(c.opacity(0.14)))
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(stat.rawValue).font(.subheadline.weight(.bold))
                            Spacer()
                            Text(value >= 10 ? "MAX" : "\(value)")
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(c)
                                .contentTransition(.numericText())
                        }
                        Text(stat.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        ProgressView(value: Double(min(value, 10)), total: 10)
                            .tint(c)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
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
                        PixelOrEmojiView(emoji: cls.icon, size: 26)
                            .frame(width: 44, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? Color.blue.opacity(0.15) : Color(.systemFill)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cls.rawValue).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                            Text(cls.description).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isSelected ? .blue : Color(.tertiaryLabel))
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isSelected ? Color.blue.opacity(0.08) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isSelected ? Color.blue.opacity(0.4) : Color(.separator).opacity(0.4), lineWidth: 1)
                    )
                    .animation(.snappy, value: isSelected)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .blue)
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
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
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
        .kenneyCard(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - Historia tygodni
    private var historyCard: some View {
        let recent = Array(vm.weekHistory.prefix(3))
        let weeks = Array(vm.weekHistory.prefix(8).reversed())
        return VStack(alignment: .leading, spacing: 12) {
            Label("Historia tygodni", systemImage: "chart.bar.fill")
                .font(.headline)
            if weeks.isEmpty {
                Text("Brak historii, graj dalej!")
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
                .chartLegend(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 150)

                ForEach(recent) { week in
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
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Raport tygodnia (przeniesiony z Questów)
    private var weeklyReportButton: some View {
        Button { showWeeklyReport = true } label: {
            HStack(spacing: 12) {
                PixelOrEmojiView(emoji: "sparkle", size: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Raport tygodnia")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text("Podsumowanie ostatnich dni")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .kenneyCard(accent: .purple, padding: 12)
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Całe życie bohatera (z dawnego ProfileView)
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
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Zadania wg kategorii (z dawnego ProfileView)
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
                            .font(.caption).foregroundStyle(cat.swiftUIColor)
                            .frame(width: 20)
                        Text(cat.rawValue)
                            .font(.caption.bold())
                            .frame(width: 80, alignment: .leading)
                        ProgressView(value: Double(count), total: Double(max(maxVal, 1)))
                            .tint(cat.swiftUIColor)
                            .frame(height: 14)
                        Text("\(count)")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)
                    }
                }
                if items.allSatisfy({ $0.1 == 0 }) {
                    Text("Ukończ zadania, żeby zobaczyć statystyki!")
                        .font(.subheadline).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    // MARK: - Skupienie (podsumowanie sesji Pomodoro)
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
        .kenneyCard(accent: .teal)
        .padding(.horizontal)
    }

    private func focusStat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.heavy))
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemFill)))
    }
}
