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
        if GameStore.shared.theme == .fantasy { return FantasyPalette.gold }
        switch name.lowercased() {
        case "niebieski", "blue":         return .blue
        case "fioletowy", "purple":       return .purple
        case "różowy", "pink":            return .pink
        case "czerwony", "red":           return .red
        case "pomarańczowy", "orange":    return .orange
        case "żółty", "yellow":           return .yellow
        case "zielony", "green":          return .green
        case "miętowy", "mint":           return .mint
        case "turkusowy", "teal":         return .teal
        case "indygo", "indigo":          return .indigo
        default:                          return .blue
        }
    }
}
