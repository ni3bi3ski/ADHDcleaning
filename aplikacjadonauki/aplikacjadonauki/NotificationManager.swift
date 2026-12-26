import Foundation
import UIKit
import Combine
import UserNotifications

@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var authorized = false
    @Published var pendingCount = 0

    private let center = UNUserNotificationCenter.current()
    private let reminderID = "daily.quest"

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        authorized = settings.authorizationStatus == .authorized
    }

    func refreshPending() async {
        let requests = await center.pendingNotificationRequests()
        pendingCount = requests.count
        for request in requests {
            print("PENDING:", request.identifier, request.trigger as Any)
        }
    }

    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(
                options: [.alert, .badge, .sound]
            )
            authorized = granted
            return granted
        } catch {
            return false
        }
    }

    func requestPermissionWhenReady() async {
        let key = "push.permissionAsked"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        UserDefaults.standard.set(true, forKey: key)
        _ = await requestPermission()
    }

    func cancelDailyReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [reminderID])
        Task { await refreshPending() }
    }

    #if DEBUG
    func sendTestNotification(seconds: TimeInterval = 5) async {
        guard await requestPermission() else {
            print("TEST: brak zgody na powiadomienia")
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Test powiadomienia"
        content.body = "Jeśli to widzisz, powiadomienia działają poprawnie."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, seconds),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "test.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            print("TEST: zaplanowano za \(seconds) s")
        } catch {
            print("TEST: błąd", error)
        }
        await refreshPending()
    }
    #endif
}
