import SwiftUI

struct ContentView: View {
    @StateObject private var vm       = AppViewModel()
    @StateObject private var settings = SettingsStore()
    @State private var selectedTab    = 0
    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var premium = PremiumStore.shared
    @State private var showTitle      = false
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("fantasy.font") private var fantasyFont = FantasyFont.standard.rawValue

    private static func tabIndex(for tab: String) -> Int {
        switch tab {
        case "quests":  return 1
        case "stats":   return 2
        case "shop":    return 3
        case "profile": return 4
        default:        return 0
        }
    }

    private var fantasyActive: Bool {
        game.theme == .fantasy && premium.isPremium
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeTabView(vm: vm, settings: settings)
                .tabItem { Label { Text("Główna") } icon: { PixelTabIcon.image(.home) } }
                .tag(0)

            QuestsView(vm: vm)
                .tabItem { Label { Text("Questy") } icon: { PixelTabIcon.image(.quests) } }
                .tag(1)

            StatsTabView(vm: vm)
                .tabItem { Label { Text("Statystyki") } icon: { PixelTabIcon.image(.stats) } }
                .tag(2)

            ShopView(vm: vm)
                .tabItem { Label { Text("Sklep") } icon: { PixelTabIcon.image(.shop) } }
                .tag(3)

            ProfileTabView(vm: vm, settings: settings)
                .tabItem { Label { Text("Profil") } icon: { PixelTabIcon.image(.profile) } }
                .tag(4)
        }
        .tint(settings.colorFor(settings.accentColorName))
        .fontDesign(fantasyActive ? (FantasyFont(rawValue: fantasyFont) ?? .standard).design : Font.Design.rounded)
        .preferredColorScheme(fantasyActive ? ColorScheme.dark : nil)
        .onReceive(NotificationCenter.default.publisher(for: .pushOpenTab)) { note in
            guard let tab = note.object as? String else { return }
            PushRouter.pendingTab = nil
            withAnimation(.easeInOut(duration: 0.2)) { selectedTab = Self.tabIndex(for: tab) }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, let tab = PushRouter.pendingTab else { return }
            PushRouter.pendingTab = nil
            selectedTab = Self.tabIndex(for: tab)
        }
        .onAppear { vm.ensureAvatarExtras() }
        .onChange(of: vm.shopItems.count) { _, _ in vm.ensureAvatarExtras() }
        .modifier(HUDPlacement(vm: vm, accent: settings.colorFor(settings.accentColorName), isActive: selectedTab == 0))
        .overlay(alignment: .top) {
            if !vm.showLevelUpBanner && !vm.showAchievementBanner {
                GainPopOverlay(experience: vm.experience, gold: vm.gold)
                    .padding(.top, 120)
                    .transition(.opacity)
            }
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                if vm.showAchievementBanner, let ach = vm.newlyUnlockedAchievement,
                   !vm.showLevelUpBanner {
                    AchievementBannerView(achievement: ach)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                if vm.showChallengeCompletedBanner, !vm.showLevelUpBanner {
                    ChallengeCompletedBannerView()
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(.top, 8)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: vm.showAchievementBanner)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: vm.showChallengeCompletedBanner)
        }
        .overlay {
            if vm.showLevelUpBanner {
                LevelUpView(
                    newLevel: vm.levelUpValue,
                    experience: vm.experience,
                    totalTasks: vm.profile.totalTasksCompleted,
                    pointsGranted: 1,
                    onClose: { withAnimation { vm.showLevelUpBanner = false } }
                )
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: vm.showLevelUpBanner)
        .modifier(GameLayer(vm: vm, selectedTab: $selectedTab, showTitle: showTitle))
        .overlay {
            if showTitle {
                TitleScreenV2(
                    name: vm.profile.name,
                    level: vm.level,
                    streak: vm.streak,
                    onStart: {
                        SoundManager.shared.playMagic()
                        withAnimation(.easeInOut(duration: 0.5)) { showTitle = false }
                    }
                )
                .transition(.opacity)
                .zIndex(20)
            }
        }
        .overlay {
            if vm.profile.characterCreated != true && !showTitle {
                CharacterCreationView(vm: vm)
                    .transition(.opacity)
                    .zIndex(30)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: vm.profile.characterCreated)
        .environment(\.avatarRace, vm.profile.race)
        .onAppear {
            ReminderStore.shared.rescheduleAll(vm: vm)
            HeroMissions.shared.evaluate(vm: vm)
            OneShotTasks.cleanup(vm: vm)
        }
        .onChange(of: vm.profile.totalTasksCompleted) { _, total in
            HeroMissions.shared.evaluate(vm: vm)
            OneShotTasks.scheduleCleanup(vm: vm)
            if total == 2 {
                Task { await NotificationManager.shared.requestPermissionWhenReady() }
            }
        }
    }
}

// MARK: - Questy (siatka, filtr Do zrobienia)
struct QuestsView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var premium = PremiumStore.shared
    @State private var showAddTask     = false
    @State private var showPaywall     = false
    @State private var showRandomQuest = false
    @State private var showBreakdown   = false
    @State private var selectedFilter: TaskFrequency? = nil
    @State private var openOnly = true
    @State private var badDayActive = BadDay.isActiveToday

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private var baseTasks: [CleaningTask] {
        let base = selectedFilter == nil
            ? vm.tasks
            : vm.tasks.filter { $0.frequency == selectedFilter }
        guard badDayActive else { return base }
        func rank(_ d: TaskDifficulty) -> Int { d == .easy ? 0 : (d == .medium ? 1 : 2) }
        let daily = base.filter { $0.frequency == .daily }
        return Array(daily.sorted { rank($0.difficulty) < rank($1.difficulty) }.prefix(3))
    }

    private var nextTask: CleaningTask? {
        guard !badDayActive, selectedFilter == nil else { return nil }
        return vm.tasks.first(where: { !$0.isDone && $0.frequency == .daily && $0.difficulty == .easy })
            ?? vm.tasks.first(where: { !$0.isDone && $0.frequency == .daily })
    }

    private var visibleTasks: [CleaningTask] {
        let pool = baseTasks.filter { $0.id != nextTask?.id }
        if openOnly { return pool.filter { !$0.isDone } }
        return pool.filter { !$0.isDone } + pool.filter { $0.isDone }
    }

    private var todayXP: Int {
        let cal = Calendar.current
        return vm.dailyStats
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.expEarned }
    }

    private var customTaskCount: Int {
        vm.tasks.filter { $0.isCustom }.count
    }

    private var limitReached: Bool {
        !premium.isPremium && customTaskCount >= PremiumStore.freeCustomTaskLimit
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    progressHeader
                    nextQuestSection
                    bannersSection
                    badDayBanner
                    filterSection
                    taskGridSection
                    seasonSection
                    activeBoostsRow
                    premiumFooter
                }
                .padding(.top, 8)
                .padding(.bottom, 170)
            }
            .background(KenneyBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
                    .padding(.top, 140)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAddTask) {
                TasksTabView.AddTaskView(vm: vm)
            }
            .sheet(isPresented: $showPaywall) {
                PremiumPaywallView()
            }
            .sheet(isPresented: $showRandomQuest) {
                RandomQuestView(vm: vm)
            }
            .sheet(isPresented: $showBreakdown) {
                QuestBreakdownView(vm: vm)
            }
            .onAppear {
                vm.checkDailyReset()
                badDayActive = BadDay.isActiveToday
            }
            .onChange(of: vm.todayTasksCompleted) { _, n in
                if n > 0 { SeasonalEvents.claimDailyBonus(vm: vm) }
            }
        }
    }

    private func openAddTask() {
        if limitReached {
            HapticManager.impact(.soft)
            showPaywall = true
        } else {
            showAddTask = true
        }
    }

    // MARK: Postęp dnia + akcje
    private var progressHeader: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done  = daily.filter { $0.isDone }.count
        let p     = daily.isEmpty ? 0.0 : Double(done) / Double(daily.count)
        let message: String = {
            if daily.isEmpty { return "Dodaj pierwsze zadanie" }
            if p >= 1 { return "Wszystko zrobione!" }
            if done == 0 { return "Zacznij od najmniejszego zadania" }
            if p >= 0.5 { return "Ponad połowa, jedziesz!" }
            return "Dobrze Ci idzie, tak trzymaj"
        }()
        return VStack(spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.orange.opacity(0.18), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: p)
                        .stroke(
                            LinearGradient(colors: [.orange, .yellow],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(p * 100))%")
                        .font(.caption.weight(.heavy))
                        .contentTransition(.numericText())
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Misje dnia: \(done) z \(daily.count)")
                        .font(.headline)
                    Text(message)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.orange)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("+\(todayXP)")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(.blue)
                        .contentTransition(.numericText())
                    Text("XP dziś")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            HStack(spacing: 10) {
                Button {
                    openAddTask()
                } label: {
                    Label("Dodaj zadanie", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.bold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(.blue)
                .accessibilityLabel("Dodaj zadanie")

                if vm.chaosModeActive {
                    Label("Chaos", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.red)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(Color.red.opacity(0.12)))
                }

                Spacer(minLength: 0)

                Menu {
                    Button { showRandomQuest = true } label: {
                        Label("Losuj quest", systemImage: "dice")
                    }
                    Button { showBreakdown = true } label: {
                        Label("Podziel quest", systemImage: "wand.and.stars")
                    }
                    Divider()
                    Button {
                        HapticManager.impact(vm.chaosModeActive ? .soft : .heavy)
                        vm.toggleChaosMode()
                    } label: {
                        Label(vm.chaosModeActive ? "Wyłącz Chaos Mode" : "Chaos Mode",
                              systemImage: vm.chaosModeActive ? "xmark.circle" : "bolt.fill")
                    }
                    if !badDayActive && BadDay.isAvailable {
                        Button {
                            if BadDay.activate() {
                                withAnimation { badDayActive = true }
                                HapticManager.impact(.soft)
                            }
                        } label: {
                            Label("Zły dzień (raz w tygodniu)", systemImage: "bed.double.fill")
                        }
                    }
                } label: {
                    Label("Więcej", systemImage: "ellipsis.circle.fill")
                        .font(.caption.weight(.bold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .tint(.secondary)
                .accessibilityLabel("Więcej opcji")
            }
        }
        .kenneyCard(accent: .orange, padding: 12)
        .padding(.horizontal)
        .animation(.snappy, value: done)
    }

    // MARK: Zacznij od tego
    @ViewBuilder
    private var nextQuestSection: some View {
        if let next = nextTask {
            VStack(alignment: .leading, spacing: 8) {
                Label("Zacznij od tego", systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.orange)
                    .padding(.horizontal, 4)
                TaskRowView(
                    title: next.title,
                    exp: next.exp,
                    isDone: next.isDone,
                    category: next.category,
                    difficulty: next.difficulty,
                    onToggle: { vm.toggle(task: next) }
                )
            }
            .padding(.horizontal)
        }
    }

    // MARK: Bannery
    @ViewBuilder
    private var bannersSection: some View {
        if vm.showDailyPenaltyBanner {
            PenaltyBannerView(hpLost: vm.dailyPenaltyAmount)
                .padding(.horizontal, 16)
                .transition(AnyTransition.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut, value: vm.showDailyPenaltyBanner)
        }
        if vm.showWeeklyResetBanner {
            WeeklyResetBannerView()
                .padding(.horizontal, 16)
                .transition(AnyTransition.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut, value: vm.showWeeklyResetBanner)
        }
    }

    // MARK: Zły dzień
    @ViewBuilder
    private var badDayBanner: some View {
        if badDayActive {
            HStack(spacing: 10) {
                Image(systemName: "bed.double.fill")
                    .font(.title2)
                    .foregroundStyle(.indigo)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Zły dzień: tryb minimum")
                        .font(.subheadline).bold()
                    Text("Widzisz tylko 3 najłatwiejsze zadania. Dziś nie ma kar, a seria jest bezpieczna.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cofnij") {
                    BadDay.cancel()
                    withAnimation { badDayActive = false }
                    HapticManager.impact(.soft)
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.12)))
            .padding(.horizontal)
        }
    }

    // MARK: Wydarzenie sezonowe
    @ViewBuilder
    private var seasonSection: some View {
        if let event = SeasonalEvents.current() {
            HStack(spacing: 10) {
                Text(event.emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.name)
                        .font(.subheadline).bold()
                    Text("Pierwszy quest dnia: +25 złota, +25 XP i szansa na przedmiot · jeszcze \(SeasonalEvents.daysLeft(event)) dni")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.green.opacity(0.12)))
            .padding(.horizontal)
        }
    }

    // MARK: Aktywne boosty
    @ViewBuilder
    private var activeBoostsRow: some View {
        let boosts = vm.profile.activeBoosts.filter { Date() < $0.value }
        if !boosts.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(boosts.keys), id: \.self) { key in
                        BoostBadgeView(key: key, expiry: boosts[key]!)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: Filtry
    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(label: "Do zrobienia", icon: "circle.dashed", color: .green,
                           isSelected: openOnly) {
                    withAnimation(.snappy) { openOnly.toggle() }
                }
                FilterChip(label: "Wszystkie", icon: "list.bullet", color: .gray,
                           isSelected: selectedFilter == nil) {
                    withAnimation(.snappy) { selectedFilter = nil }
                }
                FilterChip(label: "Dzienne", icon: "sun.max.fill", color: .orange,
                           isSelected: selectedFilter == .daily) {
                    withAnimation(.snappy) { selectedFilter = .daily }
                }
                FilterChip(label: "Tygodniowe", icon: "calendar.badge.clock", color: .blue,
                           isSelected: selectedFilter == .weekly) {
                    withAnimation(.snappy) { selectedFilter = .weekly }
                }
                FilterChip(label: "Miesięczne", icon: "calendar", color: .purple,
                           isSelected: selectedFilter == .monthly) {
                    withAnimation(.snappy) { selectedFilter = .monthly }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: Siatka zadań
    @ViewBuilder
    private var taskGridSection: some View {
        let tasks = visibleTasks
        if tasks.isEmpty {
            if nextTask == nil { emptyState }
        } else {
            let groups: [(String, String, Color, TaskFrequency)] = [
                ("Dzienne", "sun.max.fill", .orange, .daily),
                ("Tygodniowe", "calendar.badge.clock", .blue, .weekly),
                ("Miesięczne", "calendar", .purple, .monthly)
            ]
            ForEach(groups, id: \.0) { group in
                let items = tasks.filter { $0.frequency == group.3 }
                if !items.isEmpty {
                    let all = baseTasks.filter { $0.frequency == group.3 }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: group.1)
                                .foregroundColor(group.2)
                                .font(.caption.bold())
                            Text(group.0)
                                .font(.subheadline).bold()
                                .foregroundColor(group.2)
                            Spacer()
                            KenneyStatusBadge(text: "\(all.filter { $0.isDone }.count)/\(all.count)", color: group.2)
                        }
                        .padding(.horizontal, 16)

                        LazyVStack(spacing: FocusSpace.s) {
                            ForEach(items) { task in
                                TaskRowView(
                                    title: task.title,
                                    exp: task.exp,
                                    isDone: task.isDone,
                                    category: task.category,
                                    difficulty: task.difficulty,
                                    variant: .compact,
                                    onToggle: { vm.toggle(task: task) }
                                )
                                .contextMenu {
                                    if task.isCustom {
                                        Button(role: .destructive) {
                                            vm.deleteTask(at: IndexSet(integer: 0), in: [task])
                                        } label: {
                                            Label("Usuń zadanie", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }

    // MARK: Premium
    @ViewBuilder
    private var premiumFooter: some View {
        if premium.isPremium {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .foregroundStyle(.orange)
                Text("Premium aktywne — dziękujemy!")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
        } else {
            PremiumUpsellCard(
                title: "Własne zadania: \(min(customTaskCount, PremiumStore.freeCustomTaskLimit)) z \(PremiumStore.freeCustomTaskLimit)",
                message: "W Premium dodasz ich bez limitu, a do tego odblokujesz wszystkie motywy, pełne statystyki i kopię w iCloud."
            ) {
                showPaywall = true
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: Pusty stan
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image("kenneyCheckmark")
                .resizable()
                .scaledToFit()
                .frame(width: 48, height: 48)
            Text(baseTasks.isEmpty ? "Brak zadań w tej kategorii" : "Wszystko zrobione!")
                .font(.headline)
            if openOnly && !baseTasks.isEmpty {
                KenneyPrimaryButton(title: "Pokaż zrobione", color: .blue, compact: true) {
                    withAnimation(.snappy) { openOnly = false }
                }
            } else {
                KenneyPrimaryButton(title: "Dodaj zadanie", icon: "plus", color: .blue, compact: true) {
                    openAddTask()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .kenneyCard(accent: .orange)
        .padding(.horizontal)
    }
}

// MARK: - Pixelowa ikona kategorii
private struct QuestPixelGlyph: View {
    let rows: [String]
    let tint: Color
    var size: CGFloat = 14

    var body: some View {
        PixelGridView(rows: rows,
                      palette: ["#": tint, "+": tint.opacity(0.55), "w": Color.white.opacity(0.9)],
                      size: size)
    }
}

// MARK: - Segmentowy pasek postępu
private struct SegmentProgressBar: View {
    var progress: Double
    var tint: Color
    var segments: Int = 8
    var height: CGFloat = 5

    private var clamped: Double { min(max(progress, 0), 1) }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<segments, id: \.self) { i in
                let filled = (Double(i) + 1) / Double(segments) <= clamped + 0.001
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(filled ? tint : tint.opacity(0.18))
            }
        }
        .frame(height: height)
        .animation(.snappy, value: clamped)
    }
}

// MARK: - Kafelek questa
private struct QuestTile: View {
    let task: CleaningTask
    let onToggle: () -> Void

    private var tint: Color { task.category.swiftUIColor }

    private var frequencyLabel: String {
        switch task.frequency {
        case .daily:   return "Codziennie"
        case .weekly:  return "Co tydzień"
        case .monthly: return "Co miesiąc"
        }
    }

    private var difficultyLabel: String {
        switch task.difficulty {
        case .easy:   return "łatwe"
        case .medium: return "średnie"
        case .hard:   return "trudne"
        }
    }

    private var difficultyFill: Double {
        switch task.difficulty {
        case .easy:   return 0.33
        case .medium: return 0.66
        case .hard:   return 1.0
        }
    }

    private var glyphRows: [String] {
        let name = task.category.rawValue.lowercased()
        if name.contains("kuch")     { return Self.sprites[0] }
        if name.contains("łazien") || name.contains("lazien") { return Self.sprites[1] }
        if name.contains("salon") || name.contains("pok") { return Self.sprites[2] }
        if name.contains("sypial") || name.contains("łóż") || name.contains("loz") { return Self.sprites[3] }
        if name.contains("biur") || name.contains("prac") { return Self.sprites[4] }
        if name.contains("pran") || name.contains("ubran") { return Self.sprites[5] }
        if name.contains("śmie") || name.contains("smie") { return Self.sprites[6] }
        return Self.sprites[7]
    }

    private static let sprites: [[String]] = [
        ["........", "..####..", ".######.", "#w####w#", "#w####w#", "#w####w#", ".######.", "..####.."],
        ["...##...", "..####..", ".#####+.", "#######+", "#######+", ".######.", "..####..", "...##..."],
        ["........", "#......#", "########", "#++++++#", "#++++++#", "########", "#......#", "........"],
        ["........", "#......#", "#wwwwww#", "########", "#++++++#", "#++++++#", "########", "........"],
        ["........", "..####..", ".######.", "########", "#......#", "#......#", "#......#", "........"],
        ["..####..", ".######.", "########", "#.####.#", "..####..", "..####..", "..####..", "........"],
        ["........", "..####..", ".######.", "#++++++#", "#+#++#+#", "#++++++#", ".######.", "..####.."],
        ["....##..", "...##...", "..##....", ".##.....", "##......", "#.#.....", "..#.....", "...#...."],
    ]

    var body: some View {
        Button {
            if !task.isDone {
                SoundManager.shared.playCoin()
            }
            onToggle()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(task.isDone ? FocusPalette.success : tint)
                    Spacer(minLength: 4)
                    if !task.isDone {
                        Text("+\(task.exp) XP")
                            .font(FocusType.metaStrong)
                            .foregroundStyle(FocusPalette.text)
                            .padding(.horizontal, FocusSpace.s)
                            .padding(.vertical, FocusSpace.xxs)
                            .background(Capsule().fill(tint.opacity(0.22)))
                    }
                }

                Text(task.title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(task.isDone ? FocusPalette.textSecondary : FocusPalette.text)
                    .strikethrough(task.isDone, color: FocusPalette.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)

                HStack(spacing: 5) {
                    QuestPixelGlyph(rows: glyphRows, tint: tint, size: 14)
                        .opacity(task.isDone ? 0.4 : 1)
                    Text(task.category.rawValue)
                        .lineLimit(1)
                    Text("·")
                        .opacity(0.5)
                    Text(frequencyLabel)
                        .lineLimit(1)
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(FocusPalette.textSecondary)

                SegmentProgressBar(progress: difficultyFill, tint: tint)
                    .opacity(task.isDone ? 0.35 : 1)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                        .fill(task.isDone ? FocusPalette.canvas : FocusPalette.surface)
                    if !task.isDone {
                        RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                            .fill(tint.opacity(0.14))
                    }
                }
            }
            .overlay(alignment: .topTrailing) {
                if !task.isDone {
                    Text(difficultyLabel)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(tint.opacity(0.18)))
                        .padding(8)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(task.isDone ? Color.clear : tint.opacity(0.35), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(task.isDone ? .success : .impact(weight: .light), trigger: task.isDone)
        .animation(.snappy, value: task.isDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(task.title), \(task.category.rawValue), \(task.exp) XP, \(difficultyLabel), \(task.isDone ? "ukończone" : "do zrobienia")")
        .accessibilityHint(task.isDone
            ? "Podwójne dotknięcie oznacza zadanie jako nieukończone"
            : "Podwójne dotknięcie oznacza zadanie jako ukończone")
    }
}
