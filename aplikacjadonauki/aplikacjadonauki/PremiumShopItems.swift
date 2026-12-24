import Foundation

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
        ShopItem(id: PremiumShopIDs.goldenArmor, title: "Zlota zbroja", icon: "shield.fill", cost: 650,
                 category: .item, description: "Najmocniejszy pancerz w grze, chroni HP przed karami"),
        ShopItem(id: PremiumShopIDs.crystalOrb, title: "Krysztalowa kula", icon: "sparkles", cost: 700,
                 category: .skill, description: "Podglad najlepszego zadania na dzis i dodatkowy gold"),
        ShopItem(id: PremiumShopIDs.heroCape, title: "Peleryna bohatera", icon: "wind", cost: 800,
                 category: .avatar, description: "Unikatowa peleryna widoczna na awatarze i w profilu"),
    ]
}
