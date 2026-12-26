import Foundation
import Combine
import SwiftUI
import StoreKit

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

// MARK: - Premium (StoreKit 2)

enum PremiumProduct: String, CaseIterable, Identifiable {
    case monthly  = "pl.focusmaster.premium.monthly"
    case yearly   = "pl.focusmaster.premium.yearly"
    case lifetime = "pl.focusmaster.premium.lifetime"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .monthly:  return "Miesięcznie"
        case .yearly:   return "Rocznie"
        case .lifetime: return "Dożywotnio"
        }
    }

    var subtitle: String {
        switch self {
        case .monthly:  return "Elastycznie, bez zobowiązań"
        case .yearly:   return "2 miesiące gratis"
        case .lifetime: return "Jedna płatność, na zawsze"
        }
    }

    var badge: String? {
        switch self {
        case .yearly:   return "Najpopularniejszy"
        case .lifetime: return "Najlepsza wartość"
        default:        return nil
        }
    }

    var isSubscription: Bool { self != .lifetime }
}

@MainActor
final class PremiumStore: ObservableObject {
    static let shared = PremiumStore()

    static let freeCustomTaskLimit = 10

    @Published private(set) var isPremium: Bool
    @Published private(set) var products: [Product] = []
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    private var updatesTask: Task<Void, Never>?
    private let cacheKey = "premium.unlocked"

    private init() {
        isPremium = UserDefaults.standard.bool(forKey: cacheKey)
    }

    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
        Task {
            await refreshEntitlements()
            await loadProducts()
        }
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let ids = PremiumProduct.allCases.map(\.rawValue)
            products = try await Product.products(for: ids)
                .sorted { lhs, rhs in
                    let order = PremiumProduct.allCases.map(\.rawValue)
                    return (order.firstIndex(of: lhs.id) ?? 0) < (order.firstIndex(of: rhs.id) ?? 0)
                }
            lastError = products.isEmpty ? "Nie udało się pobrać oferty. Sprawdź połączenie z internetem." : nil
        } catch {
            lastError = "Nie udało się pobrać oferty. Spróbuj ponownie później."
        }
    }

    func product(for kind: PremiumProduct) -> Product? {
        products.first { $0.id == kind.rawValue }
    }

    func purchase(_ kind: PremiumProduct) async {
        guard let product = product(for: kind) else {
            lastError = "Ten plan jest chwilowo niedostępny."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    HapticManager.success()
                    SoundManager.shared.playMagic()
                } else {
                    lastError = "Nie udało się zweryfikować zakupu."
                }
            case .userCancelled:
                break
            case .pending:
                lastError = "Zakup czeka na zatwierdzenie."
            @unknown default:
                break
            }
        } catch {
            lastError = "Zakup nie doszedł do skutku. Spróbuj ponownie."
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPremium { lastError = "Nie znaleziono aktywnego zakupu na tym koncie." }
        } catch {
            lastError = "Przywracanie zakupów nie powiodło się."
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.revocationDate == nil,
               PremiumProduct(rawValue: transaction.productID) != nil {
                active = true
            }
        }
        setPremium(active)
    }

    private func setPremium(_ value: Bool) {
        isPremium = value
        UserDefaults.standard.set(value, forKey: cacheKey)
    }

    // MARK: Limity

    func canAddCustomTask(currentCount: Int) -> Bool {
        isPremium || currentCount < Self.freeCustomTaskLimit
    }

    var remainingCustomTasks: Int? {
        isPremium ? nil : Self.freeCustomTaskLimit
    }
}
