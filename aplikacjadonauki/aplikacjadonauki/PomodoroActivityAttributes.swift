import ActivityKit
import Foundation

nonisolated struct PomodoroActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        var phaseKey: String
        var title: String
        var emoji: String
        var running: Bool
        var startDate: Date
        var endDate: Date
        var remaining: Double
        var total: Double
        var series: Int
        var bossName: String = ""
        var bossHP: Int = 0
        var bossMax: Int = 0
    }
}
