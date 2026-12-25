import SwiftUI

struct HomeTab: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore

    @ObservedObject private var game     = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var hero     = HeroMissions.shared

    @State private var showStats    = false
    @State private var showPomodoro = false
    @State private var showGoals    = false

    @ScaledMetric(relativeTo: .body) private var hudClearance: CGFloat = 64
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.dsPalette) private var p

    private var accent: Color { settings.colorFor(settings.accentColorName) }

    private var mascotEmoji: String { vm.profile.pets.first?.icon ?? "🧹" }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                AppBackground(accent: accent)
                SparkleField(color: accent)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: DS.Space.s) {
                        statusStrip
                        nowCard
                        claimCard
                        goalsRow
                        moodRow
                    }
                    .padding(.horizontal, DS.Space.m)
                    .frame(maxWidth: hSize == .regular ? DS.Layout.readableWidth : .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.top, hSize == .regular ? DS.Space.xs : hudClearance)
                    .padding(.bottom, DS.Space.xxl)
                }
            }
            .overlay(alignment: .center) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showStats)    { StatsTabView(vm: vm) }
            .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
            .sheet(isPresented: $showGoals)    { GoalsView(vm: vm, accent: accent) }
            .onAppear { pomodoro.vm = vm }
        }
    }

    // MARK: - Postęp dnia
    private var statusStrip: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done  = daily.filter { $0.isDone }.count
        return HStack(spacing: DS.Space.s) {
            Text("Dziś \(done)/\(daily.count)")
                .font(.dsLabel)
                .monospacedDigit()
                .fixedSize()
            DSProgressBar(value: Double(done),
                          total: Double(max(daily.count, 1)),
                          label: "Postęp dnia")
        }
        .padding(.horizontal, DS.Space.xs)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Zrób teraz
    @ViewBuilder
    private var nowCard: some View {
        if let task = vm.pendingTasks.first {
            VStack(alignment: .leading, spacing: DS.Space.s) {
                Text("Zrób teraz")
                    .font(.dsMeta.weight(.semibold))
                    .foregroundStyle(p.textSecondary)
                    .textCase(.uppercase)

                Text(task.title)
                    .font(.dsTitle)
                    .fixedSize(horizontal: false, vertical: true)

                Text("+ \(task.exp) XP · + \(task.exp / 3) złota")
                    .font(.dsMeta)
                    .foregroundStyle(p.textSecondary)

                if vm.playerHP <= 25 {
                    Text("Mało HP. Zrób coś małego.")
                        .font(.dsMeta.weight(.semibold))
                        .foregroundStyle(p.warning)
                }

                Button {
                    HapticManager.notification(true)
                    SoundManager.shared.playTick()
                    vm.toggle(task: task)
                } label: {
                    Label("Zrobione", systemImage: "checkmark")
                }
                .buttonStyle(DSPrimaryButtonStyle(accent: accent))
                .accessibilityHint("Oznacza zadanie \(task.title) jako zrobione")

                Button {
                    HapticManager.impact(.light)
                    showPomodoro = true
                } label: {
                    Label(pomodoro.running ? mmss(pomodoro.remaining) : "Pomodoro",
                          systemImage: "timer")
                        .monospacedDigit()
                }
                .buttonStyle(DSSecondaryButtonStyle(accent: accent))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dsCard(.highlight)
        } else {
            MascotView(emoji: mascotEmoji,
                       message: "Wszystko zrobione. Jesteś legendą!",
                       accent: accent)
        }
    }

    // MARK: - Do odebrania (nagrody + punkty w jednej karcie)
    private var claimables: [String] {
        var items: [String] = []
        if game.canClaimToday { items.append("Nagroda dnia") }
        if !vm.hasSpunWheelToday { items.append("Koło") }
        let chests = ChestTier.allCases.reduce(0) { $0 + game.chestCount($1) }
        if chests > 0 { items.append("Skrzynie (\(chests))") }
        return items
    }

    @ViewBuilder
    private var claimCard: some View {
        let rewards = claimables
        let points = vm.profile.pointsToAllocate
        if !rewards.isEmpty || points > 0 {
            VStack(spacing: 0) {
                if !rewards.isEmpty {
                    Button {
                        HapticManager.impact(.light)
                        game.showRewards = true
                    } label: {
                        actionRow(icon: "gift.fill",
                                  tint: accent,
                                  title: "Do odebrania",
                                  subtitle: rewards.joined(separator: " · "))
                    }
                    .buttonStyle(PressableStyle())
                }

                if !rewards.isEmpty && points > 0 {
                    Divider().padding(.leading, 40)
                }

                if points > 0 {
                    Button { showStats = true } label: {
                        actionRow(icon: "plus.circle.fill",
                                  tint: p.info,
                                  title: "Punkty do rozdania: \(points)",
                                  subtitle: "Rozdziel statystyki")
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .dsCard()
        }
    }

    private func actionRow(icon: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.dsLabel).foregroundStyle(p.textPrimary)
                Text(subtitle).font(.dsMeta).foregroundStyle(p.textSecondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(p.textSecondary)
        }
        .padding(.vertical, DS.Space.xs)
        .contentShape(Rectangle())
    }

    // MARK: - Cele
    private var goalsRow: some View {
        let daily = game.missionState?.missions ?? []
        let heroM = hero.state?.missions ?? []
        let done  = daily.filter { $0.done }.count + heroM.filter { $0.done }.count
        let total = daily.count + heroM.count
        return Button {
            HapticManager.impact(.light)
            showGoals = true
        } label: {
            HStack(spacing: DS.Space.s) {
                Image(systemName: "target")
                    .font(.title3)
                    .foregroundStyle(accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Cele")
                        .font(.dsLabel)
                        .foregroundStyle(p.textPrimary)
                    DSProgressBar(value: Double(done), total: Double(max(total, 1)), label: "Cele")
                }
                Spacer(minLength: 0)
                Text("\(done)/\(total)")
                    .font(.dsMeta.weight(.semibold))
                    .foregroundStyle(p.textSecondary)
                    .fixedSize()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(p.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .dsCard()
    }

    // MARK: - Nastrój
    private var moodRow: some View {
        HStack(spacing: DS.Space.xxs) {
            Text("Nastrój")
                .font(.dsLabel)
                .foregroundStyle(p.textPrimary)
            Spacer(minLength: DS.Space.xxs)
            ForEach(MoodLevel.allCases) { mood in
                let selected = vm.currentMood == mood
                Button { vm.logMood(mood) } label: {
                    Text(mood.rawEmoji)
                        .font(.title2)
                        .scaleEffect(selected ? 1.1 : 1)
                        .frame(width: DS.Size.touch, height: DS.Size.touch)
                        .background(Circle().fill(selected ? accent.opacity(0.2) : Color.clear))
                        .overlay(Circle().strokeBorder(selected ? accent.opacity(0.5) : Color.clear,
                                                       lineWidth: 1.5))
                        .animation(.snappy, value: selected)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(mood.rawValue)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .dsCard(padding: DS.Space.s)
        .sensoryFeedback(.selection, trigger: vm.currentMood)
    }

    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
