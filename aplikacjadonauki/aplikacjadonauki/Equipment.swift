import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: Ekwipunek
enum EquipSlot: String, Codable, CaseIterable, Identifiable, Sendable {
    case weapon, armor, trinket
    var id: String { rawValue }

    var title: String {
        switch self {
        case .weapon:  return "Broń"
        case .armor:   return "Pancerz"
        case .trinket: return "Amulet"
        }
    }

    var icon: String {
        switch self {
        case .weapon:  return "🗡️"
        case .armor:   return "🛡️"
        case .trinket: return "📿"
        }
    }
}

enum EquipRarity: Int, Codable, CaseIterable, Sendable {
    case common = 0, rare, epic, legendary

    var title: String {
        switch self {
        case .common:    return "Zwykły"
        case .rare:      return "Rzadki"
        case .epic:      return "Epicki"
        case .legendary: return "Legendarny"
        }
    }

    var color: Color {
        switch self {
        case .common:    return .gray
        case .rare:      return .blue
        case .epic:      return .purple
        case .legendary: return .orange
        }
    }

    var bonusPercent: Int { [3, 6, 10, 15][rawValue] }
    var sellValue: Int { [10, 25, 60, 150][rawValue] }
}

enum EquipBonus: String, Codable, Sendable {
    case xp, gold
    var title: String { self == .xp ? "XP" : "Gold" }
}

struct EquipmentItem: Codable, Identifiable, Equatable, Sendable {
    var id: String = UUID().uuidString
    var name: String
    var icon: String
    var slot: EquipSlot
    var rarity: EquipRarity
    var bonus: EquipBonus
    var classAffinity: PlayerClass?
    var upgradeLevel: Int? = nil

    var level: Int { upgradeLevel ?? 0 }

    func percent(for cls: PlayerClass) -> Int {
        let base = Double(rarity.bonusPercent) * (classAffinity == cls ? 1.5 : 1.0)
        return Int((base * (1.0 + 0.2 * Double(level))).rounded())
    }

    func bonusText(for cls: PlayerClass) -> String {
        "+\(percent(for: cls))% \(bonus.title)"
    }
}

enum DropSource {
    case chestWooden, chestSilver, chestGolden, boss, hardQuest, pomodoro, heroMission
}

enum EquipmentCatalog {
    struct Template {
        let name: String
        let icon: String
        let slot: EquipSlot
        let bonus: EquipBonus
        let cls: PlayerClass?
    }

    static let all: [Template] = [
        Template(name: "Miotła Bojowa", icon: "🧹", slot: .weapon, bonus: .xp, cls: .warrior),
        Template(name: "Kostur z Mopem", icon: "🪄", slot: .weapon, bonus: .xp, cls: .mage),
        Template(name: "Sztylet do Skrobania", icon: "🗡️", slot: .weapon, bonus: .gold, cls: .rogue),
        Template(name: "Buława z Płynem do Szyb", icon: "🔨", slot: .weapon, bonus: .xp, cls: .cleric),
        Template(name: "Łuk z Gąbki", icon: "🏹", slot: .weapon, bonus: .gold, cls: .ranger),
        Template(name: "Pogromca Kurzu", icon: "🪶", slot: .weapon, bonus: .xp, cls: nil),
        Template(name: "Zbroja z Gąbek", icon: "🛡️", slot: .armor, bonus: .xp, cls: .warrior),
        Template(name: "Szata Pralni Magów", icon: "🥼", slot: .armor, bonus: .xp, cls: .mage),
        Template(name: "Płaszcz Cichego Zmywaka", icon: "🧥", slot: .armor, bonus: .gold, cls: .rogue),
        Template(name: "Habit Czystego Sumienia", icon: "👘", slot: .armor, bonus: .xp, cls: .cleric),
        Template(name: "Kurtka Leśnego Sprzątacza", icon: "🧥", slot: .armor, bonus: .gold, cls: .ranger),
        Template(name: "Fartuch Domowego Bohatera", icon: "👕", slot: .armor, bonus: .gold, cls: nil),
        Template(name: "Amulet Świeżości", icon: "🧿", slot: .trinket, bonus: .xp, cls: nil),
        Template(name: "Pierścień Lśniących Okien", icon: "💍", slot: .trinket, bonus: .gold, cls: nil),
        Template(name: "Zegar Pomodoro", icon: "⏳", slot: .trinket, bonus: .xp, cls: nil),
        Template(name: "Talizman Pustego Kosza", icon: "🍀", slot: .trinket, bonus: .gold, cls: nil),
        Template(name: "Medalion Wytrwałości", icon: "🏅", slot: .trinket, bonus: .xp, cls: nil),
    ]
}

final class EquipmentStore: ObservableObject {
    static let shared = EquipmentStore()

    struct Saved: Codable {
        var owned: [EquipmentItem]
        var equipped: [String: String]
    }

    @Published var owned: [EquipmentItem] = [] { didSet { save() } }
    @Published var equipped: [String: String] = [:] { didSet { save() } }

    let key = "equipment.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            owned = saved.owned
            equipped = saved.equipped
        }
    }

    func save() {
        if let data = try? JSONEncoder().encode(Saved(owned: owned, equipped: equipped)) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func exportJSON() -> String? {
        guard let data = try? JSONEncoder().encode(Saved(owned: owned, equipped: equipped)) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func importJSON(_ json: String) {
        guard let data = json.data(using: .utf8),
              let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        owned = saved.owned
        equipped = saved.equipped
    }

    func equippedItem(_ slot: EquipSlot) -> EquipmentItem? {
        guard let id = equipped[slot.rawValue] else { return nil }
        return owned.first(where: { $0.id == id })
    }

    func bonuses(for cls: PlayerClass) -> (xp: Double, gold: Double) {
        var xp = 0.0
        var gold = 0.0
        for slot in EquipSlot.allCases {
            guard let item = equippedItem(slot) else { continue }
            let value = Double(item.percent(for: cls)) / 100
            if item.bonus == .xp { xp += value } else { gold += value }
        }
        return (xp, gold)
    }

    func equip(_ item: EquipmentItem, vm: AppViewModel) {
        equipped[item.slot.rawValue] = item.id
        vm.saveToCloud()
        vm.refreshAchievements()
    }

    func unequip(_ slot: EquipSlot, vm: AppViewModel) {
        equipped[slot.rawValue] = nil
        vm.saveToCloud()
    }

    func sell(_ item: EquipmentItem, vm: AppViewModel) {
        if equipped[item.slot.rawValue] == item.id { equipped[item.slot.rawValue] = nil }
        owned.removeAll { $0.id == item.id }
        vm.gold += item.rarity.sellValue
        vm.saveToCloud()
    }

    static func rollRarity(_ source: DropSource) -> EquipRarity {
        let r = Int.random(in: 1...100)
        switch source {
        case .chestWooden:  return r <= 85 ? .common : .rare
        case .chestSilver:  return r <= 50 ? .common : (r <= 90 ? .rare : .epic)
        case .chestGolden:  return r <= 45 ? .rare : (r <= 90 ? .epic : .legendary)
        case .boss:         return r <= 55 ? .epic : .legendary
        case .hardQuest:    return r <= 75 ? .common : .rare
        case .pomodoro:     return r <= 70 ? .rare : .epic
        case .heroMission:  return r <= 65 ? .common : (r <= 95 ? .rare : .epic)
        }
    }

    @discardableResult
    func rollItem(source: DropSource, vm: AppViewModel, chance: Double) -> EquipmentItem? {
        guard vm.canAddEquipmentItem else {
            GameStore.shared.showToast("Plecak pełny (\(vm.equipmentSlotsLimit) slotów). Więcej miejsc w pełnej wersji.")
            return nil
        }
        guard Double.random(in: 0...1) <= chance else { return nil }
        let cls = vm.profile.playerClass
        let preferred = EquipmentCatalog.all.filter { $0.cls == cls }
        let pool = (Bool.random() && !preferred.isEmpty) ? preferred : EquipmentCatalog.all
        guard let t = pool.randomElement() else { return nil }
        let item = EquipmentItem(name: t.name, icon: t.icon, slot: t.slot, rarity: rollRarityWithPity(source),
                                 bonus: t.bonus, classAffinity: t.cls)
        owned.append(item)
        vm.saveToCloud()
        return item
    }

    func questDrop(task: CleaningTask, vm: AppViewModel) {
        let chance: Double
        switch task.difficulty {
        case .easy:   chance = 0.01
        case .medium: chance = 0.04
        case .hard:   chance = 0.10
        }
        if let item = rollItem(source: .hardQuest, vm: vm, chance: chance) {
            GameStore.shared.showToast("Znalezisko: \(item.icon) \(item.name) (\(item.rarity.title))")
        }
    }
}

struct EquipmentView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = EquipmentStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showPaywall = false

    private var cls: PlayerClass { vm.profile.playerClass }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    if !PurchaseManager.shared.isFullUnlocked { lockedCard }
                    VStack(spacing: 10) {
                        ForEach(EquipSlot.allCases) { slot in slotRow(slot) }
                    }
                    slotsCard
                    EquipmentCleanupCard(vm: vm, store: store)
                    backpack
                }
                .padding()
            }
            .background(KenneyBackground(accent: .orange))
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .navigationTitle("Ekwipunek")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private var slotsCard: some View {
        let used = vm.profile.inventory.count
        let limit = vm.inventorySlotsLimit
        let isFull = !vm.canAddInventoryItem
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: isFull ? "exclamationmark.triangle.fill" : "bag.badge.plus")
                Text(limit == Int.max ? "Sloty: \(used) / bez limitu" : "Sloty: \(used) / \(limit)")
                    .font(.subheadline.weight(.bold))
                Spacer()
            }
            if isFull {
                Text("Ekwipunek pełny. Nowe przedmioty nie zmieszczą się.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                KenneyPrimaryButton(title: "Odblokuj pełną wersję", color: .blue) {
                    showPaywall = true
                }
            }
        }
        .kenneyCard(accent: .orange, padding: 12)
    }

    private var summaryCard: some View {
        let b = store.bonuses(for: cls)
        return HStack(spacing: 16) {
            Image(systemName: "bag").font(.largeTitle)
            VStack(alignment: .leading, spacing: 2) {
                Text("Bonusy z ekwipunku").font(.headline)
                Text("+\(Int((b.xp * 100).rounded()))% XP · +\(Int((b.gold * 100).rounded()))% Gold")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Przedmioty pasujące do klasy \(cls.rawValue) mają o 50% większy bonus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .kenneyCard(accent: .orange, padding: 14)
    }

    private func slotRow(_ slot: EquipSlot) -> some View {
        let item = store.equippedItem(slot)
        return HStack(spacing: 12) {
            Text(item?.icon ?? slot.icon)
                .font(.title2)
                .frame(width: 46, height: 46)
                .background {
                Image("kenneyButtonSquare")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 46, height: 46)
                    .opacity(0.90)
                    .colorMultiply(item?.rarity.color ?? .gray)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title).font(.caption).foregroundStyle(.secondary)
                if let item {
                    Text(item.name).font(.subheadline.weight(.bold))
                    HStack(spacing: 6) {
                        KenneyStatusBadge(text: item.rarity.title.uppercased(), color: item.rarity.color)
                        Text(item.bonusText(for: cls))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                } else {
                    Text("Puste").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if item != nil {
                KenneyPrimaryButton(title: "Zdejmij", color: .blue, compact: true) {
                    store.unequip(slot, vm: vm)
                }
            }
        }
        .kenneyCard(accent: .orange, padding: 10)
    }

    private var backpack: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Plecak (\(store.owned.count)/\(vm.equipmentSlotsLimit == Int.max ? "∞" : "\(vm.equipmentSlotsLimit)"))").font(.headline)
            if store.owned.isEmpty {
                VStack(spacing: 10) {
                    Image("kenneyCross")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 38, height: 38)
                    Text("Pusto. Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
            ForEach(store.owned.sorted { $0.rarity.rawValue > $1.rarity.rawValue }) { item in
                HStack(spacing: 12) {
                    Text(item.icon)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background {
                        Image("kenneyButtonSquare")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40, height: 40)
                            .opacity(0.90)
                            .colorMultiply(item.rarity.color)
                    }
                        .overlay(LegendaryGlow(active: item.rarity == .legendary))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name + (item.level > 0 ? " +\(item.level)" : "")).font(.subheadline.weight(.semibold))
                        KenneyStatusBadge(text: item.rarity.title.uppercased(), color: item.rarity.color)
                        Text("\(item.slot.title) · \(item.bonusText(for: cls))" + (item.classAffinity == cls ? " ⭐" : ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    let isOn = store.equipped[item.slot.rawValue] == item.id
                    HStack(spacing: 8) {
                        KenneyPrimaryButton(title: isOn ? "Założone" : "Załóż",
                                            color: isOn ? .blue : .green,
                                            compact: true) {
                            store.equip(item, vm: vm)
                        }
                        .disabled(isOn)
                        Menu {
                            if let cost = store.upgradeCost(item) {
                                Button {
                                    store.upgrade(item, vm: vm)
                                } label: {
                                    Label("Ulepsz za \(cost) złota", systemImage: "arrow.up.circle")
                                }
                                .disabled(vm.gold < cost)
                            }
                            Button(role: .destructive) {
                                store.sell(item, vm: vm)
                            } label: {
                                Label("Sprzedaj za \(item.rarity.sellValue) złota", systemImage: "banknote")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                                .frame(width: 44, height: 44)
                        }
                    }
                }
                .kenneyCard(accent: .orange, padding: 10)
            }
        }
    }

    private var lockedCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Większy plecak i ulepszanie", systemImage: "lock.fill")
                .font(.headline)
            Text("Darmowo mieszczą się \(AppViewModel.freeEquipmentSlots) przedmioty. W pełnej wersji plecak jest bez limitu, a przedmioty ulepszysz do +5.")
                .font(.caption)
                .foregroundStyle(.secondary)
            KenneyPrimaryButton(title: "Odblokuj pełną wersję", color: .blue) {
                showPaywall = true
            }
        }
        .kenneyCard(accent: .orange, padding: 14)
    }

}

// MARK: - Porządki w ekwipunku (złomowanie i łączenie duplikatów)
extension EquipmentStore {
    struct DupKey: Hashable {
        let name: String
        let rarity: Int
    }

    func scrapCandidates() -> Set<String> {
        let equippedIDs = Set(equipped.values)
        var result = Set<String>()
        let groups = Dictionary(grouping: owned) { DupKey(name: $0.name, rarity: $0.rarity.rawValue) }
        for (_, items) in groups where items.count > 1 {
            let keep = items.first(where: { equippedIDs.contains($0.id) }) ?? items[0]
            for it in items where it.id != keep.id && !equippedIDs.contains(it.id) {
                result.insert(it.id)
            }
        }
        return result
    }

    func scrapPreview() -> (count: Int, gold: Int) {
        let ids = scrapCandidates()
        let items = owned.filter { ids.contains($0.id) }
        return (items.count, items.reduce(0) { $0 + $1.rarity.sellValue })
    }

    @discardableResult
    func scrapDuplicates(vm: AppViewModel) -> (count: Int, gold: Int) {
        let ids = scrapCandidates()
        guard !ids.isEmpty else { return (0, 0) }
        let items = owned.filter { ids.contains($0.id) }
        let gold = items.reduce(0) { $0 + $1.rarity.sellValue }
        owned.removeAll { ids.contains($0.id) }
        vm.gold += gold
        vm.saveToCloud()
        return (items.count, gold)
    }

    func mergeGroups() -> [[EquipmentItem]] {
        let groups = Dictionary(grouping: owned) { DupKey(name: $0.name, rarity: $0.rarity.rawValue) }
        return groups.values.filter { $0.count >= 3 && $0[0].rarity != .legendary }
    }

    func mergeCount() -> Int {
        mergeGroups().reduce(0) { $0 + $1.count / 3 }
    }

    @discardableResult
    func mergeDuplicates(vm: AppViewModel) -> [EquipmentItem] {
        var created: [EquipmentItem] = []
        let equippedIDs = Set(equipped.values)
        for group in mergeGroups() {
            var pool = group.sorted { !equippedIDs.contains($0.id) && equippedIDs.contains($1.id) }
            while pool.count >= 3 {
                let used = Array(pool.prefix(3))
                pool.removeFirst(3)
                guard let next = EquipRarity(rawValue: used[0].rarity.rawValue + 1) else { break }
                var upgraded = used[0]
                upgraded.id = UUID().uuidString
                upgraded.rarity = next
                upgraded.upgradeLevel = nil
                let usedIDs = Set(used.map { $0.id })
                let wasEquipped = used.contains { equippedIDs.contains($0.id) }
                owned.removeAll { usedIDs.contains($0.id) }
                owned.append(upgraded)
                if wasEquipped { equipped[upgraded.slot.rawValue] = upgraded.id }
                created.append(upgraded)
            }
        }
        if !created.isEmpty {
            vm.saveToCloud()
            vm.refreshAchievements()
        }
        return created
    }
}

struct EquipmentCleanupCard: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject var store: EquipmentStore

    var body: some View {
        let scrap = store.scrapPreview()
        let merges = store.mergeCount()
        if scrap.count > 0 || merges > 0 {
            VStack(alignment: .leading, spacing: 10) {
                Text("Porządki w plecaku")
                    .font(.headline)

                if merges > 0 {
                    Button {
                        let made = store.mergeDuplicates(vm: vm)
                        guard !made.isEmpty else { return }
                        HapticManager.notification(true)
                        let names = made.map { "\($0.icon) \($0.name) (\($0.rarity.title))" }.joined(separator: ", ")
                        GameStore.shared.showToast("⬆️ Połączono: \(names)")
                    } label: {
                        Label("Połącz 3 w 1 → wyższa rzadkość (×\(merges))", systemImage: "arrow.up.circle.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .equipActionLabel("kenneyButtonBlue")
                    }
                    .buttonStyle(KenneyPressStyle())
                }

                if scrap.count > 0 {
                    Button {
                        let r = store.scrapDuplicates(vm: vm)
                        guard r.count > 0 else { return }
                        HapticManager.impact(.medium)
                        GameStore.shared.showToast("Złomowano \(r.count) duplikatów: +\(r.gold) złota")
                    } label: {
                        Label("Złomuj duplikaty (\(scrap.count)) · +\(scrap.gold) złota", systemImage: "arrow.3.trianglepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .equipActionLabel("kenneyButtonGreen")
                    }
                    .buttonStyle(KenneyPressStyle())
                }

                Text("Zostaje po jednym egzemplarzu każdego przedmiotu, założone nie są ruszane. Najpierw łącz, potem złomuj.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .kenneyCard(accent: .orange, padding: 14)
        }
    }
}


// MARK: - Ulepszanie przedmiotow, pity, poswiata legendarnych
extension EquipmentStore {
    static let maxUpgrade = 5
    static let legendaryPityLimit = 20

    func upgradeCost(_ item: EquipmentItem) -> Int? {
        guard PurchaseManager.shared.isFullUnlocked else { return nil }
        guard item.level < Self.maxUpgrade else { return nil }
        let base = [100, 250, 500, 900, 1500][item.level]
        let mult = [0.5, 1.0, 1.5, 2.0][item.rarity.rawValue]
        return Int((Double(base) * mult).rounded())
    }

    func upgrade(_ item: EquipmentItem, vm: AppViewModel) {
        guard let cost = upgradeCost(item), vm.gold >= cost,
              let idx = owned.firstIndex(where: { $0.id == item.id }) else { return }
        vm.gold -= cost
        owned[idx].upgradeLevel = item.level + 1
        vm.saveToCloud()
        vm.refreshAchievements()
        GameStore.shared.showToast("⬆️ \(item.icon) \(item.name) +\(item.level + 1)")
    }

    func rollRarityWithPity(_ source: DropSource) -> EquipRarity {
        var rarity = Self.rollRarity(source)
        guard source == .chestGolden else { return rarity }
        let d = UserDefaults.standard
        let k = "equipment.pity.legendary"
        let streak = d.integer(forKey: k) + 1
        if streak >= Self.legendaryPityLimit { rarity = .legendary }
        d.set(rarity == .legendary ? 0 : streak, forKey: k)
        return rarity
    }
}

struct LegendaryGlow: View {
    let active: Bool
    @State private var pulse = false

    var body: some View {
        if active {
            Circle()
                .strokeBorder(Color.orange, lineWidth: 2)
                .opacity(pulse ? 0.25 : 0.9)
                .scaleEffect(pulse ? 1.12 : 1.0)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true }
                }
        }
    }
}

// MARK: - Etykieta akcji Kenney
private extension View {
    func equipActionLabel(_ imageName: String) -> some View {
        self
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                Image(imageName)
                    .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
            }
            .clipShape(Capsule())
    }
}
