import Foundation
import StoreKit

@MainActor
@Observable
final class PurchaseManager {
    static let shared = PurchaseManager()

    enum Plan: String, CaseIterable, Identifiable {
        case monthly = "pl.focusmaster.premium.monthly1"
        case yearly = "pl.focusmaster.premium.yearly1"
        case lifetime = "pl.focusmaster.premium.lifetime1"

        var id: String { rawValue }
    }

    private(set) var products: [Plan: Product] = [:]
    private(set) var isPremium = false
    private(set) var isLoading = false
    private(set) var lastError: String?

    var isFullUnlocked: Bool { isPremium }
    var fullUnlockProduct: Product? { products[.lifetime] }

    private var updatesTask: Task<Void, Never>?

    private init() {}

    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                await self.handle(update)
            }
        }
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await Product.products(for: Plan.allCases.map(\.rawValue))
            var mapped: [Plan: Product] = [:]
            for product in fetched {
                if let plan = Plan(rawValue: product.id) {
                    mapped[plan] = product
                }
            }
            products = mapped
        } catch {
            lastError = "Nie udało się pobrać produktów: \(error.localizedDescription)"
            print("[StoreKit] loadProducts error:", error)
        }
    }

    func price(for plan: Plan) -> String? {
        products[plan]?.displayPrice
    }

    func refreshEntitlements() async {
        var premium = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard transaction.revocationDate == nil else { continue }
            guard Plan(rawValue: transaction.productID) != nil else { continue }
            if let expiry = transaction.expirationDate, expiry < Date() { continue }
            premium = true
        }
        isPremium = premium
    }

    @discardableResult
    func purchase(_ plan: Plan) async -> Bool {
        if products[plan] == nil {
            await loadProducts()
        }
        guard let product = products[plan] else {
            lastError = lastError ?? "Produkt jest chwilowo niedostępny."
            return false
        }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    lastError = "Nie udało się zweryfikować zakupu."
                    return false
                }
                await transaction.finish()
                await refreshEntitlements()
                lastError = nil
                return true
            case .userCancelled:
                return false
            case .pending:
                lastError = "Zakup oczekuje na zatwierdzenie."
                return false
            @unknown default:
                return false
            }
        } catch {
            lastError = "Zakup nie powiódł się: \(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func purchaseFullUnlock() async -> Bool {
        await purchase(.lifetime)
    }

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPremium {
                lastError = "Nie znaleziono wcześniejszych zakupów."
            }
        } catch {
            lastError = "Przywracanie nie powiodło się: \(error.localizedDescription)"
        }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        await refreshEntitlements()
    }
}
