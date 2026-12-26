import SwiftUI
import FirebaseCore
import Combine

@main
struct aplikacjadonaukiApp: App {
    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .task { PremiumStore.shared.start() }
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
