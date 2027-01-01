import SwiftUI

struct NotificationSettingsSection: View {
    @ObservedObject private var manager = NotificationManager.shared

    @AppStorage("notify.daily.enabled") private var enabled = false
    @AppStorage("notify.daily.hour") private var hour = 9
    @AppStorage("notify.daily.minute") private var minute = 0

    @State private var time = Date()
    @State private var permissionDenied = false

    private let identifier = "daily.quest.custom"

    var body: some View {
        Section {
            Toggle("Codzienne przypomnienie o queście", isOn: $enabled)
                .onChange(of: enabled) { _, newValue in
                    Task { await apply(enabled: newValue) }
                }

            if enabled {
                DatePicker("Godzina", selection: $time, displayedComponents: .hourAndMinute)
                    .onChange(of: time) { _, newValue in
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        hour = comps.hour ?? 9
                        minute = comps.minute ?? 0
                        schedule()
                    }
            }

            if permissionDenied {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Powiadomienia są zablokowane", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("Włącz je w Ustawieniach iOS → FocusMaster → Powiadomienia. Bez tego przypomnienie nie dotrze.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Otwórz ustawienia iOS") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.caption.weight(.semibold))
                }
            }
        } header: {
            Text("Codzienne przypomnienie")
        } footer: {
            Text("Jedno krótkie powiadomienie dziennie o Twoim queście. Niezależne od przypomnień ustawionych przy zadaniach.")
        }
        .onAppear {
            time = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        }
        .task {
            await manager.refreshStatus()
            await manager.refreshPending()
            reconcilePermissionState()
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

    private func apply(enabled: Bool) async {
        guard enabled else {
            cancel()
            permissionDenied = false
            return
        }
        let granted = await manager.requestPermission()
        permissionDenied = !granted
        if granted {
            schedule()
        } else {
            self.enabled = false
            cancel()
        }
    }

    private func reconcilePermissionState() {
        guard enabled else { return }
        if !manager.authorized {
            enabled = false
            permissionDenied = true
            cancel()
        }
    }

    private func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Twój quest na dziś"
        content.body = "Jedno małe zadanie wystarczy. Otwórz FocusMaster i zacznij od dwóch minut."
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        center.add(UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        )) { _ in

        }

        Task { await manager.refreshPending() }
    }

    private func cancel() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier])
        Task { await manager.refreshPending() }
    }
}

// MARK: - Dźwięk i haptyka

struct SoundSettingsSection: View {
    @ObservedObject private var game = GameStore.shared
    @State private var haptics = HapticManager.enabled

    var body: some View {
        Section {
            Toggle(isOn: $game.sfxOn) {
                Label("Efekty dźwiękowe", systemImage: "speaker.wave.2.fill")
            }
            .onChange(of: game.sfxOn) { _, on in
                if on { SoundManager.shared.playCoin() }
            }

            Toggle(isOn: $game.musicOn) {
                Label("Muzyka w tle", systemImage: "music.note")
            }

            Toggle(isOn: $haptics) {
                Label("Wibracje", systemImage: "iphone.radiowaves.left.and.right")
            }
            .onChange(of: haptics) { _, on in
                HapticManager.enabled = on
                if on { HapticManager.impact(.light) }
            }
        } header: {
            Text("Dźwięk i dotyk")
        } footer: {
            Text("Wibracje działają tylko na iPhonie. Muzyka gra cicho w tle i zatrzymuje się, gdy aplikacja schodzi z ekranu.")
        }
    }
}
