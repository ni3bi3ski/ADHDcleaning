import Foundation

@MainActor
@Observable
final class AccessGate {
    static let shared = AccessGate()

    var canUsePremiumFeatures: Bool {
        #if DEBUG
        return true
        #else
        return PurchaseManager.shared.isFullUnlocked || TrialManager.shared.isTrialActive
        #endif
    }

    var needsPaywall: Bool {
        !canUsePremiumFeatures
    }
}
