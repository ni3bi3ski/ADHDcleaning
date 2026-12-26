import SwiftUI
import FirebaseCore

@main
struct aplikacjadonaukiApp: App {
    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task { PremiumStore.shared.start() }
        }
    }
}
