import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Wzory haptyki (skrzynie, Pomodoro) + przełącznik
extension HapticManager {
    private static func pulse(_ style: UIImpactFeedbackGenerator.FeedbackStyle, _ intensity: CGFloat = 1.0, after delay: TimeInterval = 0) {
        let level = max(0, min(1, intensity))
        let fire = {
            guard HapticManager.enabled else { return }
            UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: level)
        }
        if delay <= 0 { fire() } else { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: fire) }
    }

    private static func success(after delay: TimeInterval = 0) {
        let fire = {
            guard HapticManager.enabled else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        if delay <= 0 { fire() } else { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: fire) }
    }

    /// Narastające drżenie podczas trzęsienia skrzyni.
    static func chestRumble(duration: TimeInterval = 1.0) {
        guard enabled else { return }
        let step = 0.08
        let steps = max(1, Int(duration / step))
        for i in 0..<steps {
            let t = Double(i) / Double(steps)
            let style: UIImpactFeedbackGenerator.FeedbackStyle = t < 0.4 ? .light : (t < 0.75 ? .medium : .rigid)
            pulse(style, CGFloat(0.3 + 0.7 * t), after: Double(i) * step)
        }
    }

    /// Uderzenie przy otwarciu: im lepsza skrzynia, tym dłuższy akcent.
    static func chestOpen(tier: ChestTier) {
        guard enabled else { return }
        let rank = ChestTier.allCases.firstIndex(of: tier).map { ChestTier.allCases.distance(from: ChestTier.allCases.startIndex, to: $0) } ?? 0
        switch rank {
        case 0:
            pulse(.heavy)
            success(after: 0.10)
        case 1:
            pulse(.heavy)
            pulse(.rigid, 0.9, after: 0.09)
            success(after: 0.20)
        default:
            pulse(.heavy)
            pulse(.rigid, 1.0, after: 0.08)
            pulse(.heavy, 1.0, after: 0.16)
            success(after: 0.26)
            pulse(.soft, 0.6, after: 0.50)
        }
    }

    /// Grad uderzeń przy otwieraniu wielu skrzyń naraz.
    static func hail(count: Int) {
        guard enabled else { return }
        let n = min(max(count, 2), 14)
        let gap = 0.06
        for i in 0..<n {
            pulse(i % 2 == 0 ? .medium : .rigid, CGFloat.random(in: 0.5...1.0), after: Double(i) * gap)
        }
        let end = Double(n) * gap + 0.08
        pulse(.heavy, 1.0, after: end)
        success(after: end + 0.10)
    }

    /// Koniec sesji pracy w Pomodoro.
    static func pomodoroWorkDone() {
        guard enabled else { return }
        pulse(.heavy)
        pulse(.heavy, 1.0, after: 0.12)
        success(after: 0.25)
    }

    /// Koniec przerwy w Pomodoro (lżejszy sygnał).
    static func pomodoroBreakDone() {
        guard enabled else { return }
        pulse(.soft, 0.8)
        pulse(.light, 0.7, after: 0.15)
    }
}

struct HapticToggleRow: View {
    @AppStorage("settings.haptics") private var on = true

    var body: some View {
        Toggle("Wibracje (haptyka)", isOn: $on)
            .onChange(of: on) { _, newValue in
                if newValue { HapticManager.impact(.medium) }
            }
    }
}
