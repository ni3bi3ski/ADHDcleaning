import Foundation
import SwiftUI
@preconcurrency import UserNotifications
import UIKit
import FirebaseAuth
import FirebaseFirestore

// MARK: - Ustawienia powiadomien (cisza nocna, ponaglenia, druzyna, pilne)
enum NotifPrefs {
    static var quietOn: Bool { UserDefaults.standard.object(forKey: "quiet.on") as? Bool ?? true }
    static var quietStart: Int { UserDefaults.standard.object(forKey: "quiet.start") as? Int ?? 22 * 60 }
    static var quietEnd: Int { UserDefaults.standard.object(forKey: "quiet.end") as? Int ?? 7 * 60 }
    static var nagOn: Bool { UserDefaults.standard.object(forKey: "nag.on") as? Bool ?? false }
    static var teamOn: Bool { UserDefaults.standard.object(forKey: "team.notify") as? Bool ?? true }
    static var urgentOn: Bool { UserDefaults.standard.object(forKey: "ts.on") as? Bool ?? false }
    static let maxPerDay = 3

    static func isQuiet(_ date: Date) -> Bool {
        guard quietOn else { return false }
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        let s = quietStart
        let e = quietEnd
        return s <= e ? (m >= s && m < e) : (m >= s || m < e)
    }
}

// MARK: - Inteligentne powiadomienia o serii i bossie (tylko gdy cos zostalo do zrobienia)
enum SmartNotifications {
    static func dayString(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func weekString(_ date: Date) -> String {
        let c = Calendar.current
        return "\(c.component(.yearForWeekOfYear, from: date))-W\(c.component(.weekOfYear, from: date))"
    }

    static func scheduleSmart(center: UNUserNotificationCenter, id: String, hour: Int, minute: Int,
                              title: String, body: String) {
        let d = UserDefaults.standard
        let cal = Calendar.current
        let now = Date()
        center.removePendingNotificationRequests(withIdentifiers: [id, "\(id).d0", "\(id).d1", "\(id).d2"])
        guard GeneralReminders.enabled(id) else { return }
        if id == "game.boss", d.string(forKey: "smart.bossDefeatedWeek") == weekString(now) { return }
        let doneToday = d.string(forKey: "smart.doneDay") == dayString(now)

        for offset in 0...0 {
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)),
                  let fire = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day),
                  fire > now.addingTimeInterval(5) else { continue }
            if offset == 0 && id == "game.streak" && doneToday { continue }
            if NotifPrefs.isQuiet(fire) { continue }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            if id == "game.streak" && NotifPrefs.urgentOn { content.interruptionLevel = .timeSensitive }
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            center.add(UNNotificationRequest(identifier: "\(id).d\(offset)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }
}

// MARK: - Planer: przypomnienie z wyprzedzeniem i ponaglenia do questow dziennych
@MainActor
final class NudgePlanner {
    static let shared = NudgePlanner()
    private weak var vm: AppViewModel?
    private var lastRun = Date.distantPast

    private struct Planned: Sendable {
        let id: String
        let date: Date
        let title: String
        let body: String
    }

    func refreshSoon() {
        if let vm { refresh(vm: vm, force: true) }
    }

    func refresh(vm: AppViewModel, force: Bool = false) {
        self.vm = vm
        if !force && Date().timeIntervalSince(lastRun) < 20 { return }
        lastRun = Date()
        let d = UserDefaults.standard
        if vm.todayTasksCompleted > 0 {
            d.set(SmartNotifications.dayString(Date()), forKey: "smart.doneDay")
        } else {
            d.removeObject(forKey: "smart.doneDay")
        }
        if GameStore.shared.boss?.defeated == true {
            d.set(SmartNotifications.weekString(Date()), forKey: "smart.bossDefeatedWeek")
        } else {
            d.removeObject(forKey: "smart.bossDefeatedWeek")
        }
        planQuestNudges(vm: vm)
        GameNotifications.reschedule(vm: vm, game: GameStore.shared)
    }

    private func planQuestNudges(vm: AppViewModel) {
        let cal = Calendar.current
        let now = Date()
        let startToday = cal.startOfDay(for: now)
        let specs = ReminderStore.shared.specs
        var planned: [Planned] = []

        for task in vm.tasks where task.frequency == .daily {
            guard let spec = specs[task.id.uuidString] else { continue }
            for offset in 0...0 {
                if offset == 0 && task.isDone { continue }
                guard let day = cal.date(byAdding: .day, value: offset, to: startToday),
                      let base = cal.date(bySettingHour: spec.minutes / 60, minute: spec.minutes % 60, second: 0, of: day) else { continue }
                var steps: [(String, Int, String, String)] = [
                    ("pre", -10, L10n.name("⏳ Za 10 minut"), L10n.isEnglish ? "\(L10n.name(task.title)). Get ready, it's just a small step." : "\(L10n.name(task.title)). Przygotuj się, to tylko mały krok.")
                ]
                if NotifPrefs.nagOn {
                    steps.append(("n1", 10, L10n.name("Quest nadal czeka"), L10n.isEnglish ? "\(L10n.name(task.title)): start with 2 minutes, the rest will follow." : "\(L10n.name(task.title)): zacznij od 2 minut, reszta pójdzie sama."))
                    steps.append(("n2", 30, L10n.name("Ostatnie wezwanie ⚔️"), L10n.isEnglish ? "\(L10n.name(task.title)): take at least one small step and the reward and streak are yours." : "\(L10n.name(task.title)): zrób choć jeden mały krok, a nagroda i seria są Twoje."))
                }
                for (kind, delta, title, body) in steps {
                    guard let fire = cal.date(byAdding: .minute, value: delta, to: base),
                          fire > now.addingTimeInterval(5),
                          !NotifPrefs.isQuiet(fire) else { continue }
                    planned.append(Planned(id: "nag-\(task.id.uuidString)-\(offset)-\(kind)",
                                           date: fire, title: title, body: body))
                }
            }
        }

        planned.sort { $0.date < $1.date }
        var perDay: [Date: Int] = [:]
        var kept: [Planned] = []
        for p in planned {
            let key = cal.startOfDay(for: p.date)
            if perDay[key, default: 0] >= NotifPrefs.maxPerDay { continue }
            perDay[key, default: 0] += 1
            kept.append(p)
            if kept.count >= 12 { break }
        }

        let items = kept
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let old = requests.map { $0.identifier }.filter { $0.hasPrefix("nag-") }
            if !old.isEmpty { center.removePendingNotificationRequests(withIdentifiers: old) }
            for p in items {
                let content = UNMutableNotificationContent()
                content.title = p.title
                content.body = p.body
                content.sound = .default
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: p.date)
                center.add(UNNotificationRequest(identifier: p.id, content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
            }
        }
    }
}

// MARK: - Pomodoro: ostrzezenie z wyprzedzeniem
extension PomodoroEngine {
    func schedulePreNotification(after seconds: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["pomodoro.pre"])
        let lead: TimeInterval = phase == .work ? 5 * 60 : 60
        guard seconds > lead + 60 else { return }
        let content = UNMutableNotificationContent()
        content.title = L10n.name(phase == .work ? "⏳ 5 minut do końca sesji" : "⏳ Przerwa kończy się za minutę")
        content.body = L10n.name(phase == .work ? "Dokończ myśl i zanotuj, gdzie skończyłeś." : "Za chwilę wracamy do działania. Przygotuj się.")
        content.sound = .default
        center.add(UNNotificationRequest(
            identifier: "pomodoro.pre", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds - lead, repeats: false)))
    }
}

// MARK: - Druzyna: "kolega zaczal sesje skupienia" (body doubling)
@MainActor
final class FocusWatcher {
    static let shared = FocusWatcher()
    private var seen: [String: Double]? = nil

    func announce(minutes: Int) {
        guard let code = TeamBoss.shared.code, let uid = Auth.auth().currentUser?.uid else { return }
        let name = UserDefaults.standard.string(forKey: "team.name") ?? "Bohater"
        let until = Date().addingTimeInterval(Double(max(1, minutes)) * 60)
        let value: [String: Any] = ["at": FieldValue.serverTimestamp(), "until": Timestamp(date: until), "name": name]
        Firestore.firestore().collection("teams").document(code).updateData([
            FieldPath(["focus", uid]): value
        ]) { _ in }
    }

    func process(data: [String: Any], myUID: String, names: [String: String]) {
        let focus = data["focus"] as? [String: Any] ?? [:]
        let baseline = seen
        var current: [String: Double] = [:]
        for (id, raw) in focus where id != myUID {
            guard let f = raw as? [String: Any],
                  let at = (f["at"] as? Timestamp)?.dateValue(),
                  let until = (f["until"] as? Timestamp)?.dateValue() else { continue }
            current[id] = at.timeIntervalSince1970
            guard let baseline,
                  until > Date(),
                  Date().timeIntervalSince(at) < 600,
                  at.timeIntervalSince1970 > (baseline[id] ?? 0) else { continue }
            notify(name: names[id] ?? (f["name"] as? String) ?? L10n.name("Ktoś z drużyny"))
        }
        seen = current
    }

    private func notify(name: String) {
        guard NotifPrefs.teamOn else { return }
        let body = L10n.isEnglish ? "\(name) just started a focus session. Want to join? 🍅" : "\(name) właśnie zaczął sesję skupienia. Dołączysz? 🍅"
        GameStore.shared.showToast("👥 " + body)
        guard UIApplication.shared.applicationState != .active, !NotifPrefs.isQuiet(Date()) else { return }
        let content = UNMutableNotificationContent()
        content.title = L10n.name("Drużyna się skupia!")
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "team.focus.\(UUID().uuidString)", content: content,
                                  trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }
}

// MARK: - Ustawienia: komfort powiadomien
struct NotificationComfortSection: View {
    @AppStorage("quiet.on") private var quietOn = true
    @AppStorage("quiet.start") private var quietStart = 22 * 60
    @AppStorage("quiet.end") private var quietEnd = 7 * 60
    @AppStorage("nag.on") private var nagOn = false
    @AppStorage("team.notify") private var teamOn = true
    @AppStorage("ts.on") private var urgentOn = false

    private var signature: String { "\(quietOn)-\(quietStart)-\(quietEnd)-\(nagOn)-\(urgentOn)" }

    private func timeBinding(_ value: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: value.wrappedValue / 60, minute: value.wrappedValue % 60,
                                      second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                value.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            }
        )
    }

    var body: some View {
        Section {
            Toggle("Cisza nocna", isOn: $quietOn)
            if quietOn {
                DatePicker("Od", selection: timeBinding($quietStart), displayedComponents: .hourAndMinute)
                DatePicker("Do", selection: timeBinding($quietEnd), displayedComponents: .hourAndMinute)
            }
            Toggle("Ponaglenia do questów (10 i 30 min po czasie)", isOn: $nagOn)
            Toggle("Powiadomienia drużyny", isOn: $teamOn)
            Toggle("Pilne przypomnienie o serii", isOn: $urgentOn)
        } header: {
            Text("Komfort powiadomień")
        } footer: {
            Text("Cisza nocna dotyczy ponagleń, przypomnień z wyprzedzeniem, serii, bossa i powiadomień drużyny. Pilne przypomnienie przebija tryb Skupienia, jeśli w Xcode jest włączona zdolność Time Sensitive Notifications.")
        }
        .onChange(of: signature) { _, _ in NudgePlanner.shared.refreshSoon() }
    }
}
