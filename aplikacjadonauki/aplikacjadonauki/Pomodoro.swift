import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: Pomodoro
enum PomodoroStats {
    static func dayString() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static var todayCount: Int {
        UserDefaults.standard.string(forKey: "pomo.day") == dayString() ? UserDefaults.standard.integer(forKey: "pomo.count") : 0
    }

    static var total: Int { UserDefaults.standard.integer(forKey: "pomo.total") }

    @discardableResult
    static func increment() -> Int {
        let d = UserDefaults.standard
        let count = todayCount + 1
        d.set(dayString(), forKey: "pomo.day")
        d.set(count, forKey: "pomo.count")
        d.set(total + 1, forKey: "pomo.total")
        return count
    }
}

final class PomodoroEngine: ObservableObject {
    static let shared = PomodoroEngine()

    enum Phase {
        case work, shortBreak, longBreak

        var title: String {
            switch self {
            case .work:       return "Skupienie"
            case .shortBreak: return "Krótka przerwa"
            case .longBreak:  return "Długa przerwa"
            }
        }

        var color: Color {
            switch self {
            case .work:       return .red
            case .shortBreak: return .green
            case .longBreak:  return .teal
            }
        }
    }

    static let presets: [(work: Int, short: Int, long: Int)] = [(25, 5, 15), (50, 10, 25), (15, 3, 10)]

    @Published var phase: Phase = .work
    @Published var running = false
    @Published var remaining: TimeInterval = 25 * 60
    @Published var series = 0
    @Published var todayCount = PomodoroStats.todayCount
    private var todayKey = PomodoroStats.dayString()
    private var cancellables = Set<AnyCancellable>()
    @Published var preset = 0 {
        didSet {
            UserDefaults.standard.set(preset, forKey: "pomo.preset")
            if !running { remaining = duration(for: phase) }
            vm?.saveToCloud()
        }
    }

    weak var vm: AppViewModel?
    var endDate: Date?
    var ticker: Timer?

    init() {
        let stored = UserDefaults.standard.integer(forKey: "pomo.preset")
        let p = min(max(stored, 0), Self.presets.count - 1)
        preset = p
        remaining = TimeInterval(Self.presets[p].work * 60)
        PomodoroLive.end()
        NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in self?.handleDayChange() }
            }
            .store(in: &cancellables)
    }

    func duration(for phase: Phase) -> TimeInterval {
        let p = Self.presets[preset]
        switch phase {
        case .work:       return TimeInterval(p.work * 60)
        case .shortBreak: return TimeInterval(p.short * 60)
        case .longBreak:  return TimeInterval(p.long * 60)
        }
    }

    var progress: Double {
        let total = duration(for: phase)
        return total > 0 ? min(1, max(0, 1 - remaining / total)) : 0
    }

    func start() {
        guard !running else { return }
        refreshTodayIfNeeded()
        endDate = Date().addingTimeInterval(remaining)
        running = true
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        scheduleEndNotification(after: remaining)
        if phase == .work { FocusWatcher.shared.announce(minutes: Int(remaining / 60)) }
        pushLive()
    }

    func pause() {
        guard running else { return }
        remaining = max(0, endDate?.timeIntervalSinceNow ?? remaining)
        stopTicker()
        running = false
        endDate = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["pomodoro.end", "pomodoro.pre"])
        pushLive()
    }

    func reset() {
        pause()
        phase = .work
        series = 0
        remaining = duration(for: .work)
        PomodoroLive.end()
    }

    func skipBreak() {
        guard phase != .work else { return }
        pause()
        phase = .work
        remaining = duration(for: .work)
        PomodoroLive.end()
    }

    func pushLive() {
        PomodoroLive.sync(phase: phase, running: running, remaining: remaining,
                          total: duration(for: phase), series: series, endDate: endDate)
    }

    /// Natychmiast wyrównuje stan po powrocie z tła.
    func reconcile() {
        refreshTodayIfNeeded()
        guard running, let end = endDate else {
            pushLive()
            return
        }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining <= 0 {
            complete(overdue: max(0, -end.timeIntervalSinceNow))
        } else {
            pushLive()
        }
    }

    private func handleDayChange() {
        refreshTodayIfNeeded()
        pushLive()
    }

    private func refreshTodayIfNeeded() {
        let key = PomodoroStats.dayString()
        guard key != todayKey else { return }
        todayKey = key
        todayCount = PomodoroStats.todayCount
    }

    func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    func tick() {
        guard running, let end = endDate else { return }
        refreshTodayIfNeeded()
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining <= 0 { complete() }
    }

    func complete(overdue: TimeInterval = 0) {
        guard running else { return }
        let finishedWork = (phase == .work)
        stopTicker()
        running = false
        endDate = nil
        switch phase {
        case .work:
            series += 1
            todayCount = PomodoroStats.increment()
            WeeklyReport.logPomodoro()
            rewardSession()
            if series >= 4 {
                series = 0
                rewardSeries()
                phase = .longBreak
            } else {
                phase = .shortBreak
            }
            let breakLength = duration(for: phase)
            let left = breakLength - overdue
            if left > 0 {
                remaining = left
                start()
            } else {
                phase = .work
                remaining = duration(for: .work)
                PomodoroLive.end()
            }
        case .shortBreak, .longBreak:
            phase = .work
            remaining = duration(for: .work)
            PomodoroLive.end()
        }
        if finishedWork { HapticManager.pomodoroWorkDone() } else { HapticManager.pomodoroBreakDone() }
        SoundManager.shared.playMagic()
    }

    func rewardSession() {
        guard let vm else { return }
        let minutes = Self.presets[preset].work
        GameStore.addXP(vm, minutes)
        let seconds = TimeInterval(minutes * 60)
        vm.profile.focusSessions.append(
            FocusSession(startTime: Date().addingTimeInterval(-seconds), duration: seconds, completedTasks: 0))
        var focusBonus = vm.hasFocusMaster ? 10 : 0
        if vm.profile.inventory.contains(where: { $0.name == "Zegar Fokusa" }) { focusBonus += 10 }
        if focusBonus > 0 { GameStore.addXP(vm, focusBonus) }
        vm.gold += max(3, minutes / 5)
        GameStore.shared.hitBoss(quests: 1, vm: vm)
        vm.saveToCloud()
        HeroMissions.shared.evaluate(vm: vm)
        vm.refreshAchievements()
    }

    func rewardSeries() {
        guard let vm else { return }
        GameStore.addXP(vm, 40)
        vm.gold += 25
        vm.playerHP = min(100, vm.playerHP + 10)
        GameStore.shared.addChest(.silver)
        let item = EquipmentStore.shared.rollItem(source: .pomodoro, vm: vm, chance: 0.4)
        GameStore.shared.showToast("Seria 4 sesji! Srebrna skrzynia" + (item.map { " · \($0.icon) \($0.name)" } ?? ""))
        vm.saveToCloud()
        vm.refreshAchievements()
    }

    func scheduleEndNotification(after seconds: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        let content = UNMutableNotificationContent()
        content.title = phase == .work ? "Koniec sesji skupienia!" : "Koniec przerwy"
        content.body = phase == .work ? "Świetna robota! Czas na przerwę." : "Wracamy do działania?"
        content.sound = .default
        center.removePendingNotificationRequests(withIdentifiers: ["pomodoro.end", "pomodoro.pre"])
        center.add(UNNotificationRequest(
            identifier: "pomodoro.end", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)))
        schedulePreNotification(after: seconds)
    }
}

struct PomodoroView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var engine = PomodoroEngine.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    private func format(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Picker("Tryb", selection: $engine.preset) {
                    ForEach(0..<PomodoroEngine.presets.count, id: \.self) { i in
                        let p = PomodoroEngine.presets[i]
                        Text("\(p.work)/\(p.short)").tag(i)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(engine.running)

                ZStack {
                    Circle().stroke(engine.phase.color.opacity(0.18), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: engine.progress)
                        .stroke(engine.phase.color.gradient,
                                style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.5), value: engine.progress)
                    VStack(spacing: 6) {
                        Text(format(engine.remaining))
                            .font(.system(size: 48, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                        Text(engine.phase.title)
                            .font(.headline)
                            .foregroundStyle(engine.phase.color)
                    }
                }
                .frame(width: 220, height: 220)

                KenneyProgressBar(progress: engine.progress, tint: engine.phase.color, height: 12)
                    .frame(width: 220)

                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < engine.series ? Color.red : Color.gray.opacity(0.3))
                            .frame(width: 14, height: 14)
                    }
                }
                Text("Dziś: \(engine.todayCount) sesji · 4 sesje pod rząd = srebrna skrzynia")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    KenneyPrimaryButton(
                        title: engine.running ? "Pauza" : "Start",
                        icon: engine.running ? "pause.fill" : "play.fill",
                        color: engine.running ? .blue : .green
                    ) {
                        if engine.running { engine.pause() } else { engine.start() }
                    }

                    if engine.phase != .work {
                        Button("Pomiń przerwę") { engine.skipBreak() }
                            .buttonStyle(.bordered)
                    } else if engine.running || engine.series > 0 {
                        Button("Reset") { engine.reset() }
                            .buttonStyle(.bordered)
                    }
                }

                Text("Za każdą sesję: XP, złoto i cios w bossa. Timer działa także po zamknięciu tego okna.")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding()
            .navigationTitle("Pomodoro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .onAppear { engine.vm = vm }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active { engine.reconcile() }
            }
        }
    }
}
