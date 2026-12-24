import SwiftUI
import FirebaseCore

@main
struct aplikacjadonaukiApp: App {
    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    PurchaseManager.shared.start()
                }
        }
    }
}
