import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Game systems: nagrody, skrzynie, motyw fantasy, samouczek

private func gc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

enum GameTheme: String, CaseIterable, Identifiable {
    case classic, fantasy
    var id: String { rawValue }
    var title: String { self == .classic ? "Klasyczny" : "Fantasy 🏰" }
}

enum FantasyPalette {
    static let gold = Color(red: 0.93, green: 0.74, blue: 0.30)
}

enum ChestTier: String, CaseIterable, Identifiable {
    case wooden, silver, golden
    var id: String { rawValue }

    var title: String {
        switch self {
        case .wooden: return "Drewniana skrzynia"
        case .silver: return "Srebrna skrzynia"
        case .golden: return "Złota skrzynia"
        }
    }

    var tint: Color {
        switch self {
        case .wooden: return gc(0.62, 0.40, 0.20)
        case .silver: return gc(0.62, 0.66, 0.76)
        case .golden: return gc(0.95, 0.75, 0.20)
        }
    }

    var palette: [Character: Color] {
        switch self {
        case .wooden:
            return ["L": gc(0.62, 0.40, 0.20), "b": gc(0.50, 0.32, 0.16), "B": gc(0.30, 0.18, 0.08),
                    "g": gc(0.98, 0.82, 0.30), "k": gc(0.10, 0.07, 0.10), "y": gc(1.0, 0.92, 0.55)]
        case .silver:
            return ["L": gc(0.80, 0.82, 0.88), "b": gc(0.65, 0.68, 0.76), "B": gc(0.40, 0.42, 0.50),
                    "g": gc(0.98, 0.85, 0.40), "k": gc(0.10, 0.07, 0.10), "y": gc(0.85, 0.95, 1.0)]
        case .golden:
            return ["L": gc(0.98, 0.82, 0.30), "b": gc(0.90, 0.68, 0.15), "B": gc(0.55, 0.38, 0.05),
                    "g": gc(0.40, 0.70, 0.95), "k": gc(0.10, 0.07, 0.10), "y": gc(1.0, 0.97, 0.70)]
        }
    }
}

struct Loot {
    let emoji: String
    let title: String
    let detail: String
}

enum DailyReward {
    case gold(Int)
    case goldXP(Int, Int)
    case chest(ChestTier)

    var label: String {
        switch self {
        case .gold(let g):          return "\(g) 🪙"
        case .goldXP(let g, let x): return "\(g)🪙 \(x)XP"
        case .chest(let t):
            switch t {
            case .wooden: return "Skrzynia"
            case .silver: return "Srebrna"
            case .golden: return "Złota"
            }
        }
    }
}

// MARK: GameStore
final class GameStore: ObservableObject {
    static let shared = GameStore()

    @Published var theme: GameTheme { didSet { UserDefaults.standard.set(theme.rawValue, forKey: "game.theme") } }
    @Published var sfxOn: Bool { didSet { UserDefaults.standard.set(sfxOn, forKey: "game.sfx") } }
    @Published var musicOn: Bool {
        didSet {
            UserDefaults.standard.set(musicOn, forKey: "game.music")
            GameAudio.shared.musicSettingChanged()
        }
    }
    @Published var tutorialDone: Bool { didSet { UserDefaults.standard.set(tutorialDone, forKey: "game.tutorialDone") } }
    @Published var welcomeChestGiven: Bool { didSet { UserDefaults.standard.set(welcomeChestGiven, forKey: "game.welcomeChest") } }
    @Published var chests: [String: Int] { didSet { UserDefaults.standard.set(chests, forKey: "game.chests") } }
    @Published var claimedCount: Int { didSet { UserDefaults.standard.set(claimedCount, forKey: "game.claimedCount") } }
    @Published var lastClaim: String { didSet { UserDefaults.standard.set(lastClaim, forKey: "game.lastClaim") } }

    @Published var missionState: MissionState? = nil
    @Published var boss: BossState? = nil
    @Published var bossHitTick = 0
    var missionsLoaded = false
    var bossLoaded = false
    var focusStart: Date? = nil
    @Published var showRewards = false
    @Published var showTutorial = false
    @Published var toast: String? = nil

    static let dailyCalendar: [DailyReward] = [
        .gold(20), .gold(30), .chest(.wooden), .goldXP(40, 30), .chest(.silver), .gold(80), .chest(.golden),
    ]

    init() {
        let d = UserDefaults.standard
        theme = GameTheme(rawValue: d.string(forKey: "game.theme") ?? "") ?? .classic
        sfxOn = d.object(forKey: "game.sfx") as? Bool ?? true
        musicOn = d.object(forKey: "game.music") as? Bool ?? false
        tutorialDone = d.bool(forKey: "game.tutorialDone")
        welcomeChestGiven = d.bool(forKey: "game.welcomeChest")
        chests = d.dictionary(forKey: "game.chests") as? [String: Int] ?? [:]
        claimedCount = d.integer(forKey: "game.claimedCount")
        lastClaim = d.string(forKey: "game.lastClaim") ?? ""
    }

    // MARK: Daty
    static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    var todayString: String { Self.dayString(Date()) }
    var yesterdayString: String {
        Self.dayString(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
    }

    var canClaimToday: Bool { lastClaim != todayString }

    var effectiveClaimed: Int {
        if lastClaim == todayString { return claimedCount }
        if lastClaim == yesterdayString { return claimedCount >= 7 ? 0 : claimedCount }
        return 0
    }

    // MARK: Skrzynie
    func chestCount(_ tier: ChestTier) -> Int { chests[tier.rawValue] ?? 0 }
    var totalChests: Int { ChestTier.allCases.reduce(0) { $0 + chestCount($1) } }

    func addChest(_ tier: ChestTier, count: Int = 1) {
        chests[tier.rawValue, default: 0] += count
    }

    private var toastID = UUID()

    func showToast(_ text: String) {
        let id = UUID()
        toastID = id
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            guard let self, self.toastID == id else { return }
            self.toast = nil
        }
    }

    // MARK: Nagroda dzienna
    func claimDaily(vm: AppViewModel) -> DailyReward? {
        guard canClaimToday else { return nil }
        let idx = min(effectiveClaimed, Self.dailyCalendar.count - 1)
        let reward = Self.dailyCalendar[idx]
        switch reward {
        case .gold(let g):
            vm.gold += g
        case .goldXP(let g, let x):
            vm.gold += g
            Self.addXP(vm, x)
        case .chest(let tier):
            addChest(tier)
        }
        claimedCount = idx + 1
        lastClaim = todayString
        return reward
    }

    // MARK: Otwieranie skrzyń
    func openChest(_ tier: ChestTier, vm: AppViewModel) -> Loot? {
        guard chestCount(tier) > 0 else { return nil }
        chests[tier.rawValue, default: 0] -= 1
        return Self.roll(tier, vm: vm)
    }

    static func addXP(_ vm: AppViewModel, _ amount: Int) {
        let oldLevel = vm.level
        vm.experience += amount
        let newLevel = vm.level
        if newLevel > oldLevel {
            vm.levelUpValue = newLevel
            vm.profile.pointsToAllocate += (newLevel - oldLevel)
            withAnimation { vm.showLevelUpBanner = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                withAnimation { vm.showLevelUpBanner = false }
            }
        }
    }

    static func roll(_ tier: ChestTier, vm: AppViewModel) -> Loot {
        let dropSource: DropSource = tier == .wooden ? .chestWooden : (tier == .silver ? .chestSilver : .chestGolden)
        let dropChance: Double = tier == .wooden ? 0.10 : (tier == .silver ? 0.22 : 0.40)
        if let item = EquipmentStore.shared.rollItem(source: dropSource, vm: vm, chance: dropChance) {
            return Loot(emoji: item.icon, title: item.name,
                        detail: "\(item.rarity.title) · \(item.bonusText(for: vm.profile.playerClass)). Załóż w Ekwipunku!")
        }
        let r = Int.random(in: 1...100)
        let goldCut: Int, xpCut: Int, hpCut: Int
        let goldRange: ClosedRange<Int>, xpRange: ClosedRange<Int>
        switch tier {
        case .wooden: goldCut = 60; xpCut = 85; hpCut = 95; goldRange = 20...50;   xpRange = 15...30
        case .silver: goldCut = 45; xpCut = 75; hpCut = 85; goldRange = 50...120;  xpRange = 40...80
        case .golden: goldCut = 35; xpCut = 65; hpCut = 70; goldRange = 120...250; xpRange = 100...180
        }

        if r <= goldCut {
            let g = Int.random(in: goldRange)
            vm.gold += g
            return Loot(emoji: "🪙", title: "+\(g) złota", detail: "Idealne na zakupy w sklepie!")
        }
        if r <= xpCut {
            let x = Int.random(in: xpRange)
            addXP(vm, x)
            return Loot(emoji: "⚡️", title: "+\(x) XP", detail: "Zastrzyk doświadczenia")
        }
        if r <= hpCut {
            let heal = 25
            vm.playerHP = min(100, vm.playerHP + heal)
            return Loot(emoji: "❤️", title: "+\(heal) HP", detail: "Eliksir życia")
        }
        let candidates = vm.shopItems.filter { $0.category == .avatar && !$0.isPurchased }
        if let pick = candidates.randomElement(),
           let idx = vm.shopItems.firstIndex(where: { $0.id == pick.id }) {
            vm.shopItems[idx].isPurchased = true
            let emoji = pick.icon == "scissors" ? "✂️" : (pick.icon == "person.fill" ? "🎨" : "👕")
            return Loot(emoji: emoji, title: pick.title, detail: "Nowy przedmiot awatara! Załóż go w szatni.")
        }
        let g = Int.random(in: goldRange) * 2
        vm.gold += g
        return Loot(emoji: "🪙", title: "+\(g) złota", detail: "Masz już wszystkie ubrania — bonus w złocie!")
    }
}
