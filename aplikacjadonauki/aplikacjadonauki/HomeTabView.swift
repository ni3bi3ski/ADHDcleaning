import SwiftUI

struct HomeTabView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var settings: SettingsStore

    @State private var showPomodoro = false
    @State private var showTasks = false
    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var hero = HeroMissions.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared

    private var accent: Color {
        FocusAccent.color(for: settings.accentColorName)
    }

    private var todayTasks: [TaskItem] {
        vm.tasks.filter { $0.frequency == .daily }
    }

    private var doneToday: Int {
        todayTasks.filter(\.isDone).count
    }

    private var current: TaskItem? {
        vm.pendingTasks.first
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: FocusSpace.l) {
                    statusBar
                    dayProgress
                    nowSection
                    rewardsRow
                    quickActions
                }
                .padding(.horizontal, FocusSpace.l)
                .padding(.top, FocusSpace.m)
                .padding(.bottom, 100)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(FocusPalette.canvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
            .sheet(isPresented: $showTasks) { TasksTabView(vm: vm) }
            .onAppear { pomodoro.vm = vm }
        }
    }

    private var statusBar: some View {
        HStack(spacing: FocusSpace.m) {
            Label("\(vm.level)", systemImage: "star.fill")
                .font(FocusType.metaStrong)
                .foregroundStyle(accent)

            FocusProgressBar(progress: vm.levelProgress, tint: accent, height: 6)
                .frame(maxWidth: 140)

            Spacer(minLength: 0)

            if vm.streak > 0 {
                Label("\(vm.streak)", systemImage: "flame.fill")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.warning)
            }
        }
        .frame(minHeight: FocusSpace.touch)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Poziom \(vm.level), seria \(vm.streak) dni")
    }

    private var dayProgress: some View {
        VStack(alignment: .leading, spacing: FocusSpace.xs) {
            Text("Dziś \(doneToday) z \(todayTasks.count)")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.textSecondary)
            FocusProgressBar(
                progress: Double(doneToday) / Double(max(todayTasks.count, 1)),
                tint: FocusPalette.success,
                height: 10
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Dziś zrobione \(doneToday) z \(todayTasks.count)")
    }

    @ViewBuilder
    private var nowSection: some View {
        if let task = current {
            VStack(alignment: .leading, spacing: FocusSpace.m) {
                Text("TERAZ")
                    .font(FocusType.metaStrong)
                    .tracking(1.2)
                    .foregroundStyle(FocusPalette.textSecondary)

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
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var rewardsRow: some View {
        if !claimables.isEmpty {
            Button {
                HapticManager.impact(.light)
                game.showRewards = true
            } label: {
                HStack(spacing: FocusSpace.s) {
                    Image(systemName: "gift.fill")
                        .foregroundStyle(accent)
                    Text("\(claimables.count) do odebrania")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                .frame(minHeight: FocusSpace.touch)
            }
            .buttonStyle(FocusSecondaryButtonStyle())
            .accessibilityLabel("\(claimables.count) nagród do odebrania: \(claimables.joined(separator: ", "))")
        }
    }

    private var claimables: [String] {
        var items: [String] = []
        if game.canClaimToday { items.append("nagroda dnia") }
        if !vm.hasSpunWheelToday { items.append("koło") }
        let chests = ChestTier.allCases.reduce(0) { $0 + game.chestCount($1) }
        if chests > 0 { items.append("skrzynie (\(chests))") }
        return items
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
            }
            .buttonStyle(FocusSecondaryButtonStyle())

            Button {
                showTasks = true
            } label: {
                Label("Zadanie", systemImage: "plus")
            }
            .buttonStyle(FocusSecondaryButtonStyle())
        }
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
