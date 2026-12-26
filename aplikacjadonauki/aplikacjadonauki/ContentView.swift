import SwiftUI

struct ContentView: View {
    @StateObject private var vm       = AppViewModel()
    @StateObject private var settings = SettingsStore()
    @State private var selectedTab    = 0
    @ObservedObject private var game = GameStore.shared
    @State private var showTitle      = true
    @AppStorage("fantasy.font") private var fantasyFont = FantasyFont.standard.rawValue

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeTab(vm: vm, settings: settings, selectedTab: $selectedTab)
                .tabItem { Label { Text("Główna") } icon: { PixelTabIcon.image(.home) } }
                .tag(0)

            TasksTabView(vm: vm)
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
        .fontDesign(game.theme == .fantasy ? (FantasyFont(rawValue: fantasyFont) ?? .standard).design : Font.Design.rounded)
        .preferredColorScheme(game.theme == .fantasy ? ColorScheme.dark : nil)
        .onAppear { vm.ensureAvatarExtras() }
        .onChange(of: vm.shopItems.count) { _, _ in vm.ensureAvatarExtras() }
        .modifier(HUDPlacement(vm: vm, accent: settings.colorFor(settings.accentColorName)))
        .overlay(alignment: .top) {
            GainPopOverlay(experience: vm.experience, gold: vm.gold)
                .padding(.top, 120)
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                if vm.showAchievementBanner, let ach = vm.newlyUnlockedAchievement {
                    AchievementBannerView(achievement: ach)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                if vm.showChallengeCompletedBanner {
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
        .onChange(of: vm.profile.totalTasksCompleted) { _, _ in
            HeroMissions.shared.evaluate(vm: vm)
            OneShotTasks.scheduleCleanup(vm: vm)
        }
    }
}

// MARK: - HomeTab
private struct HomeTab: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore
    @Binding var selectedTab: Int

    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared

    @State private var showPomodoro = false
    @State private var showGoals = false
    @State private var showMood = false
    @State private var showNext = false

    private var accent: Color {
        settings.colorFor(settings.accentColorName)
    }

    private var dailyTasks: [CleaningTask] {
        vm.tasks.filter { $0.frequency == .daily }
    }

    private var dailyDone: Int {
        dailyTasks.filter { $0.isDone }.count
    }

    private var rewardCount: Int {
        var count = 0
        if game.canClaimToday { count += 1 }
        if !vm.hasSpunWheelToday { count += 1 }
        count += ChestTier.allCases.reduce(0) { $0 + game.chestCount($1) }
        return count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                KenneyBackground(accent: accent)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: FocusSpace.l) {
                        dayHeader
                        primaryQuest
                        if rewardCount > 0 { rewardBar }
                        nextSection
                        toolsRow
                        if vm.profile.pointsToAllocate > 0 { pointsRow }
                    }
                    .padding(.horizontal, FocusSpace.l)
                    .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 720 : .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64)
                    .padding(.bottom, 100)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPomodoro) {
                PomodoroView(vm: vm)
            }
            .sheet(isPresented: $showGoals) {
                GoalsView(vm: vm, accent: accent)
            }
            .sheet(isPresented: $showMood) {
                moodSheet
            }
            .sheet(isPresented: $showNext) {
                nextSheet
            }
            .onAppear { pomodoro.vm = vm }
        }
    }

    private var dayHeader: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Dziś")
                    .font(FocusType.screenTitle)
                    .foregroundStyle(FocusPalette.text)

                Spacer()

                Text("\(dailyDone) z \(dailyTasks.count)")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)

                Menu {
                    Button("Cele") { showGoals = true }
                    Button("Nastrój") { showMood = true }
                    Button("Statystyki") { selectedTab = 2 }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                .accessibilityLabel("Więcej")
            }

            ProgressView(
                value: Double(dailyDone),
                total: Double(max(dailyTasks.count, 1))
            )
            .tint(accent)
        }
    }

    @ViewBuilder
    private var primaryQuest: some View {
        if let task = vm.pendingTasks.first {
            VStack(alignment: .leading, spacing: FocusSpace.m) {
                Text("TERAZ")
                    .font(FocusType.metaStrong)
                    .tracking(1.2)
                    .foregroundStyle(accent)

                Text(task.title)
                    .font(FocusType.section)
                    .foregroundStyle(FocusPalette.text)
                    .lineLimit(2)

                HStack(spacing: FocusSpace.xs) {
                    Image(systemName: task.category.icon)
                    Text(task.category.rawValue)
                    Text("·")
                    Text(String(repeating: "★", count: stars(for: task.difficulty)))
                    Text("·")
                    Text("+\(task.exp) XP")
                }
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)

                Button {
                    HapticManager.notification(true)
                    SoundManager.shared.playTick()
                    vm.toggle(task: task)
                } label: {
                    Label("Zrobione", systemImage: "checkmark")
                }
                .buttonStyle(FocusPrimaryButtonStyle())
            }
            .focusCard(accent: accent, emphasis: .primary)
        } else {
            VStack(alignment: .leading, spacing: FocusSpace.m) {
                Text("Wszystko na dziś zrobione")
                    .font(FocusType.section)
                    .foregroundStyle(FocusPalette.text)

                Text("Możesz odpocząć albo dodać coś małego.")
                    .font(FocusType.body)
                    .foregroundStyle(FocusPalette.textSecondary)

                Button("Dodaj quest") {
                    selectedTab = 1
                }
                .buttonStyle(FocusSecondaryButtonStyle())
            }
            .focusCard(accent: accent)
        }
    }

    private var rewardBar: some View {
        Button {
            HapticManager.impact(.light)
            game.showRewards = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "gift.fill")
                    .font(.body)
                    .foregroundStyle(accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Do odebrania")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)

                    Text("\(rewardCount) do odbioru")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(FocusPalette.textSecondary)
            }
        }
        .buttonStyle(.plain)
        .focusCard(accent: accent)
    }

    @ViewBuilder
    private var nextSection: some View {
        let next = Array(vm.pendingTasks.dropFirst().prefix(2))

        if !next.isEmpty {
            VStack(alignment: .leading, spacing: FocusSpace.s) {
                HStack {
                    Text("Następne")
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.textSecondary)

                    Spacer()

                    if vm.pendingTasks.count > 3 {
                        Button("Wszystkie") {
                            showNext = true
                        }
                        .font(FocusType.metaStrong)
                        .foregroundStyle(accent)
                    }
                }

                ForEach(next, id: \.id) { task in
                    TaskRowView(
                        title: task.title,
                        exp: task.exp,
                        isDone: task.isDone,
                        category: task.category,
                        difficulty: task.difficulty,
                        onToggle: { vm.toggle(task: task) }
                    )
                }
            }
        }
    }

    private var toolsRow: some View {
        HStack(spacing: FocusSpace.s) {
            toolButton(
                title: pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                icon: "timer"
            ) {
                showPomodoro = true
            }

            toolButton(title: "Cele", icon: "target") {
                showGoals = true
            }

            toolButton(title: "Nastrój", icon: "face.smiling") {
                showMood = true
            }
        }
    }

    private func toolButton(
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: FocusSpace.xs) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(FocusType.metaStrong)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(FocusSecondaryButtonStyle())
    }

    private var pointsRow: some View {
        Button {
            selectedTab = 2
        } label: {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(FocusPalette.warning)

                Text("Masz \(vm.profile.pointsToAllocate) punkt(y) do rozdania")
                    .font(FocusType.bodyStrong)
                    .foregroundStyle(FocusPalette.text)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
        }
        .buttonStyle(.plain)
        .focusCard(accent: FocusPalette.warning)
    }

    private var moodSheet: some View {
        VStack(spacing: FocusSpace.l) {
            Text("Jak się dziś czujesz?")
                .font(FocusType.section)

            HStack(spacing: FocusSpace.s) {
                ForEach(MoodLevel.allCases) { mood in
                    Button {
                        vm.logMood(mood)
                        showMood = false
                    } label: {
                        MoodIconView(mood: mood, size: 44)
                            .frame(width: 56, height: 56)
                            .background {
                                Circle()
                                    .fill(vm.currentMood == mood
                                          ? accent.opacity(0.18)
                                          : Color.clear)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(mood.rawValue)
                }
            }
        }
        .padding(FocusSpace.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(FocusPalette.canvas)
        .presentationDetents([.height(190)])
    }

    private var nextSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.s) {
                    ForEach(Array(vm.pendingTasks.dropFirst()), id: \.id) { task in
                        TaskRowView(
                            title: task.title,
                            exp: task.exp,
                            isDone: task.isDone,
                            category: task.category,
                            difficulty: task.difficulty,
                            onToggle: { vm.toggle(task: task) }
                        )
                    }
                }
                .padding(FocusSpace.l)
            }
            .background(FocusPalette.canvas)
            .navigationTitle("Kolejne questy")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func stars(for difficulty: TaskDifficulty) -> Int {
        switch difficulty {
        case .easy: return 1
        case .medium: return 2
        case .hard: return 3
        }
    }

    private func mmss(_ time: TimeInterval) -> String {
        let seconds = Int(time.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
