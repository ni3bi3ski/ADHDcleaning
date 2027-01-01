import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Zestaw funkcji: przypomnienia, kroki, Pomodoro, misje bohatera, ekwipunek, wykresy

// MARK: Ogólne powiadomienia (godziny i włączenie)
enum GeneralReminders {
    struct Item: Identifiable {
        let id: String
        let title: String
        let icon: String
        let defaultMinutes: Int
    }

    static let items: [Item] = [
        Item(id: "daily-tasks-adhd", title: "Codzienne zadania", icon: "sun.max.fill", defaultMinutes: 8 * 60),
        Item(id: "game.reward", title: "Nagroda dnia", icon: "gift.fill", defaultMinutes: 10 * 60),
        Item(id: "game.boss", title: "Boss tygodnia", icon: "shield.lefthalf.filled", defaultMinutes: 17 * 60 + 30),
        Item(id: "game.streak", title: "Ochrona serii", icon: "flame.fill", defaultMinutes: 20 * 60),
    ]

    static func enabled(_ id: String) -> Bool {
        if let stored = UserDefaults.standard.object(forKey: "reminders.on.\(id)") as? Bool {
            return stored
        }
        return id == "daily-tasks-adhd" || id == "game.streak"
    }

    static func setEnabled(_ id: String, _ on: Bool) {
        UserDefaults.standard.set(on, forKey: "reminders.on.\(id)")
    }

    static func minutes(_ id: String) -> Int {
        if let stored = UserDefaults.standard.object(forKey: "reminders.time.\(id)") as? Int { return stored }
        return items.first(where: { $0.id == id })?.defaultMinutes ?? 8 * 60
    }

    static func setMinutes(_ id: String, _ value: Int) {
        UserDefaults.standard.set(value, forKey: "reminders.time.\(id)")
    }

    static func hour(_ id: String) -> Int { minutes(id) / 60 }
    static func minute(_ id: String) -> Int { minutes(id) % 60 }
}

// MARK: Przypomnienia o konkretnych questach
struct ReminderSpec: Codable, Equatable {
    var minutes: Int
    var weekday: Int = 2
    var day: Int = 1
}

final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()

    static let freeReminderLimit = 3
    private static var permissionCache: Bool?

    @Published var specs: [String: ReminderSpec] = [:] {
        didSet {
            if let data = try? JSONEncoder().encode(specs) {
                UserDefaults.standard.set(data, forKey: "reminders.specs")
            }
        }
    }
    @Published var revision = 0
    @Published var permissionDenied = false

    private var taskGeneration: [String: Int] = [:]
    private var generalGeneration: [String: Int] = [:]

    init() {
        if let data = UserDefaults.standard.data(forKey: "reminders.specs"),
           let decoded = try? JSONDecoder().decode([String: ReminderSpec].self, from: data) {
            specs = decoded
        }
    }

    static func ensurePermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let granted: Bool
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            granted = true
        case .notDetermined:
            granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default:
            granted = false
        }
        permissionCache = granted
        return granted
    }

    func set(_ spec: ReminderSpec?, for task: CleaningTask) {
        let key = task.id.uuidString
        let generation = (taskGeneration[key] ?? 0) + 1
        taskGeneration[key] = generation
        if spec == nil {
            apply(nil, to: task)
            return
        }
        if Self.permissionCache == true {
            apply(spec, to: task)
            return
        }
        Task { @MainActor in
            let granted = await Self.ensurePermission()
            guard self.taskGeneration[key] == generation else { return }
            guard granted else {
                self.permissionDenied = true
                return
            }
            self.apply(spec, to: task)
        }
    }

    private func apply(_ spec: ReminderSpec?, to task: CleaningTask) {
        specs[task.id.uuidString] = spec
        schedule(task: task)
        NudgePlanner.shared.refreshSoon()
    }

    func setGeneral(_ id: String, _ on: Bool, vm: AppViewModel) {
        let generation = (generalGeneration[id] ?? 0) + 1
        generalGeneration[id] = generation
        if !on {
            GeneralReminders.setEnabled(id, false)
            applyGeneral(vm: vm)
            return
        }
        if Self.permissionCache == true {
            GeneralReminders.setEnabled(id, true)
            applyGeneral(vm: vm)
            return
        }
        Task { @MainActor in
            let granted = await Self.ensurePermission()
            guard self.generalGeneration[id] == generation else { return }
            if granted {
                GeneralReminders.setEnabled(id, true)
            } else {
                GeneralReminders.setEnabled(id, false)
                self.permissionDenied = true
            }
            self.applyGeneral(vm: vm)
        }
    }

    func schedule(task: CleaningTask) {
        let center = UNUserNotificationCenter.current()
        let identifier = "quest-\(task.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let spec = specs[task.id.uuidString] else { return }
        let title = task.title
        let frequency = task.frequency
        let content = UNMutableNotificationContent()
        content.title = "Quest: \(title)"
        content.body = "Czas na: \(title). " + ReminderStore.nudge()
        content.sound = .default
        var comps = DateComponents()
        comps.hour = spec.minutes / 60
        comps.minute = spec.minutes % 60
        switch frequency {
        case .daily:   break
        case .weekly:  comps.weekday = spec.weekday
        case .monthly: comps.day = spec.day
        }
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    static func nudge() -> String {
        ["Jeden mały krok wystarczy. Zacznij od 2 minut.",
         "Bohater nie czeka na idealny moment. Zrób to teraz!",
         "Szybki quest i masz to z głowy.",
         "Nagroda czeka. Zacznij od najmniejszego kroku."].randomElement() ?? "Czas na quest!"
    }

    func rescheduleAll(vm: AppViewModel) {
        let validIDs = Set(vm.tasks.map { "quest-\($0.id.uuidString)" })
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let stale = requests.map { $0.identifier }.filter { $0.hasPrefix("quest-") && !validIDs.contains($0) }
            if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
        }
        for task in vm.tasks where specs[task.id.uuidString] != nil {
            schedule(task: task)
        }
        scheduleDailyGeneral()
        NudgePlanner.shared.refreshSoon()
    }

    func applyGeneral(vm: AppViewModel) {
        scheduleDailyGeneral()
        GameNotifications.reschedule(vm: vm, game: GameStore.shared)
        revision += 1
        vm.saveToCloud()
    }

    func scheduleDailyGeneral() {
        let center = UNUserNotificationCenter.current()
        let id = "daily-tasks-adhd"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard GeneralReminders.enabled(id) else { return }
        let content = UNMutableNotificationContent()
        content.title = "Twój quest na dziś"
        content.body = ReminderStore.nudge()
        content.sound = .default
        var comps = DateComponents()
        comps.hour = GeneralReminders.hour(id)
        comps.minute = GeneralReminders.minute(id)
        center.add(UNNotificationRequest(identifier: id, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
    }
}

struct ReminderSettingsView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = ReminderStore.shared
    @ObservedObject private var premium = PremiumStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showPaywall = false

    private let weekdayNames = ["", "Niedziela", "Poniedziałek", "Wtorek", "Środa", "Czwartek", "Piątek", "Sobota"]

    private var activeCount: Int {
        vm.tasks.filter { store.specs[$0.id.uuidString] != nil }.count
    }

    private var limitReached: Bool {
        !premium.isPremium && activeCount >= ReminderStore.freeReminderLimit
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(GeneralReminders.items) { item in
                        generalRow(item)
                    }
                } header: {
                    Text("Ogólne powiadomienia")
                } footer: {
                    Text("Włącz lub wyłącz każde z nich i ustaw godzinę.")
                }

                NotificationComfortSection()

                Section {
                    if vm.tasks.isEmpty {
                        Text("Brak questów.").foregroundStyle(.secondary)
                    }
                    reminderGroup("Dzienne", .daily)
                    reminderGroup("Tygodniowe", .weekly)
                    reminderGroup("Miesięczne", .monthly)
                } header: {
                    Text("Przypomnienia o questach")
                } footer: {
                    Text(premium.isPremium
                         ? "Dzienne questy przypominają codziennie, tygodniowe w wybrany dzień tygodnia, a miesięczne w wybrany dzień miesiąca."
                         : "W darmowej wersji możesz włączyć przypomnienia dla \(ReminderStore.freeReminderLimit) questów. W Premium nie ma limitu.")
                }

                if !premium.isPremium {
                    Section {
                        PremiumUpsellCard(
                            title: "Przypomnienia: \(activeCount) z \(ReminderStore.freeReminderLimit)",
                            message: "W Premium ustawisz przypomnienia dla wszystkich questów, bez limitu."
                        ) {
                            showPaywall = true
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Przypomnienia")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: store.specs) { _, _ in vm.saveToCloud() }
            .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
            .alert("Powiadomienia są wyłączone", isPresented: $store.permissionDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Włącz powiadomienia dla aplikacji w Ustawieniach, aby zapisywać przypomnienia.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }

    @ViewBuilder
    private func reminderGroup(_ title: String, _ freq: TaskFrequency) -> some View {
        let list = vm.tasks.filter { $0.frequency == freq }
        if !list.isEmpty {
            let active = list.filter { store.specs[$0.id.uuidString] != nil }.count
            DisclosureGroup("\(title) (\(active)/\(list.count))") {
                ForEach(list) { task in
                    taskRow(task)
                }
            }
        }
    }

    private func timeBinding(minutes: Int, onSet: @escaping (Int) -> Void) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                onSet((c.hour ?? 0) * 60 + (c.minute ?? 0))
            }
        )
    }

    private func generalRow(_ item: GeneralReminders.Item) -> some View {
        let isOn = GeneralReminders.enabled(item.id)
        return HStack {
            Toggle(isOn: Binding(
                get: { GeneralReminders.enabled(item.id) },
                set: { on in store.setGeneral(item.id, on, vm: vm) }
            )) {
                HStack(spacing: 6) {
                    Image(systemName: item.icon)
                    Text(L10n.name(item.title))
                }
            }
            if isOn {
                DatePicker("", selection: timeBinding(minutes: GeneralReminders.minutes(item.id)) { value in
                    GeneralReminders.setMinutes(item.id, value)
                    store.applyGeneral(vm: vm)
                }, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .fixedSize()
            }
        }
    }

    private func taskRow(_ task: CleaningTask) -> some View {
        let spec = store.specs[task.id.uuidString]
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.name(task.title))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.specs[task.id.uuidString] != nil },
                    set: { on in
                        if on && limitReached {
                            HapticManager.impact(.soft)
                            showPaywall = true
                            return
                        }
                        store.set(on ? ReminderSpec(minutes: 19 * 60) : nil, for: task)
                    }
                ))
                .labelsHidden()
            }
            if let spec {
                HStack {
                    DatePicker("Godzina", selection: timeBinding(minutes: spec.minutes) { value in
                        var s = spec
                        s.minutes = value
                        store.set(s, for: task)
                    }, displayedComponents: .hourAndMinute)
                    if task.frequency == .weekly {
                        Picker("Dzień", selection: Binding(
                            get: { spec.weekday },
                            set: { value in
                                var s = spec
                                s.weekday = value
                                store.set(s, for: task)
                            }
                        )) {
                            ForEach(1...7, id: \.self) { d in
                                Text(weekdayNames[d]).tag(d)
                            }
                        }
                    }
                    if task.frequency == .monthly {
                        Stepper("Dzień \(spec.day)", value: Binding(
                            get: { spec.day },
                            set: { value in
                                var s = spec
                                s.day = value
                                store.set(s, for: task)
                            }
                        ), in: 1...28)
                    }
                }
            }
        }
    }
}
