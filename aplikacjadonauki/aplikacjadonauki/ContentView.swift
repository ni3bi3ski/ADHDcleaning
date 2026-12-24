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

    @State private var showShop       = false
    @State private var showStatsSheet = false
    @State private var showPomodoro   = false
    @State private var showGoals      = false
    @State private var showUpNext     = false
    @State private var showMood       = false
    @State private var showBoosts     = false
    @ObservedObject private var game      = GameStore.shared
    @ObservedObject private var pomodoro  = PomodoroEngine.shared
    @ObservedObject private var hero      = HeroMissions.shared

    private var accentColor: Color {
        settings.colorFor(settings.accentColorName)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                KenneyBackground(accent: accentColor)
                SparkleField(color: accentColor)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        heroCard
                        avatarCard
                        nowCard
                        upNextSection
                        moreQuestsButton
                        tilesRow
                        if vm.profile.pointsToAllocate > 0 { allocateCard }
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? CGFloat(720) : CGFloat.infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64)
                    .padding(.bottom, 100)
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
            .sheet(isPresented: $showUpNext) { upNextSheet }
            .sheet(isPresented: $showMood) { moodSheet }
            .sheet(isPresented: $showBoosts) { boostsSheet }
            .onAppear { pomodoro.vm = vm }
        }
    }

    // MARK: - Chip boostów (w scenie)
    @ViewBuilder
    private var boostChip: some View {
        let n = vm.profile.activeBoosts.filter { Date() < $0.value }.count
        if n > 0 {
            Button {
                HapticManager.impact(.light)
                showBoosts = true
            } label: {
                HStack(spacing: 2) {
                Image(systemName: "bolt.fill")
                    .font(.caption2)
                Text("\(n)")
            }
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.orange))
            }
            .buttonStyle(PressableStyle())
            .padding(10)
        }
    }

    // MARK: - Przycisk Kolejne questy
    @ViewBuilder
    private var moreQuestsButton: some View {
        let more = max(0, vm.pendingTasks.count - 3)
        if more > 0 {
            Button {
                HapticManager.impact(.light)
                showUpNext = true
            } label: {
                HStack {
                    Text("Zobacz wszystkie (+\(more))")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.up").font(.caption)
                }
                .foregroundStyle(.secondary)
                .kenneyCard(accent: accentColor, padding: 12)
                .frame(minHeight: 44)
            }
            .buttonStyle(PressableStyle())
        }
    }

    // MARK: - Rząd kafelków
    private var tilesRow: some View {
        let daily = game.missionState?.missions ?? []
        let heroM = hero.state?.missions ?? []
        let goalsDone = daily.filter { $0.done }.count + heroM.filter { $0.done }.count
        let goalsTotal = daily.count + heroM.count
        let moodEmoji = MoodLevel.allCases.first(where: { vm.currentMood == $0 })?.rawEmoji ?? "🙂"
        return HStack(spacing: 10) {
            homeTile(emoji: "🍅",
                     title: pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                     badge: nil, tint: .red) { showPomodoro = true }
            homeTile(emoji: "🎁", title: "Nagrody",
                     badge: claimables.isEmpty ? nil : "\(claimables.count)",
                     tint: .orange) { game.showRewards = true }
            homeTile(emoji: "🎯", title: "Cele",
                     badge: "\(goalsDone)/\(goalsTotal)", tint: .blue) { showGoals = true }
            homeTile(emoji: "mood", title: "Nastrój",
                     badge: nil, tint: .purple) { showMood = true }
        }
    }

    private func homeTile(emoji: String, title: String, badge: String?, tint: Color,
                          action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.impact(.light)
            action()
        } label: {
            VStack(spacing: 4) {
                Text(emoji).font(.title2)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .background { KenneyTileBackground(tint: tint) }
            .overlay(alignment: .topTrailing) {
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(tint))
                        .offset(x: 4, y: -4)
                }
            }
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Arkusze
    private var upNextSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    todayStatsRow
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
                .padding(16)
            }
            .navigationTitle("Kolejne questy")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var moodSheet: some View {
        VStack(spacing: 16) {
            Text("Jak się dziś czujesz?").font(.headline)
            HStack(spacing: 8) {
                ForEach(MoodLevel.allCases) { mood in
                    Button {
                        vm.logMood(mood)
                        showMood = false
                    } label: {
                        MoodIconView(mood: mood, size: 44)
                            .frame(width: 56, height: 56)
                            .background {
                                if vm.currentMood == mood {
                                    Image("kenneyButtonSquare")
                                        .resizable()
                                        .scaledToFit()
                                        .colorMultiply(accentColor)
                                        .opacity(0.85)
                                }
                            }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(mood.rawValue)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KenneyBackground(accent: accentColor))
        .presentationDetents([.height(190)])
    }

    private var boostsSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            activeBoostsSection
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.height(200), .medium])
    }    // MARK: - Awatar
    private var avatarMood: AvatarMood {
        if vm.playerHP <= 25 { return .sad }
        if vm.todayTasksCompleted > 0 { return .happy }
        return .normal
    }

    private var avatarCard: some View {
        let shape = RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
        return ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [Color(red: 0.32, green: 0.52, blue: 0.85),
                         Color(red: 0.68, green: 0.86, blue: 0.96)],
                startPoint: .top, endPoint: .bottom
            )
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(Color(red: 0.42, green: 0.75, blue: 0.40))
                    .frame(height: 6)
                Rectangle()
                    .fill(Color(red: 0.30, green: 0.60, blue: 0.35))
                    .frame(height: 30)
            }
            HStack(alignment: .bottom, spacing: 8) {
                ZStack(alignment: .bottom) {
                    Ellipse()
                        .fill(Color.black.opacity(0.22))
                        .frame(width: 90, height: 12)
                        .offset(y: -22)
                    PixelAvatarSprite(equipped: vm.profile.equippedAvatar,
                                      size: 150,
                                      animated: true,
                                      mood: avatarMood)
                        .offset(y: 6)
                }
                .frame(width: 160, height: 190)

                Text("\(mascotEmoji) \(mascotMessage)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.ultraThinMaterial))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 70)
            }
            .padding(.horizontal, 12)
        }
        .frame(height: 200)
        .clipShape(shape)
        .overlay(shape.strokeBorder(accentColor.opacity(0.22), lineWidth: 1))
        .overlay(alignment: .topTrailing) { boostChip }
    }
    // MARK: - Kolejne questy
    @ViewBuilder
    private var upNextSection: some View {
        let upcoming = Array(vm.pendingTasks.dropFirst().prefix(2))
        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Kolejne questy")
                    .font(.caption).bold().foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                ForEach(upcoming, id: \.id) { task in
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

    // MARK: - Pasek Dziś
    private var todayStatsRow: some View {
        let xpLeft = vm.isMasterLevel ? 0 : Int(Double(vm.xpForNextLevel) * (1 - vm.levelProgress))
        return HStack(spacing: 10) {
            statTile(emoji: "✅", value: "\(vm.todayTasksCompleted)", label: "Zrobione dziś")
            statTile(emoji: "📋", value: "\(vm.pendingTasks.count)", label: "Do zrobienia")
            statTile(emoji: "⚡️", value: vm.isMasterLevel ? "MAX" : "\(xpLeft)", label: "XP do poziomu")
        }
    }

    private func statTile(emoji: String, value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(emoji).font(.title3)
            Text(value)
                .font(.headline.weight(.heavy))
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .kenneyCard(accent: accentColor, padding: 10)
    }
    // MARK: - Maskotka
    private var mascotEmoji: String { vm.profile.pets.first?.icon ?? "🧹" }

    private var mascotMessage: String {
        if vm.playerHP <= 25 { return "Uwaga, HP na wykończeniu! Zrób coś małego" }
        if vm.pendingTasks.isEmpty { return "Wszystko zrobione. Jesteś legendą!" }
        if !vm.hasSpunWheelToday { return "Hej! Koło nagród czeka na Ciebie" }
        if vm.streak >= 3 { return "Seria \(vm.streak)! Nie psuj jej" }
        return "Jedno małe zadanie. Dasz radę!"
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
                    .foregroundColor(.white)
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
                KenneyProgressBar(progress: Double(done) / Double(max(daily.count, 1)), tint: accentColor, height: 10)
                    .frame(width: 84)
            }
        }
        .kenneyCard(accent: accentColor, padding: 12)
    }

    // MARK: - Allocate Points Card
    private var allocateCard: some View {
        Button { showStatsSheet = true } label: {
            HStack(spacing: 12) {
                ZStack {
                    Image("kenneyButtonSquare")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 40, height: 40)
                        .colorMultiply(.yellow)
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.white).font(.title3)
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
            .kenneyCard(accent: .yellow, padding: 14)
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
                    MoodIconView(mood: mood, size: 32)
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
        .kenneyCard(accent: accentColor, padding: 10)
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
                    PixelGlyphIconView(emoji: "🎁", size: 24)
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
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(accentColor))
                }
                .kenneyCard(accent: accentColor, padding: 12)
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
                    Text(boss.defeated ? "Boss tygodnia pokonany" : "\(BossCatalog.name(boss.kind)) · \(pct)% HP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .kenneyCard(accent: accentColor, padding: 14)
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
                        HStack(spacing: 3) {
                            Text("\(task.exp) XP · \(task.exp / 3)")
                            Image(systemName: "bitcoinsign.circle.fill")
                                .foregroundStyle(.yellow)
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    Text(task.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                Button {
                    HapticManager.notification(true)
                    SoundManager.shared.playTick()
                    vm.toggle(task: task)
                } label: {
                    ZStack {
                        Image("kenneyBtnGreen")
                            .resizable()
                            .scaledToFit()
                        Image("kenneyCheck")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                    }
                    .frame(width: 56, height: 56)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Zrobione")
            }
            .kenneyCard(accent: accentColor, padding: 14)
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
