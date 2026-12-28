import SwiftUI
import Charts

struct StatsTabView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var premium = PremiumStore.shared
    @Environment(\.isPresented) private var isPresented

    @State private var showWeeklyReport = false
    @State private var showPaywall = false
    @State private var showFullStats = false
    @State private var showSkills = false

    private let skillInfo: [(name: String, icon: String, text: String, color: Color)] = [
        ("TurboClean",  "bolt.circle.fill",       "+50% XP za każde zadanie",     .yellow),
        ("GoldRush",    "dollarsign.circle.fill", "+50% złota za zadanie",        .orange),
        ("FocusMaster", "brain.head.profile",     "+10 XP za każdą sesję Pomodoro", .teal),
        ("IronWill",    "shield.lefthalf.filled", "Kary HP zmniejszone o 50%",    .blue),
        ("LuckyStrike", "sparkles",               "10% szansy na potrójne XP",    .green),
    ]

    private var todayXP: Int {
        let cal = Calendar.current
        return vm.dailyStats
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.expEarned }
    }

    private var ownedSkills: Int {
        skillInfo.filter { vm.profile.skills.contains($0.name) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    overviewCard
                    skillsCard
                    weekCard
                }
                .padding(.top, isPresented ? 12 : hudTopInset)
                .padding(.bottom, 24)
            }
            .background(KenneyBackground(accent: .purple))
            .navigationTitle(isPresented ? "Statystyki" : "")
            .navigationBarTitleDisplayMode(.large)
            .toolbar(isPresented ? Visibility.automatic : Visibility.hidden, for: .navigationBar)
            .sheet(isPresented: $showWeeklyReport) { WeeklyReportView(vm: vm) }
            .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
            .sheet(isPresented: $showFullStats) { fullStatsSheet }
        }
    }

    // MARK: - 1. Przegląd

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("Przegląd", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)
                Spacer(minLength: 0)
                Text(vm.isMasterLevel ? "MAX" : "Poziom \(vm.level)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.purple)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.purple.opacity(0.12)))
            }

            HStack(spacing: FocusSpace.s) {
                compactMetric(
                    value: "\(vm.todayTasksCompleted)/\(max(vm.todayTotalTasks, vm.todayTasksCompleted))",
                    label: "Zadania dziś",
                    icon: "checkmark.circle.fill",
                    tint: FocusPalette.success
                )
                compactMetric(
                    value: "+\(todayXP)",
                    label: "XP dziś",
                    icon: "bolt.fill",
                    tint: FocusPalette.action
                )
                compactMetric(
                    value: "\(vm.streak)",
                    label: vm.streak == 1 ? "Tydzień serii" : "Tygodnie serii",
                    icon: "flame.fill",
                    tint: FocusPalette.warning
                )
            }

            HStack {
                Text(vm.isMasterLevel ? "Maksymalny poziom" : "Do poziomu \(vm.level + 1)")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                Spacer()
                Text(vm.isMasterLevel ? "100%" : "\(Int(vm.levelProgress * 100))%")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(Color.purple)
            }

            ProgressView(value: vm.isMasterLevel ? 1 : vm.levelProgress)
                .tint(.purple)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    private func compactMetric(value: String, label: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 3) {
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
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
            .fill(FocusPalette.surfaceRaised))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
    }

    // MARK: - 3. Skille

    private var skillsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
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
                                Text(skill.name).font(.subheadline.weight(.bold))
                                Text(skill.text)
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
        .kenneyCard(accent: .yellow)
        .padding(.horizontal)
    }

    // MARK: - 4. Ostatnie 7 dni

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
                                .fill(active ? Color.purple : FocusPalette.surfaceRaised)
                                .frame(width: 34, height: 34)
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundStyle(Color.white)
                            }
                        }
                        Text(dayLabel(for: i))
                            .font(.caption2)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            if vm.profile.consecutiveDailyDays > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.orange)
                        .font(.caption)
                    Text("Seria dzienna: \(vm.profile.consecutiveDailyDays) dni")
                        .font(.caption)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Spacer()
                    Text("Rekord: \(vm.profile.longestStreak)")
                        .font(.caption)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
            }

            HStack(spacing: 10) {
                Button {
                    HapticManager.impact(.light)
                    showWeeklyReport = true
                } label: {
                    Label("Raport tygodnia", systemImage: "chart.bar.doc.horizontal.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    if premium.isPremium {
                        showFullStats = true
                    } else {
                        showPaywall = true
                    }
                } label: {
                    Label(premium.isPremium ? "Pełne statystyki" : "Premium",
                          systemImage: premium.isPremium ? "chart.xyaxis.line" : "lock.fill")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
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

    // MARK: - Pełne statystyki (Premium)

    private var fullStatsSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    ProgressTimelineCard(vm: vm)
                    historyCard
                    lifetimeCard
                    categoryCard
                    focusSummaryCard
                }
                .padding(.vertical)
            }
            .background(KenneyBackground(accent: .purple))
            .navigationTitle("Pełne statystyki")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { showFullStats = false }.bold()
                }
            }
        }
    }

    private var historyCard: some View {
        let recent = Array(vm.weekHistory.prefix(3))
        let weeks = Array(vm.weekHistory.prefix(8).reversed())
        return VStack(alignment: .leading, spacing: 12) {
            Label("Historia tygodni", systemImage: "chart.bar.fill")
                .font(.headline)
            if weeks.isEmpty {
                Text("Brak historii, graj dalej!")
                    .font(.subheadline)
                    .foregroundStyle(FocusPalette.textSecondary)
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
                .frame(height: 140)

                ForEach(recent) { week in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tydzień \(week.weekNumber)")
                                .font(.subheadline.weight(.semibold))
                            Text(week.startDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption2)
                                .foregroundStyle(FocusPalette.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(week.tasksCompleted) zadań")
                                .font(.subheadline.weight(.semibold))
                            Text("+\(week.expEarned) XP")
                                .font(.caption2)
                                .foregroundStyle(FocusPalette.textSecondary)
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
                            .font(.caption)
                            .foregroundStyle(cat.swiftUIColor)
                            .frame(width: 20)
                        Text(cat.rawValue)
                            .font(.caption.bold())
                            .frame(width: 80, alignment: .leading)
                        ProgressView(value: Double(count), total: Double(max(maxVal, 1)))
                            .tint(cat.swiftUIColor)
                            .frame(height: 14)
                        Text("\(count)")
                            .font(.caption.bold())
                            .foregroundStyle(FocusPalette.textSecondary)
                            .frame(width: 28, alignment: .trailing)
                    }
                }
                if items.allSatisfy({ $0.1 == 0 }) {
                    Text("Ukończ zadania, żeby zobaczyć statystyki!")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .teal)
        .padding(.horizontal)
    }

    private func focusStat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(FocusType.bodyStrong).foregroundStyle(FocusPalette.text)
            Text(title).font(FocusType.meta).foregroundStyle(FocusPalette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(KenneyTileBackground(tint: .gray))
    }
}
