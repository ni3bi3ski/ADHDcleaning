import Foundation

@MainActor
@Observable
final class AccessGate {
    static let shared = AccessGate()

    var canUsePremiumFeatures: Bool {
        #if DEBUG
        return true
        #else
        return PurchaseManager.shared.isFullUnlocked || PremiumStore.trialActive()
        #endif
    }

    var needsPaywall: Bool {
        !canUsePremiumFeatures
    }
}
