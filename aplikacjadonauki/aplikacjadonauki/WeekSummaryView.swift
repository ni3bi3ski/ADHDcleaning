import SwiftUI
import Charts

// MARK: - Model tygodnia

struct WeekDay: Identifiable {
    let id = UUID()
    let date: Date
    let tasks: Int
    let xp: Int

    var weekdayShort: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.dateFormat = "EE"
        return f.string(from: date).capitalized
    }

    var isToday: Bool { Calendar.current.isDateInToday(date) }
}

struct WeekSnapshot {
    var days: [WeekDay]
    var tasksDone: Int
    var xpEarned: Int
    var focusSessions: Int
    var streak: Int

    var bestDay: WeekDay? {
        days.max { $0.tasks < $1.tasks }.flatMap { $0.tasks > 0 ? $0 : nil }
    }

    var activeDays: Int { days.filter { $0.tasks > 0 }.count }

    var headline: String {
        if tasksDone == 0 { return "Nowy tydzień, nowy start" }
        if activeDays >= 6 { return "Prawie codziennie. To już nawyk" }
        if tasksDone >= 15 { return "Mocny tydzień" }
        if streak >= 3 { return "Seria \(streak) dni trzyma się mocno" }
        return "Dobry początek"
    }
}

// MARK: - Źródło danych

enum WeekSummaryProvider {
    private static let pomoKey = "report.pomoLog"
    private static let taskKey = "report.taskLog"

    static func snapshot(vm: AppViewModel) -> WeekSnapshot {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let taskLog = readLog(taskKey)
        let pomoLog = readLog(pomoKey)

        var days: [WeekDay] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else { continue }
            let key = Self.key(for: date)
            let tasks = taskLog[key] ?? 0
            days.append(WeekDay(date: date, tasks: tasks, xp: tasks * 15))
        }

        let tasksDone = days.reduce(0) { $0 + $1.tasks }
        let focus = days.reduce(0) { total, day in
            total + (pomoLog[Self.key(for: day.date)] ?? 0)
        }

        return WeekSnapshot(
            days: days,
            tasksDone: tasksDone,
            xpEarned: days.reduce(0) { $0 + $1.xp },
            focusSessions: focus,
            streak: vm.streak
        )
    }

    /// Czyta log w formacie [dzień: liczba] albo [dzień], odrzucając nieznane kształty.
    private static func readLog(_ key: String) -> [String: Int] {
        let raw = UserDefaults.standard.dictionary(forKey: key)
            ?? (UserDefaults.standard.array(forKey: key) as? [String])?.reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
            ?? [:]
        var result: [String: Int] = [:]
        for (k, v) in raw {
            if let n = v as? Int { result[k] = n }
            else if let d = v as? Double { result[k] = Int(d) }
        }
        return result
    }

    private static func key(for date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

// MARK: - Ekran

struct WeekSummaryView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var shareImage: UIImage?
    @State private var showShare = false

    private var snapshot: WeekSnapshot { WeekSummaryProvider.snapshot(vm: vm) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.l) {
                    headlineCard
                    numbersRow
                    chartCard
                    bestDayCard
                    shareButton
                }
                .padding(.horizontal, FocusSpace.l)
                .padding(.vertical, FocusSpace.l)
            }
            .background(KenneyBackground(accent: .purple))
            .navigationTitle("Twój tydzień")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .sheet(isPresented: $showShare) {
                if let shareImage {
                    ShareSheet(items: [shareImage])
                }
            }
        }
    }

    // MARK: - Nagłówek

    private var headlineCard: some View {
        VStack(spacing: FocusSpace.s) {
            Text(snapshot.headline)
                .font(FocusType.screenTitle)
                .foregroundStyle(FocusPalette.text)
                .multilineTextAlignment(.center)

            Text(periodText)
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
    }

    private var periodText: String {
        guard let first = snapshot.days.first?.date,
              let last = snapshot.days.last?.date else { return "" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.dateFormat = "d MMM"
        return "\(f.string(from: first)) – \(f.string(from: last))"
    }

    // MARK: - Liczby

    private var numbersRow: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: FocusSpace.s),
                            GridItem(.flexible(), spacing: FocusSpace.s)],
                  spacing: FocusSpace.s) {
            numberTile(value: "\(snapshot.tasksDone)", label: "zadania",
                       icon: "checkmark.seal.fill", tint: FocusPalette.success)
            numberTile(value: "\(snapshot.xpEarned)", label: "XP",
                       icon: "bolt.fill", tint: .purple)
            numberTile(value: "\(snapshot.focusSessions)", label: "sesje skupienia",
                       icon: "timer", tint: .orange)
            numberTile(value: "\(snapshot.streak)", label: "dni serii",
                       icon: "flame.fill", tint: .red)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("""
        W tym tygodniu: \(snapshot.tasksDone) zadań, \(snapshot.xpEarned) punktów doświadczenia, \
        \(snapshot.focusSessions) sesji skupienia, seria \(snapshot.streak) dni.
        """)
    }

    private func numberTile(value: String, label: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon)
                .font(.footnote.weight(.bold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(FocusPalette.text)
                .contentTransition(.numericText())
            Text(label)
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
    }

    // MARK: - Wykres

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: FocusSpace.m) {
            Text("Zadania w dni")
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)

            Chart(snapshot.days) { day in
                BarMark(
                    x: .value("Dzień", day.weekdayShort),
                    y: .value("Zadania", day.tasks)
                )
                .foregroundStyle(day.isToday ? FocusPalette.action : Color.purple.opacity(0.55))
                .cornerRadius(6)
                .annotation(position: .top) {
                    if day.tasks > 0 {
                        Text("\(day.tasks)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine()
                        .foregroundStyle(FocusPalette.border)
                    AxisValueLabel()
                }
            }
            .frame(height: 170)
            .accessibilityLabel("Wykres zadań w ciągu ostatnich siedmiu dni")
            .accessibilityValue(snapshot.days.map { "\($0.weekdayShort): \($0.tasks)" }.joined(separator: ", "))
        }
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
    }

    // MARK: - Najlepszy dzień

    @ViewBuilder
    private var bestDayCard: some View {
        if let best = snapshot.bestDay {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "star.fill")
                    .font(.title3)
                    .foregroundStyle(.yellow)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.yellow.opacity(0.14)))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Najmocniejszy dzień")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Text("\(best.weekdayShort) — \(best.tasks) zadań")
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                }
                Spacer(minLength: 0)
            }
            .padding(FocusSpace.m)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(FocusPalette.surface)
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Udostępnianie

    private var shareButton: some View {
        Button {
            shareImage = renderCard()
            showShare = shareImage != nil
            HapticManager.impact(.light)
        } label: {
            Label("Udostępnij podsumowanie", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(FocusPrimaryButtonStyle())
    }

    @MainActor
    @Environment(\.displayScale) private var displayScale

    private func renderCard() -> UIImage? {
        let card = ShareCard(snapshot: snapshot, name: vm.profile.name)
            .frame(width: 390)
            .padding(FocusSpace.l)
            .background(Color(UIColor.systemBackground))

        let renderer = ImageRenderer(content: card)
        renderer.scale = displayScale
        return renderer.uiImage
    }
}

// MARK: - Karta do udostępnienia

private struct ShareCard: View {
    let snapshot: WeekSnapshot
    let name: String

    var body: some View {
        VStack(spacing: FocusSpace.m) {
            HStack {
                Text("FocusMaster")
                    .font(.headline.weight(.heavy))
                Spacer()
                Text("Ten tydzień")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(snapshot.headline)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            HStack(spacing: FocusSpace.l) {
                metric("\(snapshot.tasksDone)", "zadania")
                metric("\(snapshot.xpEarned)", "XP")
                metric("\(snapshot.streak)", "seria")
            }

            Chart(snapshot.days) { day in
                BarMark(x: .value("Dzień", day.weekdayShort),
                        y: .value("Zadania", day.tasks))
                    .foregroundStyle(Color.purple)
                    .cornerRadius(4)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 90)

            Text("\(name) · poziom \(max(1, snapshot.tasksDone / 10))")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(Color(UIColor.secondarySystemBackground))
        }
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(Font.system(.title2, design: .rounded).weight(.heavy))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Arkusz systemowy

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
