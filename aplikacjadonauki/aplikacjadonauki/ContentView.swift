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
            HomeTab(vm: vm, settings: settings)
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
        .dsTheme(accent: settings.colorFor(settings.accentColorName))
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
                TitleScreenView(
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

    @State private var showShop       = false
    @State private var showStatsSheet = false
    @State private var showPomodoro   = false
    @State private var showGoals      = false
    @ObservedObject private var game      = GameStore.shared
    @ObservedObject private var pomodoro  = PomodoroEngine.shared
    @ObservedObject private var hero      = HeroMissions.shared

    private var accentColor: Color {
        settings.colorFor(settings.accentColorName)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                AppBackground(accent: accentColor)
                SparkleField(color: accentColor)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        heroCard
                        nowCard
                        quickRow
                        claimBar
                        if vm.profile.pointsToAllocate > 0 { allocateCard }
                        activeBoostsSection
                        goalsCard
                        moodCard
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? CGFloat(720) : CGFloat.infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64)
                    .padding(.bottom, 56)
                }
            }
            .overlay(alignment: .center) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showStatsSheet) {
                StatsTabView(vm: vm)
            }
            .sheet(isPresented: $showShop) {
                ShopView(vm: vm)
            }
            .sheet(isPresented: $showPomodoro) {
                PomodoroView(vm: vm)
            }
            .sheet(isPresented: $showGoals) {
                GoalsView(vm: vm, accent: accentColor)
            }
            .onAppear { pomodoro.vm = vm }
        }
    }

    // MARK: - Maskotka
    private var mascotEmoji: String { vm.profile.pets.first?.icon ?? "🧹" }

    private var mascotMessage: String {
        if vm.playerHP <= 25 { return "Uwaga, HP na wykończeniu! Zrób coś małego 💊" }
        if vm.pendingTasks.isEmpty { return "Wszystko zrobione. Jesteś legendą! 🏆" }
        if !vm.hasSpunWheelToday { return "Hej! Koło nagród czeka na Ciebie 🎡" }
        if vm.streak >= 3 { return "Seria \(vm.streak)! Nie psuj jej 🔥" }
        return "Jedno małe zadanie. Dasz radę! 💪"
    }

    // MARK: - Hero Card (kompaktowy: poziom, imię, postęp dnia)
    private var heroCard: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done = daily.filter { $0.isDone }.count
        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [accentColor, accentColor.opacity(0.6)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                PulseRing(color: accentColor)
                    .frame(width: 44, height: 44)
                Text("\(vm.level)")
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(accentColor.dsReadableOn)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(vm.profile.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(vm.profile.displayTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text("Dzienne \(done)/\(daily.count)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(accentColor)
                ProgressView(value: Double(done), total: Double(max(daily.count, 1)))
                    .tint(accentColor)
                    .frame(width: 84)
            }
        }
        .card(accent: accentColor, padding: 12)
    }

    // MARK: - Allocate Points Card
    private var allocateCard: some View {
        Button { showStatsSheet = true } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Color.yellow.opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.yellow).font(.title3)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Masz \(vm.profile.pointsToAllocate) punkt(y) do rozdania!")
                        .font(.subheadline).bold()
                    Text("Kliknij aby rozdzielić statystyki")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.yellow.opacity(0.10))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.yellow.opacity(0.35), lineWidth: 1))
            )
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Nastrój (jeden rząd)
    private var moodCard: some View {
        HStack(spacing: 4) {
            Text("Nastrój")
                .font(.subheadline.weight(.bold))
            Spacer(minLength: 4)
            ForEach(MoodLevel.allCases) { mood in
                let selected = vm.currentMood == mood
                Button { vm.logMood(mood) } label: {
                    Text(mood.rawEmoji)
                        .font(.title2)
                        .scaleEffect(selected ? 1.15 : 1)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(selected ? accentColor.opacity(0.2) : Color.clear))
                        .overlay(Circle().strokeBorder(selected ? accentColor.opacity(0.5) : Color.clear, lineWidth: 1.5))
                        .animation(.snappy, value: selected)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(mood.rawValue)
            }
        }
        .card(accent: accentColor, padding: 10)
        .sensoryFeedback(.selection, trigger: vm.currentMood)
    }

    // MARK: - Do odebrania (pokazuje się tylko, gdy coś czeka)
    private var claimables: [String] {
        var items: [String] = []
        if game.canClaimToday { items.append("Nagroda dnia") }
        if !vm.hasSpunWheelToday { items.append("Koło") }
        let chests = ChestTier.allCases.reduce(0) { $0 + game.chestCount($1) }
        if chests > 0 { items.append("Skrzynie (\(chests))") }
        return items
    }

    @ViewBuilder
    private var claimBar: some View {
        let items = claimables
        if !items.isEmpty {
            Button {
                HapticManager.impact(.light)
                game.showRewards = true
            } label: {
                HStack(spacing: 10) {
                    Text("🎁").font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Do odebrania")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                        Text(items.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text("ODBIERZ")
                        .font(.caption.weight(.black))
                        .foregroundStyle(accentColor.dsReadableOn)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(accentColor))
                }
                .card(accent: accentColor, padding: 12)
            }
            .buttonStyle(PressableStyle())
        }
    }

    // MARK: - Cele (jedna karta, szczegóły w arkuszu)
    private var goalsCard: some View {
        let daily = game.missionState?.missions ?? []
        let heroM = hero.state?.missions ?? []
        let done = daily.filter { $0.done }.count + heroM.filter { $0.done }.count
        let total = daily.count + heroM.count
        return Button {
            HapticManager.impact(.light)
            showGoals = true
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Cele", systemImage: "target")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                    Spacer()
                    Text("Dziś \(done)/\(total)")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(accentColor)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                ProgressView(value: Double(done), total: Double(max(total, 1)))
                    .tint(accentColor)
                if let boss = game.boss {
                    let pct = boss.maxHP > 0 ? Int(Double(boss.hp) / Double(boss.maxHP) * 100) : 0
                    Text(boss.defeated ? "⚔️ Boss tygodnia pokonany" : "⚔️ \(BossCatalog.name(boss.kind)) · \(pct)% HP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .card(accent: accentColor, padding: 14)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Teraz (kompaktowe: zadanie + duży przycisk)
    @ViewBuilder
    private var nowCard: some View {
        if let task = vm.pendingTasks.first {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill").font(.caption).foregroundColor(accentColor)
                        Text("Teraz").font(.caption.bold()).foregroundStyle(.secondary)
                        Text("\(task.exp) XP · \(task.exp / 3) 🪙")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text(task.title)
                        .font(.headline)
                        .lineLimit(2)
                    Text("\(mascotEmoji) \(mascotMessage)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Button {
                    HapticManager.notification(true)
                    SoundManager.shared.playTick()
                    vm.toggle(task: task)
                } label: {
                    Image(systemName: "checkmark")
                        .font(.title3.weight(.heavy))
                        .foregroundColor(accentColor.dsReadableOn)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(accentColor))
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Zrobione")
                .accessibilityHint("Oznacza zadanie \(task.title) jako zrobione")
            }
            .card(accent: accentColor, padding: 14)
        } else {
            MascotView(emoji: mascotEmoji, message: mascotMessage, accent: accentColor)
        }
    }

    // MARK: - Szybki rząd (Pomodoro, Nagrody)
    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    private var quickRow: some View {
        HStack(spacing: 10) {
            actionChip(emoji: "🍅",
                       title: pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                       tint: .red, disabled: false) {
                HapticManager.impact(.light)
                showPomodoro = true
            }
            actionChip(emoji: "🎁", title: "Nagrody", tint: .orange, disabled: false) {
                HapticManager.impact(.light)
                game.showRewards = true
            }
        }
    }

    private func actionChip(emoji: String, title: String, tint: Color, disabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(emoji).font(.title3)
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(tint.opacity(disabled ? 0.05 : 0.12)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(tint.opacity(disabled ? 0.1 : 0.25), lineWidth: 1))
            .opacity(disabled ? 0.6 : 1)
        }
        .buttonStyle(PressableStyle())
        .disabled(disabled)
    }

    // MARK: - Active Boosts
    @ViewBuilder
    private var activeBoostsSection: some View {
        let boosts = vm.profile.activeBoosts.filter { Date() < $0.value }
        if !boosts.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Aktywne boosty")
                    .font(.caption).bold().foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(boosts.keys), id: \.self) { key in
                            BoostBadgeView(key: key, expiry: boosts[key]!)
                        }
                    }
                }
            }
        }
    }
}
