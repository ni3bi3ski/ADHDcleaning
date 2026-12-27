import SwiftUI

struct HomeTabView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore

    @State private var showPomodoro = false
    @State private var showTasks = false
    @State private var showGoals = false
    @State private var showMood = false
    @State private var showStats = false
    @State private var appeared = false
    @State private var bob = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var hero = HeroMissions.shared

    private var accent: Color {
        FocusAccent.color(for: settings.accentColorName)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                HomeSceneBackdrop()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: FocusSpace.l) {
                        heroSection
                        upNextList
                        footerBar
                        StoryEntryCard(vm: vm)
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
            .onAppear {
                pomodoro.vm = vm
                guard !reduceMotion else { appeared = true; return }
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { appeared = true }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
            }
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

    // MARK: - Teraz

    private var heroSection: some View {
        VStack(spacing: FocusSpace.m) {
            Text(mascotMessage)
                .font(FocusType.bodyStrong)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .sceneShadow()

            standingAvatar

            if vm.pendingTasks.first != nil {
                taskBlock
            } else {
                VStack(spacing: FocusSpace.s) {
                    Text("Wszystko na dziś zrobione")
                        .font(FocusType.screenTitle)
                        .foregroundStyle(.white)
                        .sceneShadow()
                    Button("Dodaj zadanie") { showTasks = true }
                        .buttonStyle(ScenePillStyle(fill: Color.white.opacity(0.92)))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
    }

    private var standingAvatar: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(Color(red: 0.42, green: 0.75, blue: 0.40))
                    .frame(height: 6)
                Rectangle()
                    .fill(Color(red: 0.30, green: 0.60, blue: 0.35))
                    .frame(height: 14)
            }
            .frame(width: 170)

            Ellipse()
                .fill(Color.black.opacity(0.22))
                .frame(width: 70, height: 9)
                .offset(y: -16)

            PixelAvatarSprite(equipped: vm.profile.equippedAvatar,
                              size: 120,
                              animated: true,
                              mood: avatarMood)
                .offset(y: (bob ? -4 : 2) - 12)
        }
        .frame(height: 150)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var taskBlock: some View {
        if let task = vm.pendingTasks.first {
            let done = vm.todayTasksCompleted
            let total = done + vm.pendingTasks.count
            VStack(spacing: FocusSpace.s) {
                Text("TERAZ")
                    .font(FocusType.metaStrong)
                    .tracking(2)
                    .foregroundStyle(Color.white.opacity(0.85))
                    .sceneShadow()

                Text(task.title)
                    .font(FocusType.display)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .sceneShadow()

                Label("\(task.category.rawValue) · \(task.exp) XP",
                      systemImage: task.category.icon)
                    .font(FocusType.bodyStrong)
                    .foregroundStyle(Color.white.opacity(0.92))
                    .sceneShadow()

                progressBar(done: done, total: total)

                HStack(spacing: FocusSpace.s) {
                    Button {
                        HapticManager.notification(true)
                        SoundManager.shared.playTick()
                        vm.toggle(task: task)
                    } label: {
                        Label("Zrobione", systemImage: "checkmark")
                    }
                    .buttonStyle(ScenePillStyle(fill: Dopamine.lemon))
                    .accessibilityHint("Oznacza zadanie jako ukończone")

                    Button {
                        showPomodoro = true
                    } label: {
                        Label(pomodoro.running ? mmss(pomodoro.remaining) : "Start",
                              systemImage: "timer")
                    }
                    .buttonStyle(ScenePillStyle(fill: Color.white.opacity(0.92)))
                    .accessibilityLabel(pomodoro.running ? "Pomodoro trwa" : "Uruchom Pomodoro")
                }
                .padding(.top, FocusSpace.xs)
            }
        }
    }

    private func progressBar(done: Int, total: Int) -> some View {
        let ratio = total > 0 ? CGFloat(done) / CGFloat(total) : 0
        return VStack(spacing: FocusSpace.xxs) {
            Capsule()
                .fill(Color.white.opacity(0.3))
                .frame(width: 220, height: 8)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Dopamine.lemon)
                        .frame(width: 220 * ratio, height: 8)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: done)
                }
            Text("\(done)/\(total) dziś")
                .font(FocusType.metaStrong)
                .foregroundStyle(Color.white.opacity(0.9))
                .sceneShadow()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Postęp dnia: \(done) z \(total)")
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
    private var upNextList: some View {
        let upcoming = Array(vm.pendingTasks.dropFirst().prefix(3))
        let more = max(0, vm.pendingTasks.count - 4)
        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("Kolejne questy")
                    .font(FocusType.section)
                    .foregroundStyle(.white)
                    .sceneShadow()
                    .padding(.bottom, FocusSpace.xs)

                ForEach(upcoming, id: \.id) { task in
                    Button {
                        HapticManager.impact(.light)
                        vm.toggle(task: task)
                    } label: {
                        HStack(spacing: FocusSpace.m) {
                            Circle()
                                .strokeBorder(Color.white, lineWidth: 2)
                                .frame(width: 22, height: 22)
                            Text(task.title)
                                .font(FocusType.bodyStrong)
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .sceneShadow()
                            Spacer(minLength: FocusSpace.s)
                            Text("\(task.exp) XP")
                                .font(FocusType.metaStrong)
                                .foregroundStyle(Color.white.opacity(0.85))
                                .sceneShadow()
                        }
                        .frame(minHeight: FocusSpace.touch)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(task.title), \(task.exp) XP")
                    .accessibilityHint("Oznacza zadanie jako ukończone")

                    Rectangle()
                        .fill(Color.white.opacity(0.25))
                        .frame(height: 1)
                }

                if more > 0 {
                    Button("Zobacz wszystkie (+\(more))") { showTasks = true }
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(.white)
                        .sceneShadow()
                        .padding(.top, FocusSpace.s)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .opacity(appeared ? 1 : 0)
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

    // MARK: - Stopka

    private var footerBar: some View {
        HStack(spacing: FocusSpace.l) {
            Button { showTasks = true } label: {
                Label("Dodaj", systemImage: "plus")
            }

            if let reward = claimables.first {
                Button {
                    HapticManager.impact(.light)
                    game.showRewards = true
                } label: {
                    Label("Odbierz", systemImage: "gift.fill")
                }
                .accessibilityLabel("Odbierz nagrodę: \(reward)")
            }

            Menu {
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
                Label("Więcej", systemImage: "ellipsis")
            }
            .accessibilityLabel("Więcej: cele, nastrój, punkty")
        }
        .buttonStyle(.plain)
        .font(FocusType.bodyStrong)
        .foregroundStyle(.white)
        .sceneShadow()
        .frame(maxWidth: .infinity)
        .padding(.top, FocusSpace.s)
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

// MARK: - Scena tła ekranu głównego

struct HomeSceneBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    private var hour: Int { Calendar.current.component(.hour, from: Date()) }
    private var isNight: Bool { !(6..<21).contains(hour) }

    private var sky: [Color] {
        switch hour {
        case 6..<17:
            return [Color(red: 0.32, green: 0.52, blue: 0.85), Color(red: 0.68, green: 0.86, blue: 0.96)]
        case 17..<21:
            return [Color(red: 0.36, green: 0.30, blue: 0.62), Color(red: 0.98, green: 0.62, blue: 0.48)]
        default:
            return [Color(red: 0.07, green: 0.07, blue: 0.20), Color(red: 0.22, green: 0.16, blue: 0.40)]
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                LinearGradient(colors: sky, startPoint: .top, endPoint: .bottom)

                if isNight {
                    PixelStars()
                } else {
                    cloud(width: 110, y: geo.size.height * 0.14, duration: 70, in: geo.size)
                    cloud(width: 72, y: geo.size.height * 0.27, duration: 95, in: geo.size)
                }

                VStack(spacing: 0) {
                    Rectangle()
                        .fill(Color(red: 0.42, green: 0.75, blue: 0.40))
                        .frame(height: 6)
                    Rectangle()
                        .fill(Color(red: 0.30, green: 0.60, blue: 0.35))
                        .frame(height: 110)
                }
                .opacity(isNight ? 0.55 : 1)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            if !reduceMotion { drift = true }
        }
        .accessibilityHidden(true)
    }

    private func cloud(width: CGFloat, y: CGFloat, duration: Double, in size: CGSize) -> some View {
        PixelCloud()
            .frame(width: width)
            .position(x: drift ? size.width + width : -width, y: y)
            .animation(
                reduceMotion ? nil : .linear(duration: duration).repeatForever(autoreverses: false),
                value: drift
            )
    }
}

private struct PixelCloud: View {
    var body: some View {
        Canvas { ctx, size in
            let u = size.width / 12
            let rows: [(x: CGFloat, w: CGFloat, y: CGFloat)] = [(3, 6, 0), (1, 10, 1), (0, 12, 2)]
            for r in rows {
                let rect = CGRect(x: r.x * u, y: r.y * u, width: r.w * u, height: u)
                ctx.fill(Path(rect), with: .color(.white.opacity(0.85)))
            }
        }
        .aspectRatio(4, contentMode: .fit)
    }
}

private struct PixelStars: View {
    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 42
            func next() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat((seed >> 33) % 1000) / 1000
            }
            for _ in 0..<28 {
                let x = next() * size.width
                let y = next() * size.height * 0.6
                let a = 0.4 + next() * 0.5
                ctx.fill(Path(CGRect(x: x, y: y, width: 3, height: 3)), with: .color(.white.opacity(a)))
            }
        }
    }
}

#Preview("Scena") {
    HomeSceneBackdrop()
}


// MARK: - Styl sceny ekranu głównego

private extension View {
    func sceneShadow() -> some View {
        shadow(color: Color.black.opacity(0.45), radius: 3, x: 0, y: 1)
    }
}

private struct ScenePillStyle: ButtonStyle {
    var fill: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FocusType.button)
            .foregroundStyle(Dopamine.ink)
            .frame(maxWidth: .infinity, minHeight: FocusSpace.touch)
            .padding(.horizontal, 12)
            .background(Capsule().fill(fill))
            .shadow(color: Color.black.opacity(0.28), radius: 0, x: 0, y: 4)
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
