import Foundation

@MainActor
@Observable
final class AccessGate {
    static let shared = AccessGate()

    var canUsePremiumFeatures: Bool {
        #if DEBUG
        return true
        #else
        return PremiumStore.shared.isPremium
        #endif
    }

    var needsPaywall: Bool {
        !canUsePremiumFeatures
    }
}
