import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: Narzędzia na ekranie głównym
struct FeaturesCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var equipment = EquipmentStore.shared
    @State private var showPomodoro = false

    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Skupienie", systemImage: "timer")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible())], spacing: 10) {
                tile("", pomodoro.running ? "Pomodoro \(mmss(pomodoro.remaining))" : "Pomodoro",
                     "Skupienie z przerwami") { showPomodoro = true }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: accent)
        .onAppear { pomodoro.vm = vm }
        .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
    }

    private func tile(_ emoji: String, _ title: String, _ subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(accent.opacity(0.10)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(accent.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: Statystyki w czasie
struct ProgressTimelineCard: View {
    @ObservedObject var vm: AppViewModel
    @State private var range = 14

    struct DayPoint: Identifiable {
        let date: Date
        let xp: Int
        let quests: Int
        var id: Date { date }
    }

    private var points: [DayPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<range).reversed().compactMap { offset -> DayPoint? in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let items = vm.dailyStats.filter { cal.isDate($0.date, inSameDayAs: day) }
            return DayPoint(date: day,
                            xp: items.reduce(0) { $0 + $1.expEarned },
                            quests: items.reduce(0) { $0 + $1.tasksCompleted })
        }
    }

    private func dayStreaks() -> (current: Int, best: Int) {
        let cal = Calendar.current
        let days = Set(vm.dailyStats.filter { $0.tasksCompleted > 0 }.map { cal.startOfDay(for: $0.date) })
        guard !days.isEmpty else { return (0, 0) }
        let sorted = days.sorted()
        var best = 1
        var run = 1
        for i in 1..<sorted.count {
            if let next = cal.date(byAdding: .day, value: 1, to: sorted[i - 1]), next == sorted[i] {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
        }
        var current = 0
        var cursor = cal.startOfDay(for: Date())
        if !days.contains(cursor), let yesterday = cal.date(byAdding: .day, value: -1, to: cursor) {
            cursor = yesterday
        }
        while days.contains(cursor) {
            current += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return (current, best)
    }

    var body: some View {
        let pts = points
        let totalXP = pts.reduce(0) { $0 + $1.xp }
        let totalQuests = pts.reduce(0) { $0 + $1.quests }
        let best = pts.map { $0.quests }.max() ?? 0
        let streaks = dayStreaks()
        let strideDays = range > 14 ? 7 : (range > 7 ? 2 : 1)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Postęp w czasie", systemImage: "chart.xyaxis.line")
                    .font(.headline)
                Spacer()
            }
            Picker("Zakres", selection: $range) {
                Text("7 dni").tag(7)
                Text("14 dni").tag(14)
                Text("30 dni").tag(30)
            }
            .pickerStyle(.segmented)

            Text("XP dziennie").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Chart(pts) { p in
                BarMark(x: .value("Dzień", p.date, unit: .day), y: .value("XP", p.xp))
                    .foregroundStyle(Color.blue.gradient)
                    .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: strideDays)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                }
            }
            .frame(height: 140)

            Text("Ukończone questy dziennie").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Chart(pts) { p in
                BarMark(x: .value("Dzień", p.date, unit: .day), y: .value("Questy", p.quests))
                    .foregroundStyle(Color.green.gradient)
                    .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: strideDays)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                }
            }
            .frame(height: 110)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                stat("Razem XP", "\(totalXP)")
                stat("Razem questów", "\(totalQuests)")
                stat("Średnio dziennie", String(format: "%.1f", Double(totalQuests) / Double(max(1, range))))
                stat("Najlepszy dzień", "\(best)")
                stat("Seria dni", "\(streaks.current)")
                stat("Rekord serii dni", "\(streaks.best)")
            }
            Text("Seria tygodni: \(vm.streak)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: .purple)
        .padding(.horizontal)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.heavy))
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(FocusPalette.surfaceRaised))
    }
}


// MARK: - Cele (misje dnia, misje bohatera, boss, wyzwanie tygodnia)
struct GoalsView: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    MissionsCard(vm: vm, accent: accent)
                    HeroMissionsCard(vm: vm, accent: accent)
                    BossCard(vm: vm, accent: accent)
                    if let challenge = vm.weeklyChallenge {
                        WeeklyChallengeCardView(challenge: challenge)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Cele")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }
}
