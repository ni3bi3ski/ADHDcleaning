import Foundation
import Combine
import SwiftUI

class SettingsStore: ObservableObject {
    @Published var accentColorName: String {
        didSet { UserDefaults.standard.set(accentColorName, forKey: "accentColorName") }
    }
    private var cancellables = Set<AnyCancellable>()

    init() {
        accentColorName = UserDefaults.standard.string(forKey: "accentColorName") ?? "Niebieski"
        GameStore.shared.$theme
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    func colorFor(_ name: String) -> Color {
        FocusAccent.color(for: name)
    }
}
