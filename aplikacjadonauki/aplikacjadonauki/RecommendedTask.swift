import Foundation

extension AppViewModel {
    /// Jedno spójne rekomendowane zadanie dla Głównej i Questów.
    var recommendedTask: CleaningTask? {
        let pending = tasks.filter { !$0.isDone }

        if let dailyEasy = pending.first(where: { $0.frequency == .daily && $0.difficulty == .easy }) {
            return dailyEasy
        }
        if let daily = pending.first(where: { $0.frequency == .daily }) {
            return daily
        }
        return pending.first
    }
}
