#if !targetEnvironment(macCatalyst)
import ActivityKit
import Foundation

@MainActor
enum PomodoroLive {
    private static var current: Activity<PomodoroActivityAttributes>?

    static func sync(phase: PomodoroEngine.Phase, running: Bool, remaining: TimeInterval,
                     total: TimeInterval, series: Int, endDate: Date?) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let key: String
        let emoji: String
        switch phase {
        case .work:       key = "work";  emoji = "🍅"
        case .shortBreak: key = "short"; emoji = "☕️"
        case .longBreak:  key = "long";  emoji = "🌴"
        }

        let boss = GameStore.shared.boss
        let bossName = boss.map { BossCatalog.name($0.kind) } ?? ""
        let bossHP = boss?.hp ?? 0
        let bossMax = boss?.maxHP ?? 0

        let safeTotal = max(total, 1)
        let end = running ? (endDate ?? Date().addingTimeInterval(remaining)) : Date()
        let start = running ? end.addingTimeInterval(-safeTotal) : Date()

        let state = PomodoroActivityAttributes.ContentState(
            phaseKey: key, title: phase.title, emoji: emoji, running: running,
            startDate: start, endDate: end, remaining: remaining,
            total: safeTotal, series: series,
            bossName: bossName, bossHP: bossHP, bossMax: bossMax)
        let content = ActivityContent(state: state,
                                      staleDate: running ? end.addingTimeInterval(120) : nil)

        if let activity = current ?? Activity<PomodoroActivityAttributes>.activities.first {
            current = activity
            Task { await activity.update(content) }
        } else {
            current = try? Activity.request(attributes: PomodoroActivityAttributes(),
                                            content: content, pushType: nil)
        }
    }

    static func end() {
        let list = Activity<PomodoroActivityAttributes>.activities
        current = nil
        guard !list.isEmpty else { return }
        Task {
            for activity in list {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}

#else
import Foundation

@MainActor
enum PomodoroLive {
    static func sync(phase: PomodoroEngine.Phase, running: Bool, remaining: TimeInterval,
                     total: TimeInterval, series: Int, endDate: Date?) {}
    static func end() {}
}
#endif
