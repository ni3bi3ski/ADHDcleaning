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
            HomeView(vm: vm, settings: settings)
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
                .badge(vm.profile.pointsToAllocate)
                .tag(4)
        }
        .tint(settings.colorFor(settings.accentColorName))
        .tabViewStyle(.sidebarAdaptable)
        .fontDesign(fantasyActive ? (FantasyFont(rawValue: fantasyFont) ?? .standard).design : Font.Design.rounded)
        .preferredColorScheme(fantasyActive ? ColorScheme.dark : nil)
        .fullScreenCover(isPresented: Binding(
            get: { premium.isReady && !premium.isPremium },
            set: { _ in }
        )) {
            PremiumLockView()
        }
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
            if !vm.showLevelUpBanner && vm.activeBanner == nil {
                GainPopOverlay(experience: vm.experience, gold: vm.gold)
                    .padding(.top, 120)
                    .transition(.opacity)
            }
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                switch vm.activeBanner {
                case .achievement:
                    if let ach = vm.newlyUnlockedAchievement {
                        AchievementBannerView(achievement: ach)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                case .challengeCompleted:
                    ChallengeCompletedBannerView()
                        .transition(.move(edge: .top).combined(with: .opacity))
                case .dailyPenalty:
                    DailyInviteBannerView()
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                case .weeklyReset:
                    WeeklyResetBannerView()
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                case .none:
                    EmptyView()
                }
            }
            .padding(.top, 8)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: vm.activeBanner)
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
    @State private var showPomodoro    = false
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @State private var selectedFilter: TaskFrequency? = nil
    @State private var openOnly = true
    @AppStorage("quests.listCollapsed") private var listCollapsed = false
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
        return vm.recommendedTask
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
                    badDayBanner
                    filterSection
                    taskGridSection
                    seasonSection
                    activeBoostsRow
                    premiumFooter
                }
                .padding(.top, hudTopInset)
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
            .sheet(isPresented: $showPomodoro) {
                PomodoroView(vm: vm)
            }
            .onAppear {
                pomodoro.vm = vm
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

    // MARK: Przyciski akcji
    private var questActionButtons: some View {
        HStack(spacing: FocusSpace.s) {
            actionTile(icon: "timer",
                       title: pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                       tint: Dopamine.tangerine, highlighted: pomodoro.running,
                       label: "Pomodoro") { showPomodoro = true }
            actionTile(icon: "plus", title: "Zadanie", tint: Dopamine.mint,
                       label: "Dodaj zadanie") { openAddTask() }
            actionTile(icon: "dice.fill", title: "Losuj", tint: Dopamine.lemon,
                       label: "Losuj quest") { showRandomQuest = true }
            actionTile(icon: "list.bullet.indent", title: "Rozbij", tint: Dopamine.rgb(0xFF8FBF),
                       label: "Rozbij zadanie na kroki") { showBreakdown = true }
        }
    }

    private func actionTile(icon: String, title: String, tint: Color,
                            highlighted: Bool = false, label: String? = nil,
                            action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.impact(.light)
            action()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.body.weight(.bold))
                    .foregroundStyle(tint)
                Text(L10n.name(title))
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.text)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, FocusSpace.s)
            .tileCard(tint: tint)
            .overlay {
                if highlighted {
                    RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                        .strokeBorder(tint, lineWidth: 2)
                }
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(L10n.name(label ?? title))
    }

    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    // MARK: Postęp dnia + akcje
    private var progressHeader: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done  = daily.filter { $0.isDone }.count
        let open  = vm.tasks.filter { !$0.isDone }.count
        return VStack(spacing: 14) {
            if vm.chaosModeActive {
                HStack(spacing: 12) {
                    Label("Chaos", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FocusPalette.danger)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Color.red.opacity(0.12)))
                    Spacer()
                }
            }

            HStack(spacing: FocusSpace.s) {
                questStat(value: "\(done)/\(daily.count)", label: "Dziś",
                          icon: "checkmark.circle.fill", tint: FocusPalette.success)
                questStat(value: "+\(todayXP)", label: "XP dziś",
                          icon: "bolt.fill", tint: FocusPalette.action)
                Button {
                    HapticManager.impact(.light)
                    withAnimation(.snappy) { openOnly.toggle() }
                } label: {
                    questStat(value: "\(openOnly ? open : vm.tasks.count)",
                              label: openOnly ? "Do zrobienia" : "Z zrobionymi",
                              icon: openOnly ? "circle.dashed" : "list.bullet",
                              tint: FocusPalette.warning,
                              highlighted: openOnly)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Przełącza między otwartymi a wszystkimi zadaniami")
            }
            .animation(.snappy, value: done)

            questActionButtons
        }
        .padding(.horizontal, 16)
    }

    private func questStat(value: String, label: String, icon: String, tint: Color, highlighted: Bool = false) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
            Text(value)
                .font(FocusType.number)
                .foregroundStyle(FocusPalette.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText())
            Text(L10n.name(label))
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, FocusSpace.s)
        .tileCard(tint: tint)
        .overlay {
            if highlighted {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(tint, lineWidth: 2)
            }
        }
    }

    // MARK: Zacznij od tego
    @ViewBuilder
    private var nextQuestSection: some View {
        if let next = nextTask {
            VStack(alignment: .leading, spacing: 0) {
                Label("Zacznij od tego", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Color.orange)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                Divider().padding(.leading, 16)
                CardQuestRow(
                    title: next.title,
                    exp: next.exp,
                    isDone: next.isDone,
                    category: next.category,
                    difficulty: next.difficulty,
                    onToggle: { vm.toggle(task: next) }
                )
                .padding(.horizontal, 8)
            }
            .questCard(tint: .orange)
            .padding(.horizontal, 16)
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
                        .font(.headline)
                        .foregroundStyle(FocusPalette.text)
                    Text("Widzisz tylko 3 najłatwiejsze zadania. Dziś nie ma kar, a seria jest bezpieczna.")
                        .font(.caption)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                Spacer()
                Button("Cofnij") {
                    BadDay.cancel()
                    withAnimation { badDayActive = false }
                    HapticManager.impact(.soft)
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(FocusPalette.action)
                .frame(minWidth: 56, minHeight: 44)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .questCard(tint: .indigo)
            .padding(.horizontal, 16)
        }
    }

    // MARK: Wydarzenie sezonowe
    @ViewBuilder
    private var seasonSection: some View {
        if let event = SeasonalEvents.current() {
            HStack(spacing: 10) {
                Text(event.emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.name(event.name))
                        .font(.headline)
                        .foregroundStyle(FocusPalette.text)
                    Text("Pierwszy quest dnia: +25 złota, +25 XP i szansa na przedmiot · jeszcze \(SeasonalEvents.daysLeft(event)) dni")
                        .font(.caption)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .questCard(tint: .green)
            .padding(.horizontal, 16)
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
        HStack(spacing: 4) {
            freqSegment(L10n.name("Wszystkie"), on: selectedFilter == nil) { pickFilter(nil) }
            freqSegment(L10n.name("Dzienne"), on: selectedFilter == .daily) { pickFilter(.daily) }
            freqSegment(L10n.name("Tygodniowe"), on: selectedFilter == .weekly) { pickFilter(.weekly) }
            freqSegment(L10n.name("Miesięczne"), on: selectedFilter == .monthly) { pickFilter(.monthly) }
        }
        .padding(4)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .padding(.horizontal, 16)
    }

    private func pickFilter(_ f: TaskFrequency?) {
        if selectedFilter == f {
            listCollapsed.toggle()
        } else {
            selectedFilter = f
            listCollapsed = false
        }
    }

    private func freqSegment(_ label: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.impact(.light)
            withAnimation(.snappy) { action() }
        } label: {
            HStack(spacing: 4) {
                Text(label)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if on {
                    Image(systemName: listCollapsed ? "chevron.down" : "chevron.up")
                        .font(.system(size: 9, weight: .heavy))
                }
            }
            .foregroundStyle(on ? Color.white : FocusPalette.text)
            .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(on ? FocusPalette.action : Color.clear)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityHint(on ? (listCollapsed ? "Dotknij ponownie, aby rozwinąć listę" : "Dotknij ponownie, aby zwinąć listę") : "")
    }

    // MARK: Siatka zadań
    @ViewBuilder
    private var taskGridSection: some View {
        if !listCollapsed {
            taskCards
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    @ViewBuilder
    private var taskCards: some View {
        let tasks = visibleTasks
        if tasks.isEmpty {
            if nextTask == nil { emptyState }
        } else {
            let groups: [(String, String, Color, TaskFrequency)] = [
                (L10n.name("Dzienne"), "sun.max.fill", .orange, .daily),
                (L10n.name("Tygodniowe"), "calendar.badge.clock", .blue, .weekly),
                (L10n.name("Miesięczne"), "calendar", .purple, .monthly)
            ]
            ForEach(groups, id: \.0) { group in
                let items = tasks.filter { $0.frequency == group.3 }
                if !items.isEmpty {
                    let all = baseTasks.filter { $0.frequency == group.3 }
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Image(systemName: group.1)
                                .foregroundStyle(group.2)
                                .font(.caption.bold())
                            Text(group.0)
                                .font(.headline)
                                .foregroundStyle(group.2)
                            Spacer()
                            Text("\(all.filter { $0.isDone }.count)/\(all.count)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(group.2)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .accessibilityAddTraits(.isHeader)

                        ForEach(items) { task in
                            Divider().padding(.leading, 16)
                            CardQuestRow(
                                title: task.title,
                                exp: task.exp,
                                isDone: task.isDone,
                                category: task.category,
                                difficulty: task.difficulty,
                                onToggle: { vm.toggle(task: task) }
                            )
                            .padding(.horizontal, 8)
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
                    .questCard(tint: group.2)
                    .padding(.horizontal, 16)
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
                title: L10n.isEnglish ? "Custom tasks: \(min(customTaskCount, PremiumStore.freeCustomTaskLimit)) of \(PremiumStore.freeCustomTaskLimit)" : "Własne zadania: \(min(customTaskCount, PremiumStore.freeCustomTaskLimit)) z \(PremiumStore.freeCustomTaskLimit)",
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
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 44))
                .foregroundStyle(FocusPalette.success)
            Text(baseTasks.isEmpty ? "Brak zadań w tej kategorii" : "Wszystko zrobione!")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(FocusPalette.text)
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
        .padding(.vertical, 28)
        .questCard(tint: .green)
        .padding(.horizontal, 16)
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

                Text(L10n.name(task.title))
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
        .accessibilityLabel("\(L10n.name(task.title)), \(task.category.rawValue), \(task.exp) XP, \(difficultyLabel), \(task.isDone ? "ukończone" : "do zrobienia")")
        .accessibilityHint(task.isDone
            ? "Podwójne dotknięcie oznacza zadanie jako nieukończone"
            : "Podwójne dotknięcie oznacza zadanie jako ukończone")
    }
}


// MARK: - Styl kart zakładki Questy

private extension View {
    func questCard(tint: Color = .gray) -> some View {
        self.kenneyCard(accent: tint, padding: 0)
    }

    func tileCard(tint: Color = .gray) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(FocusPalette.border, lineWidth: 1)
            }
    }
}
