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
    @AppStorage("home.today.open") private var todayOpen = true
    @AppStorage("home.team.open") private var teamOpen = false
    @State private var showStatsSheet = false

    private var accentColor: Color {
        settings.colorFor(settings.accentColorName)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                AppBackground(accent: accentColor)
                SparkleField(color: accentColor)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        heroCard
                        nowCard
                        if vm.profile.pointsToAllocate > 0 { allocateCard }
                        activeBoostsSection
                        actionsRow

                        sectionHeader("Dziś", isOpen: $todayOpen)
                        if todayOpen {
                            RewardsCard(vm: vm, accent: accentColor)
                            MissionsCard(vm: vm, accent: accentColor)
                            moodCard
                        }

                        sectionHeader("Drużyna i wyzwania", isOpen: $teamOpen)
                        if teamOpen {
                            BossCard(vm: vm, accent: accentColor)
                            HeroMissionsCard(vm: vm, accent: accentColor)
                            if let challenge = vm.weeklyChallenge {
                                WeeklyChallengeCardView(challenge: challenge)
                            }
                            FeaturesCard(vm: vm, accent: accentColor)
                        }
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

    // MARK: - Hero Card
    private var heroCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .fill(
                            LinearGradient(
                                colors: [accentColor.opacity(0.22), accentColor.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: accentColor.opacity(0.18), radius: 20, x: 0, y: 8)

            VStack(spacing: 12) {
                HStack(alignment: .center, spacing: 14) {
                    // Badge poziomu
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [accentColor, accentColor.opacity(0.6)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 52, height: 52)
                            .shadow(color: accentColor.opacity(0.5), radius: 10, x: 0, y: 4)
                        PulseRing(color: accentColor)
                            .frame(width: 52, height: 52)
                        VStack(spacing: 0) {
                            Text("LVL")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                            Text("\(vm.level)")
                                .font(.system(size: 22, weight: .black))
                                .foregroundColor(.white)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(vm.profile.name)
                                    .font(.title3).bold()
                                Text(vm.profile.displayTitle)
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "flame.fill")
                                    .foregroundColor(.orange)
                                    .font(.subheadline)
                                    .symbolEffect(.pulse)
                                Text("\(vm.streak) tyg.")
                                    .font(.subheadline).bold()
                                    .foregroundColor(.orange)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Capsule().fill(Color.orange.opacity(0.12)))
                        }

                        // XP Bar
                        VStack(alignment: .leading, spacing: 4) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.systemFill))
                                        .frame(height: 8)
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [accentColor, accentColor.opacity(0.7)],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * vm.levelProgress, height: 8)
                                        .animation(.spring(response: 0.6), value: vm.levelProgress)
                                }
                            }
                            .frame(height: 8)

                            HStack {
                                Text(vm.isMasterLevel ? "\(vm.experience) XP" : "\(Int(Double(vm.xpForNextLevel) * vm.levelProgress)) XP")
                                    .font(.caption2).foregroundStyle(.secondary)
                                    .contentTransition(.numericText())
                                    .animation(.snappy, value: vm.experience)
                                Spacer()
                                Text(vm.isMasterLevel ? "MAX" : "\(vm.xpForNextLevel) XP")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Divider().opacity(0.3)

                // HP + Gold + Zadania dziś
                HStack(spacing: 0) {
                    // HP
                    VStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "heart.fill").foregroundColor(.red).font(.caption)
                            Text("HP").font(.caption2).bold().foregroundStyle(.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.systemFill)).frame(height: 6)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: vm.playerHP > 50
                                                ? [.green, .mint]
                                                : vm.playerHP > 25
                                                    ? [.orange, .yellow]
                                                    : [.red, .orange],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * CGFloat(vm.playerHP) / 100.0, height: 6)
                                    .animation(.spring(response: 0.5), value: vm.playerHP)
                            }
                        }
                        .frame(height: 6)
                        Text("\(vm.playerHP)/100")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider().frame(height: 40).opacity(0.3)

                    // Gold
                    VStack(spacing: 4) {
                        Image(systemName: "dollarsign.circle.fill")
                            .font(.title3).foregroundColor(.yellow)
                        Text("\(vm.gold)")
                            .font(.title3).bold().foregroundColor(.yellow)
                            .contentTransition(.numericText())
                            .animation(.snappy, value: vm.gold)
                        Text("Gold").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider().frame(height: 40).opacity(0.3)

                    // Zadania dziś
                    VStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3).foregroundColor(.green)
                        Text("\(vm.tasks.filter { $0.isDone && $0.frequency == .daily }.count)")
                            .font(.title3).bold().foregroundColor(.green)
                        Text("Dziś").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .padding(.top, 4)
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
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.yellow.opacity(0.10))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.yellow.opacity(0.35), lineWidth: 1))
            )
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Nastrój (przeniesiony z Profilu)
    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Jak się czujesz?", systemImage: "face.smiling")
                .font(.headline)
            HStack(spacing: 8) {
                ForEach(MoodLevel.allCases) { mood in
                    let selected = vm.currentMood == mood
                    Button { vm.logMood(mood) } label: {
                        VStack(spacing: 4) {
                            Text(mood.rawEmoji)
                                .font(.title2)
                                .scaleEffect(selected ? 1.2 : 1)
                            Text(mood.rawValue)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(selected ? Color.primary : Color.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selected ? accentColor.opacity(0.16) : Color(.systemFill))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(selected ? accentColor.opacity(0.5) : Color.clear, lineWidth: 1.5)
                        )
                        .animation(.snappy, value: selected)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: accentColor)
        .sensoryFeedback(.selection, trigger: vm.currentMood)
    }

    // MARK: - Naglowek sekcji
    private func sectionHeader(_ title: String, isOpen: Binding<Bool>) -> some View {
        Button {
            HapticManager.impact(.light)
            withAnimation(.snappy) { isOpen.wrappedValue.toggle() }
        } label: {
            HStack {
                Text(title).font(.title3).bold().foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isOpen.wrappedValue ? 0 : -90))
            }
            .padding(.horizontal, 4)
            .padding(.top, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Teraz (szybkie zadanie + maskotka)
    @ViewBuilder
    private var nowCard: some View {
        if let task = vm.pendingTasks.first {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "bolt.fill").foregroundColor(accentColor)
                    Text("Teraz")
                        .font(.caption).bold().foregroundStyle(.secondary)
                    Spacer()
                }
                HStack(alignment: .top, spacing: 8) {
                    Text(mascotEmoji).font(.title3)
                    Text(mascotMessage)
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Text(task.title).font(.headline)
                HStack {
                    Label("\(task.exp) XP", systemImage: "bolt.fill")
                        .font(.caption).foregroundColor(.blue)
                    Label("\(task.exp / 3) Gold", systemImage: "dollarsign.circle.fill")
                        .font(.caption).foregroundColor(.yellow)
                    Spacer()
                    Button {
                        HapticManager.notification(true)
                        SoundManager.shared.playTick()
                        vm.toggle(task: task)
                    } label: {
                        Text("Zrobione ✓")
                            .font(.subheadline).bold()
                            .foregroundColor(.white)
                            .padding(.horizontal, 18).padding(.vertical, 8)
                            .background(Capsule().fill(accentColor))
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.systemBackground))
                    .shadow(color: accentColor.opacity(0.10), radius: 10, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(accentColor.opacity(0.2), lineWidth: 1)
            )
        } else {
            MascotView(emoji: mascotEmoji, message: mascotMessage, accent: accentColor)
        }
    }

    // MARK: - Actions Row
    private var actionsRow: some View {
        HStack(spacing: 12) {
            // Koło nagród
            Button {
                HapticManager.impact(.rigid)
                SoundManager.shared.playMagic()
                vm.spinWheel()
            } label: {
                VStack(spacing: 8) {
                    Text(vm.hasSpunWheelToday ? "✅" : "🎡").font(.largeTitle)
                    Text(vm.hasSpunWheelToday ? "Obrócono" : "Koło").font(.caption).bold()
                    Text(vm.hasSpunWheelToday ? "Jutro" : "Nagroda!").font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(vm.hasSpunWheelToday ? Color.gray.opacity(0.07) : Color.purple.opacity(0.10))
                        .overlay(RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(vm.hasSpunWheelToday ? Color.gray.opacity(0.15) : Color.purple.opacity(0.3), lineWidth: 1))
                )
            }
            .buttonStyle(PressableStyle())
            .disabled(vm.hasSpunWheelToday)

            // Chaos Mode
            Button {
                HapticManager.impact(vm.chaosModeActive ? .soft : .heavy)
                SoundManager.shared.playWhoosh()
                vm.toggleChaosMode()
            } label: {
                VStack(spacing: 8) {
                    Text(vm.chaosModeActive ? "🔥" : "⚡").font(.largeTitle)
                    Text(vm.chaosModeActive ? "Aktywny!" : "Chaos")
                        .font(.caption).bold()
                        .foregroundColor(vm.chaosModeActive ? .red : .primary)
                    Text(vm.chaosModeActive ? "Wyłącz" : "ADHD mode").font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(vm.chaosModeActive ? Color.red.opacity(0.10) : Color.orange.opacity(0.08))
                        .overlay(RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(vm.chaosModeActive ? Color.red.opacity(0.3) : Color.orange.opacity(0.2), lineWidth: 1))
                )
            }
            .buttonStyle(PressableStyle())
        }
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
