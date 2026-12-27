import SwiftUI

struct HomeTabView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore

    @State private var showPomodoro = false
    @State private var showTasks = false
    @State private var showGoals = false
    @State private var showMood = false
    @State private var showStats = false
    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var hero = HeroMissions.shared

    private var accent: Color {
        FocusAccent.color(for: settings.accentColorName)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                KenneyBackground(accent: accent)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: FocusSpace.l) {
                        StoryEntryCard(vm: vm)

                        avatarScene
                        nowSection
                        actionStrip
                        upNextSection
                    }
                    .padding(.horizontal, FocusSpace.l)
                    .padding(.top, hudTopInset + 56)
                    .padding(.bottom, 170)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
            .sheet(isPresented: $showTasks) { TasksTabView(vm: vm) }
            .sheet(isPresented: $showGoals) { GoalsView(vm: vm, accent: accent) }
            .sheet(isPresented: $showMood) { moodSheet }
            .sheet(isPresented: $showStats) { StatsTabView(vm: vm) }
            .onAppear { pomodoro.vm = vm }
        }
    }

    // MARK: - Awatar

    private var avatarMood: AvatarMood {
        if vm.playerHP <= 25 { return .sad }
        if vm.todayTasksCompleted > 0 { return .happy }
        return .normal
    }

    private var mascotMessage: String {
        if vm.playerHP <= 25 { return "Spokojnie. Zrób coś małego, a HP wróci." }
        if vm.pendingTasks.isEmpty { return "Wszystko zrobione. Jesteś legendą!" }
        if !vm.hasSpunWheelToday { return "Koło nagród czeka na Ciebie." }
        if vm.streak >= 3 { return "Seria \(vm.streak) dni. Świetnie Ci idzie!" }
        return "Jedno małe zadanie. Dasz radę!"
    }

    private var avatarScene: some View {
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
                    .frame(height: 5)
                Rectangle()
                    .fill(Color(red: 0.30, green: 0.60, blue: 0.35))
                    .frame(height: 20)
            }
            HStack(alignment: .bottom, spacing: FocusSpace.s) {
                ZStack(alignment: .bottom) {
                    Ellipse()
                        .fill(Color.black.opacity(0.22))
                        .frame(width: 64, height: 9)
                        .offset(y: -14)
                    PixelAvatarSprite(equipped: vm.profile.equippedAvatar,
                                      size: 100,
                                      animated: true,
                                      mood: avatarMood)
                        .offset(y: 4)
                }
                .frame(width: 110, height: 130)

                Text(mascotMessage)
                    .font(FocusType.bodyStrong)
                    .foregroundStyle(Dopamine.ink)
                    .multilineTextAlignment(.leading)
                    .lineLimit(4)
                    .minimumScaleFactor(0.85)
                    .padding(FocusSpace.m)
                    .background {
                        RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                            .fill(FocusPalette.surface)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                            .strokeBorder(Dopamine.ink.opacity(0.10), lineWidth: 1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 40)
            }
            .padding(.horizontal, FocusSpace.m)
        }
        .frame(height: 140)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Dopamine.ink.opacity(0.18), lineWidth: 1.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Maskotka mówi: \(mascotMessage)")
    }

    // MARK: - Teraz

    @ViewBuilder
    private var nowSection: some View {
        if let task = vm.pendingTasks.first {
            VStack(alignment: .leading, spacing: FocusSpace.m) {
                HStack {
                    Text("TERAZ")
                        .font(FocusType.metaStrong)
                        .tracking(1.2)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Spacer(minLength: FocusSpace.s)
                    Text("Zrobione dziś: \(vm.todayTasksCompleted)")
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.textSecondary)
                }

                Text(task.title)
                    .font(FocusType.taskTitle)
                    .foregroundStyle(FocusPalette.text)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)

                Label(
                    "\(task.category.rawValue) · \(task.exp) XP",
                    systemImage: task.category.icon
                )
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
                .accessibilityHint("Oznacza zadanie jako ukończone")
            }
            .focusCard(accent: accent, emphasis: .primary)
        } else {
            emptyState
                .focusCard(accent: accent, emphasis: .standard)
        }
    }

    private var emptyState: some View {
        VStack(spacing: FocusSpace.s) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(FocusPalette.success)

            Text("Wszystko na dziś zrobione")
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)

            Text("Odpocznij albo zaplanuj coś małego na jutro.")
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .multilineTextAlignment(.center)

            Button("Dodaj zadanie") { showTasks = true }
                .buttonStyle(FocusSecondaryButtonStyle())
                .padding(.top, FocusSpace.xs)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Kolejne questy

    @ViewBuilder
    private var upNextSection: some View {
        let upcoming = Array(vm.pendingTasks.dropFirst().prefix(2))
        let more = max(0, vm.pendingTasks.count - 3)
        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: FocusSpace.s) {
                Text("Kolejne questy")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.text)
                    .padding(.horizontal, FocusSpace.xs)

                ForEach(upcoming, id: \.id) { task in
                    TaskRowView(
                        title: task.title,
                        exp: task.exp,
                        isDone: task.isDone,
                        category: task.category,
                        difficulty: task.difficulty,
                        variant: .compact,
                        onToggle: { vm.toggle(task: task) }
                    )
                }

                if more > 0 {
                    Button("Zobacz wszystkie (+\(more))") { showTasks = true }
                        .buttonStyle(FocusSecondaryButtonStyle())
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Nagrody

    private var claimables: [String] {
        var items: [String] = []
        if game.canClaimToday { items.append("nagroda dnia") }
        if !vm.hasSpunWheelToday { items.append("koło") }
        let chests = ChestTier.allCases.reduce(0) { $0 + game.chestCount($1) }
        if chests > 0 { items.append("skrzynie (\(chests))") }
        return items
    }

    @ViewBuilder
    private var rewardsRow: some View {
        let items = claimables
        if !items.isEmpty {
            Button {
                HapticManager.impact(.light)
                game.showRewards = true
            } label: {
                HStack(spacing: FocusSpace.m) {
                    Image(systemName: "gift.fill")
                        .font(.title3)
                        .foregroundStyle(Dopamine.candy)
                    VStack(alignment: .leading, spacing: FocusSpace.xxs) {
                        Text("Do odebrania")
                            .font(FocusType.bodyStrong)
                            .foregroundStyle(Dopamine.ink)
                        Text(items.joined(separator: " · "))
                            .font(FocusType.meta)
                            .foregroundStyle(Dopamine.ink.opacity(0.78))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(FocusType.meta)
                        .foregroundStyle(Dopamine.ink.opacity(0.78))
                }
                .padding(.vertical, FocusSpace.xs)
                .frame(maxWidth: .infinity, minHeight: FocusSpace.touch, alignment: .leading)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.lemon))
            .accessibilityLabel("Do odebrania: \(items.joined(separator: ", "))")
        }
    }

    // MARK: - Skróty

    private var goalsProgress: String {
        let daily = game.missionState?.missions ?? []
        let heroM = hero.state?.missions ?? []
        let done = daily.filter { $0.done }.count + heroM.filter { $0.done }.count
        return "\(done)/\(daily.count + heroM.count)"
    }

    private var quickActions: some View {
        HStack(spacing: FocusSpace.m) {
            Button {
                showPomodoro = true
            } label: {
                Label(
                    pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                    systemImage: "timer"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.tangerine))

            Button {
                showTasks = true
            } label: {
                Label("Zadanie", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.mint))

            Menu {
                Button { showGoals = true } label: {
                    Label("Cele \(goalsProgress)", systemImage: "target")
                }
                Button { showMood = true } label: {
                    Label("Nastrój", systemImage: "face.smiling")
                }
                if vm.profile.pointsToAllocate > 0 {
                    Button { showStats = true } label: {
                        Label("Rozdaj punkty (\(vm.profile.pointsToAllocate))", systemImage: "plus.circle")
                    }
                }
            } label: {
                Label("Więcej", systemImage: "ellipsis")
                    .labelStyle(.iconOnly)
                    .frame(width: FocusSpace.touch)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.rgb(0xFF8FBF)))
            .accessibilityLabel("Więcej: cele, nastrój, punkty")
        }
    }

    // MARK: - Pasek akcji (jedno miejsce zamiast dwóch kart)

    private var actionStrip: some View {
        HStack(spacing: FocusSpace.s) {
            if let reward = claimables.first {
                Button {
                    HapticManager.impact(.light)
                    game.showRewards = true
                } label: {
                    Label("Odbierz", systemImage: "gift.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.lemon))
                .accessibilityLabel("Odbierz nagrodę: \(reward)")
            }

            Button {
                showPomodoro = true
            } label: {
                Label(pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                      systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.tangerine))
            .accessibilityLabel(pomodoro.running ? "Pomodoro trwa" : "Uruchom Pomodoro")

            Menu {
                Button { showTasks = true } label: {
                    Label("Dodaj zadanie", systemImage: "plus")
                }
                Button { showGoals = true } label: {
                    Label("Cele \(goalsProgress)", systemImage: "target")
                }
                Button { showMood = true } label: {
                    Label("Nastrój", systemImage: "face.smiling")
                }
                if vm.profile.pointsToAllocate > 0 {
                    Button { showStats = true } label: {
                        Label("Rozdaj punkty (\(vm.profile.pointsToAllocate))",
                              systemImage: "plus.circle")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: FocusSpace.touch, height: FocusSpace.touch)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.rgb(0xFF8FBF)))
            .accessibilityLabel("Więcej: zadanie, cele, nastrój")
        }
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
                                if vm.currentMood == mood {
                                    Circle().fill(accent.opacity(0.25))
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
        .background(KenneyBackground(accent: accent))
        .presentationDetents([.height(190)])
    }

    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}

#Preview("Główna") {
    HomeTabView(vm: AppViewModel(), settings: SettingsStore())
}

#Preview("Duży font") {
    HomeTabView(vm: AppViewModel(), settings: SettingsStore())
        .dynamicTypeSize(.accessibility3)
}

#Preview("Ciemny") {
    HomeTabView(vm: AppViewModel(), settings: SettingsStore())
        .preferredColorScheme(.dark)
}
