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
        "+\(percent(for: cls))% \(L10n.name(bonus.title))"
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
            GameStore.shared.showToast(L10n.isEnglish ? "Backpack full (\(vm.equipmentSlotsLimit) slots). More space in the full version." : "Plecak pełny (\(vm.equipmentSlotsLimit) slotów). Więcej miejsc w pełnej wersji.")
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
            GameStore.shared.showToast(L10n.isEnglish ? "Found: \(item.icon) \(L10n.name(item.name)) (\(L10n.name(item.rarity.title)))" : "Znalezisko: \(item.icon) \(item.name) (\(item.rarity.title))")
        }
    }
}

struct EquipmentView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = EquipmentStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showPaywall = false
    @State private var filterSlot: EquipSlot? = nil
    @State private var onlyAffinity = false

    private var cls: PlayerClass { vm.profile.playerClass }

    private var backpackItems: [EquipmentItem] {
        var items = store.owned
        if let slot = filterSlot { items = items.filter { $0.slot == slot } }
        if onlyAffinity { items = items.filter { $0.classAffinity == cls } }
        return items.sorted { lhs, rhs in
            if lhs.rarity.rawValue != rhs.rarity.rawValue {
                return lhs.rarity.rawValue > rhs.rarity.rawValue
            }
            return lhs.name < rhs.name
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: FocusSpace.l) {
                    bonusCard
                    if !PremiumStore.shared.isPremium { lockedCard }
                    equippedSection
                    capacityCard
                    EquipmentCleanupCard(vm: vm, store: store)
                    backpackSection
                }
                .padding(.horizontal, FocusSpace.l)
                .padding(.vertical, FocusSpace.l)
            }
            .background(KenneyBackground(accent: .orange))
            .navigationTitle(L10n.name("Ekwipunek"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.name("Zamknij")) { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
        }
    }

    // MARK: - Bonusy

    private var bonusCard: some View {
        let b = store.bonuses(for: cls)
        let xp = Int((b.xp * 100).rounded())
        let gold = Int((b.gold * 100).rounded())

        return VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text(L10n.name("Bonusy z ekwipunku"))
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)

            HStack(spacing: FocusSpace.l) {
                bonusPill(icon: "star.fill", value: "+\(xp)%", label: "XP", tint: .purple)
                bonusPill(icon: "dollarsign.circle.fill", value: "+\(gold)%", label: "Gold", tint: .orange)
            }

            Text(L10n.isEnglish ? "Items for the \(L10n.name(cls.rawValue)) class give 50% more." : "Przedmioty dla klasy \(cls.rawValue) dają o 50% więcej.")
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
        }
        .padding(FocusSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L10n.isEnglish ? "Bonuses: plus \(xp) percent XP and plus \(gold) percent gold" : "Bonusy: plus \(xp) procent XP i plus \(gold) procent złota")
    }

    private func bonusPill(icon: String, value: String, label: String, tint: Color) -> some View {
        HStack(spacing: FocusSpace.s) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(FocusPalette.text)
                Text(label)
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, FocusSpace.s)
        .padding(.horizontal, FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(tint.opacity(0.10))
        }
    }

    // MARK: - Założone

    private var equippedSection: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Text(L10n.name("Założone"))
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)
                .padding(.horizontal, FocusSpace.xs)

            LazyVStack(spacing: FocusSpace.s) {
                ForEach(EquipSlot.allCases) { slot in
                    slotRow(slot)
                }
            }
        }
    }

    private func slotRow(_ slot: EquipSlot) -> some View {
        let item = store.equippedItem(slot)

        return HStack(spacing: FocusSpace.m) {
            Text(item?.icon ?? slot.icon)
                .font(.title2)
                .frame(width: 46, height: 46)
                .background {
                    Image("kenneyButtonSquare")
                        .resizable()
                        .scaledToFit()
                        .opacity(0.9)
                        .colorMultiply(item?.rarity.color ?? .gray)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.name(slot.title).uppercased())
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                if let item {
                    Text(L10n.name(item.name) + (item.level > 0 ? " +\(item.level)" : ""))
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(L10n.name(item.rarity.title))
                            .font(FocusType.metaStrong)
                            .foregroundStyle(item.rarity.color)
                        Text(item.bonusText(for: cls))
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                } else {
                    Text(L10n.name("Puste"))
                        .font(FocusType.body)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
            }

            Spacer(minLength: FocusSpace.s)

            if item != nil {
                Button(L10n.name("Zdejmij")) {
                    store.unequip(slot, vm: vm)
                    HapticManager.impact(.light)
                }
                .buttonStyle(FocusSecondaryButtonStyle())
            }
        }
        .padding(FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .strokeBorder((item?.rarity.color ?? FocusPalette.border).opacity(0.35), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item == nil
                            ? "\(L10n.name(slot.title)), \(L10n.name("puste"))"
                            : "\(L10n.name(slot.title)): \(L10n.name(item!.name)), \(item!.bonusText(for: cls))")
    }

    // MARK: - Miejsce

    private var capacityCard: some View {
        let used = store.owned.count
        let limit = vm.equipmentSlotsLimit
        let isFull = !vm.canAddEquipmentItem

        return HStack(spacing: FocusSpace.m) {
            Image(systemName: isFull ? "exclamationmark.triangle.fill" : "bag")
                .font(.body.weight(.semibold))
                .foregroundStyle(isFull ? FocusPalette.danger : FocusPalette.textSecondary)
                .frame(width: 34, height: 34)
                .background {
                Circle()
                    .fill((isFull ? FocusPalette.danger : FocusPalette.textSecondary).opacity(0.12))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.isEnglish ? (limit == Int.max ? "Backpack: \(used), no limit" : "Backpack: \(used) of \(limit)") : (limit == Int.max ? "Plecak: \(used), bez limitu" : "Plecak: \(used) z \(limit)"))
                    .font(FocusType.bodyStrong)
                    .foregroundStyle(FocusPalette.text)
                Text(isFull
                         ? (L10n.isEnglish ? "No space. New finds will be lost." : "Brak miejsca. Nowe znaleziska przepadną.")
                         : (L10n.isEnglish ? "Room for \(limit == Int.max ? 0 : limit - used) more items." : "Miejsce na jeszcze \(limit == Int.max ? 0 : limit - used) przedmiotów."))
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(FocusSpace.m)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Plecak

    private var backpackSection: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            HStack {
                Text(L10n.name("Plecak"))
                    .font(FocusType.section)
                    .foregroundStyle(FocusPalette.text)
                Spacer()
                Text("\(backpackItems.count)")
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            .padding(.horizontal, FocusSpace.xs)

            filterRow

            if store.owned.isEmpty {
                emptyBackpack
            } else if backpackItems.isEmpty {
                Text(L10n.name("Nic nie pasuje do filtra."))
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(FocusSpace.l)
            } else {
                LazyVStack(spacing: FocusSpace.s) {
                    ForEach(backpackItems) { item in
                        backpackRow(item)
                    }
                }
            }
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: FocusSpace.s) {
                FilterChip(label: L10n.name("Wszystko"), icon: "square.grid.2x2.fill", color: .gray,
                           isSelected: filterSlot == nil) {
                    withAnimation(.snappy) { filterSlot = nil }
                }
                ForEach(EquipSlot.allCases) { slot in
                    FilterChip(label: L10n.name(slot.title), icon: "circle.fill", color: slot == .weapon ? .red
                               : (slot == .armor ? .blue : .purple),
                               isSelected: filterSlot == slot) {
                        withAnimation(.snappy) { filterSlot = slot }
                    }
                }
                FilterChip(label: L10n.name("Dla mojej klasy"), icon: "star.fill", color: .yellow,
                           isSelected: onlyAffinity) {
                    withAnimation(.snappy) { onlyAffinity.toggle() }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var emptyBackpack: some View {
        VStack(spacing: FocusSpace.s) {
            Image(systemName: "shippingbox")
                .font(.largeTitle)
                .foregroundStyle(FocusPalette.textSecondary)
            Text(L10n.name("Plecak jest pusty"))
                .font(FocusType.section)
                .foregroundStyle(FocusPalette.text)
            Text(L10n.name("Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro."))
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(FocusSpace.l)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
    }

    private func backpackRow(_ item: EquipmentItem) -> some View {
        let isOn = store.equipped[item.slot.rawValue] == item.id
        let upgradeCost = store.upgradeCost(item)
        let canUpgrade = upgradeCost.map { vm.gold >= $0 } ?? false

        return HStack(spacing: FocusSpace.m) {
            Text(item.icon)
                .font(.title3)
                .frame(width: 44, height: 44)
                .background {
                    Image("kenneyButtonSquare")
                        .resizable()
                        .scaledToFit()
                        .opacity(0.9)
                        .colorMultiply(item.rarity.color)
                }
                .overlay {
                    if item.rarity == .legendary && !reduceMotion {
                        LegendaryGlow(active: true)
                    }
                }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(L10n.name(item.name) + (item.level > 0 ? " +\(item.level)" : ""))
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)
                    if item.classAffinity == cls {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.yellow)
                            .accessibilityLabel("Dla Twojej klasy")
                    }
                }
                HStack(spacing: 6) {
                    Text(L10n.name(item.rarity.title))
                        .font(FocusType.metaStrong)
                        .foregroundStyle(item.rarity.color)
                    Text(item.bonusText(for: cls))
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
            }

            Spacer(minLength: FocusSpace.s)

            if isOn {
                Text(L10n.name("Założone"))
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.success)
                    .padding(.horizontal, FocusSpace.s)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(FocusPalette.success.opacity(0.14)))
            } else {
                Button(L10n.name("Załóż")) {
                    store.equip(item, vm: vm)
                    HapticManager.impact(.medium)
                    SoundManager.shared.playTick()
                }
                .buttonStyle(FocusTintedButtonStyle(tint: Dopamine.mint))
            }

            Menu {
                if let cost = upgradeCost {
                    Button {
                        store.upgrade(item, vm: vm)
                    } label: {
                        Label(L10n.isEnglish ? "Upgrade for \(cost) gold" : "Ulepsz za \(cost) złota", systemImage: "arrow.up.circle")
                    }
                    .disabled(!canUpgrade)
                } else if PremiumStore.shared.isPremium && item.level >= EquipmentStore.maxUpgrade {
                    Text(L10n.name("Maksymalny poziom"))
                }
                Button(role: .destructive) {
                    store.sell(item, vm: vm)
                } label: {
                    Label(L10n.isEnglish ? "Sell for \(item.rarity.sellValue) gold" : "Sprzedaj za \(item.rarity.sellValue) złota", systemImage: "banknote")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.bold))
                    .foregroundStyle(FocusPalette.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(L10n.isEnglish ? "More options for \(L10n.name(item.name))" : "Więcej opcji dla \(item.name)")
        }
        .padding(FocusSpace.m)
        .frame(minHeight: 64)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                .strokeBorder(item.rarity.color.opacity(0.28), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(L10n.name(item.name)), \(L10n.name(item.rarity.title)), \(item.bonusText(for: cls))")
    }

    private var lockedCard: some View {
        VStack(alignment: .leading, spacing: FocusSpace.s) {
            Label(L10n.name("Większy plecak i ulepszanie"), systemImage: "lock.fill")
                .font(FocusType.bodyStrong)
                .foregroundStyle(FocusPalette.text)
            Text(L10n.isEnglish ? "\(AppViewModel.freeEquipmentSlots) items fit for free. In the full version the backpack has no limit, and you can upgrade items up to +\(EquipmentStore.maxUpgrade)." : "Darmowo mieszczą się \(AppViewModel.freeEquipmentSlots) przedmioty. W pełnej wersji plecak jest bez limitu, a przedmioty ulepszysz do +\(EquipmentStore.maxUpgrade).")
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
            Button(L10n.name("Odblokuj pełną wersję")) { showPaywall = true }
                .buttonStyle(FocusPrimaryButtonStyle())
        }
        .padding(FocusSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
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
                Text(L10n.name("Porządki w plecaku"))
                    .font(.headline)

                if merges > 0 {
                    Button {
                        let made = store.mergeDuplicates(vm: vm)
                        guard !made.isEmpty else { return }
                        HapticManager.notification(true)
                        let names = made.map { "\($0.icon) \(L10n.name($0.name)) (\(L10n.name($0.rarity.title)))" }.joined(separator: ", ")
                        GameStore.shared.showToast(L10n.isEnglish ? "⬆️ Merged: \(names)" : "⬆️ Połączono: \(names)")
                    } label: {
                        Label(L10n.isEnglish ? "Merge 3 into 1 → higher rarity (×\(merges))" : "Połącz 3 w 1 → wyższa rzadkość (×\(merges))", systemImage: "arrow.up.circle.fill")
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
                        GameStore.shared.showToast(L10n.isEnglish ? "Scrapped \(r.count) duplicates: +\(r.gold) gold" : "Złomowano \(r.count) duplikatów: +\(r.gold) złota")
                    } label: {
                        Label(L10n.isEnglish ? "Scrap duplicates (\(scrap.count)) · +\(scrap.gold) gold" : "Złomuj duplikaty (\(scrap.count)) · +\(scrap.gold) złota", systemImage: "arrow.3.trianglepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .equipActionLabel("kenneyButtonGreen")
                    }
                    .buttonStyle(KenneyPressStyle())
                }

                Text(L10n.name("Zostaje po jednym egzemplarzu każdego przedmiotu, założone nie są ruszane. Najpierw łącz, potem złomuj."))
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
        guard PremiumStore.shared.isPremium else { return nil }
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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if active && !reduceMotion {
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
