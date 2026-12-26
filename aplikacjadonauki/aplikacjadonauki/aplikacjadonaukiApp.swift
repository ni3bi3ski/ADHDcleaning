import SwiftUI

@main
struct aplikacjadonaukiApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .task { PremiumStore.shared.start() }
        }
    }
}
