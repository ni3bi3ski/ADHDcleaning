import SwiftUI

struct HomeView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore

    @State private var showPomodoro = false
    @State private var showTasks = false
    @State private var showGoals = false
    @State private var showMood = false
    @State private var showStats = false
    @State private var showPremium = false
    @State private var showLeague = false
    @State private var topInset: CGFloat = 0
    @ObservedObject private var premium = PremiumStore.shared

    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var hero = HeroMissions.shared
    @ObservedObject private var league = LeagueManager.shared

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    /// Wysokość bezpiecznego obszaru u góry (notch / Dynamic Island).
    private var safeTopInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .safeAreaInsets.top ?? 0
    }

    private var topInsetReader: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { topInset = geo.safeAreaInsets.top }
                .onChange(of: geo.safeAreaInsets.top) { _, value in topInset = value }
        }
        .ignoresSafeArea()
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                KenneyBackground(accent: accent)

                VStack(spacing: FocusSpace.m) {
                    HUDView(vm: vm, accent: accent, atTop: true)
                        .padding(.bottom, FocusSpace.xs)

                    if vm.pendingTasks.isEmpty {
                        emptyState
                    } else {
                        currentTaskCard
                    }

                    upNextList
                    leagueCard
                    HeroScene(vm: vm)

                    if !premium.isPurchased {
                        premiumTile
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, FocusSpace.l)
                .padding(.top, hudTopInset + max(topInset, safeTopInset))
                .padding(.bottom, 84)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(topInsetReader)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
            .sheet(isPresented: $showTasks) { TasksTabView(vm: vm) }
            .sheet(isPresented: $showGoals) { GoalsView(vm: vm, accent: accent) }
            .sheet(isPresented: $showMood) { moodSheet }
            .sheet(isPresented: $showStats) { StatsTabView(vm: vm) }
            .sheet(isPresented: $showPremium) { PremiumPaywallView() }
            .sheet(isPresented: $showLeague) { LeagueView(vm: vm) }
            .onAppear {
                pomodoro.vm = vm
                league.start()
            }
        }
    }

    // MARK: - Liga znajomych

    private var leagueCard: some View {
        Button {
            HapticManager.impact(.light)
            showLeague = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                Text("🏆")
                    .font(.title2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.name(league.league?.name ?? "Liga znajomych"))
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)

                    Text(leagueSubtitle)
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: FocusSpace.s)

                Image(systemName: "chevron.right")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .kenneyCard(accent: Dopamine.lemon, padding: FocusSpace.m)
        .accessibilityLabel("\(L10n.name("Liga znajomych")). \(leagueSubtitle)")
    }

    private var leagueSubtitle: String {
        guard league.league != nil else { return L10n.name("Zaproś znajomych kodem") }
        if let rank = league.myRank, let count = league.league.map({ $0.memberUids.count }) {
            return L10n.isEnglish
                ? "Your rank: \(rank) of \(count) · \(vm.experience) XP"
                : "Twoje miejsce: \(rank) z \(count) · \(vm.experience) XP"
        }
        return "\(vm.experience) XP"
    }

    private var premiumTile: some View {
        Button {
            HapticManager.impact(.light)
            showPremium = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "crown.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.orange.gradient))

                VStack(alignment: .leading, spacing: 2) {
                    Text("FocusMaster Premium")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                    Text(L10n.name("Bez limitu zadań, wszystkie motywy i pełne statystyki."))
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: FocusSpace.s)

                Image(systemName: "chevron.right")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .kenneyCard(accent: .orange, padding: FocusSpace.m)
        .accessibilityLabel(L10n.isEnglish ? "FocusMaster Premium. See the offer." : "FocusMaster Premium. Zobacz ofertę.")
    }

    private var emptyState: some View {
        VStack(spacing: FocusSpace.s) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(FocusPalette.success)
            Text(L10n.name("Wszystko na dziś zrobione"))
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)
            Text(L10n.name("Odpocznij albo zaplanuj coś małego na jutro."))
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .multilineTextAlignment(.center)
            Button(L10n.name("Dodaj zadanie")) { showTasks = true }
                .buttonStyle(FocusSecondaryButtonStyle())
                .padding(.top, FocusSpace.xs)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var currentTaskCard: some View {
        if let task = vm.recommendedTask {
            HStack(spacing: FocusSpace.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.name("TERAZ"))
                        .font(FocusType.metaStrong)
                        .tracking(1.5)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Text(L10n.name(task.title))
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Text("\(task.exp) XP")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                Button {
                    HapticManager.notification(true)
                    SoundManager.shared.playTick()
                    vm.toggle(task: task)
                } label: {
                    Image(systemName: "checkmark")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Dopamine.lemon))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(L10n.isEnglish ? "Done" : "Zrobione"): \(L10n.name(task.title))")
            }
            .kenneyCard(accent: accent, padding: FocusSpace.m)
        }
    }

    @ViewBuilder
    private var upNextList: some View {
        let upcoming = Array(vm.pendingTasks.dropFirst().prefix(3))
        let more = max(0, vm.pendingTasks.count - 4)
        if !upcoming.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Label(L10n.name("Kolejne questy"), systemImage: "sparkles")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .padding(.horizontal, FocusSpace.m)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(upcoming, id: \.id) { task in
                    Button {
                        HapticManager.impact(.light)
                        vm.toggle(task: task)
                    } label: {
                        HStack(spacing: FocusSpace.m) {
                            Circle()
                                .strokeBorder(FocusPalette.textSecondary, lineWidth: 2)
                                .frame(width: 20, height: 20)
                            Text(L10n.name(task.title))
                                .font(FocusType.bodyStrong)
                                .foregroundStyle(FocusPalette.text)
                                .lineLimit(1)
                            Spacer(minLength: FocusSpace.s)
                            Text("\(task.exp) XP")
                                .font(FocusType.meta)
                                .foregroundStyle(FocusPalette.textSecondary)
                        }
                        .padding(.horizontal, FocusSpace.m)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(L10n.name(task.title)), \(task.exp) XP")

                    Rectangle()
                        .fill(FocusPalette.textSecondary.opacity(0.18))
                        .frame(height: 1)
                        .padding(.leading, FocusSpace.m)
                }

                if more > 0 {
                    Button(L10n.isEnglish ? "See all (+\(more))" : "Zobacz wszystkie (+\(more))") { showTasks = true }
                        .font(FocusType.metaStrong)
                        .foregroundStyle(accent)
                        .padding(.horizontal, FocusSpace.m)
                        .frame(minHeight: 44)
                }
            }
            .kenneyCard(accent: .orange, padding: 0)
        }
    }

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
                Label(pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                      systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.tangerine))

            Button {
                showTasks = true
            } label: {
                Label(L10n.name("Zadanie"), systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.mint))

            Menu {
                Button { showGoals = true } label: {
                    Label(L10n.isEnglish ? "Goals \(goalsProgress)" : "Cele \(goalsProgress)", systemImage: "target")
                }
                Button { showMood = true } label: {
                    Label(L10n.name("Nastrój"), systemImage: "face.smiling")
                }
                if vm.profile.pointsToAllocate > 0 {
                    Button { showStats = true } label: {
                        Label(L10n.isEnglish ? "Allocate points (\(vm.profile.pointsToAllocate))" : "Rozdaj punkty (\(vm.profile.pointsToAllocate))", systemImage: "plus.circle")
                    }
                }
            } label: {
                Label(L10n.name("Więcej"), systemImage: "ellipsis")
                    .labelStyle(.iconOnly)
                    .frame(width: FocusSpace.touch, height: FocusSpace.touch)
            }
            .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.rgb(0xFF8FBF)))
            .accessibilityLabel(L10n.isEnglish ? "More: goals, mood, points" : "Więcej: cele, nastrój, punkty")
        }
    }

    private var moodSheet: some View {
        VStack(spacing: FocusSpace.l) {
            Text(L10n.name("Jak się dziś czujesz?"))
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
                    .accessibilityLabel(L10n.name(mood.rawValue))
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