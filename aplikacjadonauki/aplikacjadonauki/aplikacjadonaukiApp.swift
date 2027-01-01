import SwiftUI
import FirebaseCore
import FirebaseAuth
import Combine

@main
struct aplikacjadonaukiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        let d = UserDefaults.standard
        if !d.bool(forKey: "install.initialized") {
            d.set(true, forKey: "install.initialized")
            d.set(false, forKey: "auth.startSkipped")
            try? Auth.auth().signOut()
        }
        #if DEBUG
        try? Auth.auth().signOut()
        d.set(false, forKey: "auth.startSkipped")
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .task { PremiumStore.shared.start() }
                .task { await NotificationManager.shared.refreshStatus() }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    PomodoroEngine.shared.reconcile()
                    Task { await NotificationManager.shared.refreshStatus() }
                }
        }
    }
}

struct RootView: View {
    @ObservedObject private var auth = AuthManager.shared
    @AppStorage("auth.startSkipped") private var skipped = false

    var body: some View {
        ZStack {
            ContentView()
                .id(auth.email ?? "guest")

            if !skipped && auth.email == nil {
                StartLoginView {
                    withAnimation(.easeInOut(duration: 0.35)) { skipped = true }
                }
                .transition(.opacity)
                .zIndex(50)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: auth.email)
    }
}
