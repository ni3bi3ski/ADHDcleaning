import SwiftUI

struct NotificationSettingsSection: View {
    @ObservedObject private var manager = NotificationManager.shared
    @ObservedObject private var store = ReminderStore.shared

    private let dailyID = "daily-tasks-adhd"

    var body: some View {
        Section {
            Toggle("Codzienne przypomnienie o queście", isOn: Binding(
                get: { GeneralReminders.enabled(dailyID) },
                set: { on in
                    GeneralReminders.setEnabled(dailyID, on)
                    if on {
                        Task {
                            let granted = await manager.requestPermission()
                            if granted {
                                store.scheduleDailyGeneral()
                            } else {
                                GeneralReminders.setEnabled(dailyID, false)
                            }
                        }
                    } else {
                        store.scheduleDailyGeneral()
                    }
                }
            ))

            if GeneralReminders.enabled(dailyID) {
                DatePicker("Godzina", selection: Binding(
                    get: {
                        Calendar.current.date(
                            bySettingHour: GeneralReminders.hour(dailyID),
                            minute: GeneralReminders.minute(dailyID),
                            second: 0,
                            of: Date()
                        ) ?? Date()
                    },
                    set: { newValue in
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        GeneralReminders.setMinutes(dailyID, (comps.hour ?? 9) * 60 + (comps.minute ?? 0))
                        store.scheduleDailyGeneral()
                    }
                ), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Codzienne przypomnienie")
        } footer: {
            Text("Jedno krótkie powiadomienie dziennie o Twoim queście.")
        }
        .task {
            await manager.refreshStatus()
            await manager.refreshPending()
        }

        #if DEBUG
        Section {
            Button {
                Task { await manager.sendTestNotification() }
            } label: {
                Label("Wyślij testowe powiadomienie (5 s)", systemImage: "bell.badge")
            }

            if manager.pendingCount > 0 {
                LabeledContent("Zaplanowane powiadomienia", value: "\(manager.pendingCount)")
            }
        } header: {
            Text("Test")
        } footer: {
            Text("Ustaw, wróć do Ustawień i wyjdź z aplikacji na ekran główny. Banner pojawi się po 5 sekundach.")
        }
        #endif
    }
}
