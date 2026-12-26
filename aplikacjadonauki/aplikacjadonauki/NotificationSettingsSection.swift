import SwiftUI

struct NotificationSettingsSection: View {
    @ObservedObject private var manager = NotificationManager.shared

    @AppStorage("notify.daily.enabled") private var enabled = false
    @AppStorage("notify.daily.hour") private var hour = 9
    @AppStorage("notify.daily.minute") private var minute = 0

    @State private var time = Date()

    var body: some View {
        Section {
            Toggle("Codzienne przypomnienie o queście", isOn: $enabled)
                .onChange(of: enabled) { _, newValue in
                    Task { await apply(enabled: newValue) }
                }

            if enabled {
                DatePicker(
                    "Godzina",
                    selection: $time,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: time) { _, newValue in
                    let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                    hour = comps.hour ?? 9
                    minute = comps.minute ?? 0
                    manager.scheduleDailyReminder(hour: hour, minute: minute)
                }
            }
        } header: {
            Text("Codzienne przypomnienie")
        } footer: {
            Text("Jedno krótkie powiadomienie dziennie o Twoim queście. Niezależne od przypomnień o zadaniach powyżej.")
        }
        .onAppear {
            time = Calendar.current.date(
                bySettingHour: hour,
                minute: minute,
                second: 0,
                of: Date()
            ) ?? Date()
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
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Test")
        } footer: {
            Text("Ustaw, wróć do Ustawień i wyjdź z aplikacji na ekran główny. Banner pojawi się po 5 sekundach.")
        }
        #endif
    }

    private func apply(enabled: Bool) async {
        guard enabled else {
            manager.cancelDailyReminder()
            return
        }
        let granted = await manager.requestPermission()
        if granted {
            manager.scheduleDailyReminder(hour: hour, minute: minute)
        } else {
            self.enabled = false
        }
    }
}
