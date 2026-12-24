import Foundation

@MainActor
@Observable
final class TrialManager {
    static let shared = TrialManager()

    private let firstLaunchKey = "fm.firstLaunchDate"
    private let trialLengthDays = 7
    private let defaults: UserDefaults

    private(set) var firstLaunchDate: Date

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let saved = defaults.object(forKey: firstLaunchKey) as? Date {
            self.firstLaunchDate = saved
        } else {
            let now = Date()
            defaults.set(now, forKey: firstLaunchKey)
            self.firstLaunchDate = now
        }
    }

    var trialEndDate: Date {
        Calendar.current.date(byAdding: .day, value: trialLengthDays, to: firstLaunchDate) ?? firstLaunchDate
    }

    var daysLeft: Int {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: trialEndDate).day ?? 0
        return max(0, days)
    }

    var isTrialActive: Bool {
        Date() < trialEndDate
    }

    var trialStatusText: String {
        if isTrialActive {
            return daysLeft <= 1 ? "Ostatni dzień okresu próbnego" : "Pozostało \(daysLeft) dni okresu próbnego"
        } else {
            return "Okres próbny zakończony"
        }
    }

    func markAppLaunched() {
        if defaults.object(forKey: firstLaunchKey) == nil {
            let now = Date()
            defaults.set(now, forKey: firstLaunchKey)
            firstLaunchDate = now
        }
    }
}
