import Foundation
import StoreKit

@MainActor
@Observable
final class PurchaseManager {
    static let shared = PurchaseManager()

    static let fullUnlockID = "pl.jarekzurawski.focusmaster.full"

    private(set) var fullUnlockProduct: Product?
    private(set) var isFullUnlocked = false
    private(set) var isLoading = false
    private(set) var lastError: String?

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
            let products = try await Product.products(for: [Self.fullUnlockID])
            fullUnlockProduct = products.first
        } catch {
            lastError = "Nie udało się pobrać produktów: \(error.localizedDescription)"
            print("[StoreKit] loadProducts error:", error)
        }
        print("[StoreKit] products:", fullUnlockProduct?.id ?? "BRAK")
    }

    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.fullUnlockID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        isFullUnlocked = unlocked
    }

    @discardableResult
    func purchaseFullUnlock() async -> Bool {
        if fullUnlockProduct == nil {
            await loadProducts()
        }
        guard let product = fullUnlockProduct else {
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
                isFullUnlocked = true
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

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isFullUnlocked {
                lastError = "Nie znaleziono wcześniejszych zakupów."
            }
        } catch {
            lastError = "Przywracanie nie powiodło się: \(error.localizedDescription)"
        }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        if transaction.productID == Self.fullUnlockID, transaction.revocationDate == nil {
            isFullUnlocked = true
        }
        await transaction.finish()
    }
}
