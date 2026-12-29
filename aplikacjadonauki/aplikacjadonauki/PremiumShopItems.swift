import Foundation
import SwiftUI
import Combine

enum PremiumShopIDs {
    static let dragonEgg = UUID(uuidString: "B0000001-0000-0000-0000-000000000001")!
    static let goldenArmor = UUID(uuidString: "B0000001-0000-0000-0000-000000000002")!
    static let crystalOrb = UUID(uuidString: "B0000001-0000-0000-0000-000000000003")!
    static let heroCape = UUID(uuidString: "B0000001-0000-0000-0000-000000000004")!

    static let all: Set<UUID> = [dragonEgg, goldenArmor, crystalOrb, heroCape]
}

extension ShopItem {
    var isPremiumOnly: Bool { PremiumShopIDs.all.contains(id) }

    static let premiumDefaults: [ShopItem] = [
        ShopItem(id: PremiumShopIDs.dragonEgg, title: "Smocze jajo", icon: "flame.fill", cost: 500,
                 category: .pet, description: "Wykluwa się w smoka, który daje największy bonus XP"),
        ShopItem(id: PremiumShopIDs.goldenArmor, title: "Złota zbroja", icon: "shield.fill", cost: 650,
                 category: .item, description: "Zmniejsza kary HP o połowę"),
        ShopItem(id: PremiumShopIDs.crystalOrb, title: "Kryształowa kula", icon: "sparkles", cost: 700,
                 category: .skill, description: "Każde ukończone zadanie daje o 10% więcej złota"),
        ShopItem(id: PremiumShopIDs.heroCape, title: "Peleryna bohatera", icon: "wind", cost: 800,
                 category: .avatar, description: "Unikatowa peleryna widoczna na awatarze i w profilu"),
    ]
}

@MainActor
final class HeroCapeState: ObservableObject {
    static let shared = HeroCapeState()
    @Published private(set) var owned = false

    func sync(_ items: [ShopItem]) {
        let value = items.contains { $0.id == PremiumShopIDs.heroCape && $0.isPurchased }
        if value != owned { owned = value }
    }
}
