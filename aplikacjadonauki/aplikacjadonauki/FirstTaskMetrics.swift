import Foundation

enum FirstTaskMetrics {
    private static let completionKey = "metrics.firstTask.completedAt"
    private static let secondsKey = "metrics.firstTask.seconds"
    private static let sessionLaunch = Date()

    static func markLaunch() {
        _ = sessionLaunch
    }

    static func markFirstTaskCompleted() {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: completionKey) == nil else { return }

        let seconds = max(0, Date().timeIntervalSince(sessionLaunch))
        defaults.set(Date(), forKey: completionKey)
        defaults.set(seconds, forKey: secondsKey)

        #if DEBUG
        print(String(format: "[FirstTaskMetrics] secondsToFirstTask=%.1f", seconds))
        #endif
    }

    static var summary: String {
        let seconds = UserDefaults.standard.double(forKey: secondsKey)
        guard seconds > 0 else { return "Brak ukończonego pierwszego zadania" }
        return String(format: "Pierwsze zadanie po %.1f s od uruchomienia", seconds)
    }
}
