import SwiftUI
import Combine

// MARK: - Opisy ras i klas (to, czego gracz dziś nie widzi)
extension PlayerRace {
    var realBonusText: String {
        switch self {
        case .human:  return "+5% XP i +5% złota za każde zadanie"
        case .elf:    return "+15% XP za zadania w kategorii Fokus"
        case .dwarf:  return "+15% złota za zadania w kategorii Kuchnia"
        case .orc:    return "+15% XP za zadania w kategorii Fitness"
        case .triton: return "+10% złota za każde zadanie"
        }
    }

    var ability: RacialAbility {
        switch self {
        case .human:  return .adaptability
        case .elf:    return .focusTrance
        case .dwarf:  return .stoneGrit
        case .orc:    return .fury
        case .triton: return .tide
        }
    }
}

extension PlayerClass {
    var realBonusText: String {
        switch self {
        case .warrior: return "+20% XP w Kuchni i Fitness"
        case .mage:    return "+30% XP w Fokusie i Sypialni"
        case .rogue:   return "15% szansy na podwójne złoto"
        case .cleric:  return "+2 HP za Zdrowie i Fitness"
        case .ranger:  return "+10% XP i złota przy serii od 3 tygodni"
        }
    }

    var hpPenaltyBase: Int {
        switch self {
        case .warrior: return 3
        case .cleric:  return 2
        default:       return 5
        }
    }

    var hpPenaltyText: String {
        switch self {
        case .warrior: return "Pominięte zadanie: −3 HP"
        case .cleric:  return "Pominięte zadanie: −2 HP"
        default:       return "Pominięte zadanie: −5 HP"
        }
    }

    var specializations: [Specialization] {
        switch self {
        case .warrior: return [.guardian, .berserker]
        case .mage:    return [.archivist, .alchemist]
        case .rogue:   return [.shadow, .treasurer]
        case .cleric:  return [.healer, .zealot]
        case .ranger:  return [.tracker, .beastmaster]
        }
    }
}

// MARK: - Umiejętność rasowa
enum RacialAbility: String, CaseIterable {
    case adaptability, focusTrance, stoneGrit, fury, tide

    var title: String {
        switch self {
        case .adaptability: return "Przystosowanie"
        case .focusTrance:  return "Trans fokusa"
        case .stoneGrit:    return "Kamienna wytrwałość"
        case .fury:         return "Furia"
        case .tide:         return "Przypływ"
        }
    }

    var detail: String {
        switch self {
        case .adaptability: return "Raz dziennie: +20 XP bezwarunkowo."
        case .focusTrance:  return "Raz dziennie: +30 XP, jeśli ukończysz sesję Pomodoro."
        case .stoneGrit:    return "Raz dziennie: +15 złota i +10 HP."
        case .fury:         return "Raz dziennie: następne zadanie daje podwójne XP."
        case .tide:         return "Raz dziennie: +25 złota."
        }
    }
}

// MARK: - Specjalizacje
enum Specialization: String, CaseIterable, Codable {
    case guardian, berserker
    case archivist, alchemist
    case shadow, treasurer
    case healer, zealot
    case tracker, beastmaster

    var title: String {
        switch self {
        case .guardian:    return "Strażnik"
        case .berserker:   return "Berserker"
        case .archivist:   return "Archiwista"
        case .alchemist:   return "Alchemik"
        case .shadow:      return "Cień"
        case .treasurer:   return "Skarbnik"
        case .healer:      return "Uzdrowiciel"
        case .zealot:      return "Zelota"
        case .tracker:     return "Tropiciel"
        case .beastmaster: return "Beastmaster"
        }
    }

    var detail: String {
        switch self {
        case .guardian:    return "Kary HP zmniejszone o połowę."
        case .berserker:   return "+25% XP, gdy seria wynosi 5 lub więcej."
        case .archivist:   return "+15% XP w Sypialni i Fokusie."
        case .alchemist:   return "+20% złota za każde zadanie."
        case .shadow:      return "+15% szansy na podwójne złoto."
        case .treasurer:   return "+15% złota za każde zadanie."
        case .healer:      return "+1 HP za każde ukończone zadanie."
        case .zealot:      return "+20% XP w Zdrowiu i Fitness."
        case .tracker:     return "+15% XP, gdy seria wynosi 3 lub więcej."
        case .beastmaster: return "Pety dają dodatkowe +2 XP."
        }
    }

    var unlockLevel: Int { 5 }
}

// MARK: - Biegłość w kategoriach
struct CategoryMastery {
    static let tiers = [10, 30, 60, 100]

    static func tier(for count: Int) -> Int {
        tiers.filter { count >= $0 }.count
    }

    static func bonus(for count: Int) -> Double {
        [0.0, 0.02, 0.04, 0.06, 0.10][tier(for: count)]
    }

    static func title(for count: Int) -> String {
        ["Nowicjusz", "Praktyk", "Zaprawiony", "Ekspert", "Mistrz"][tier(for: count)]
    }

    static func englishTitle(for count: Int) -> String {
        ["Novice", "Practitioner", "Seasoned", "Expert", "Master"][tier(for: count)]
    }

    static func nextGoal(for count: Int) -> Int? {
        tiers.first { count < $0 }
    }
}

// MARK: - Magazyn postępu RPG
@MainActor
final class RPGProgress: ObservableObject {
    static let shared = RPGProgress()

    private let specKey = "rpg.spec.v1"
    private let masteryKey = "rpg.mastery.v1"
    private let abilityKey = "rpg.ability.v1"

    @Published private(set) var counts: [String: Int] = [:]
    @Published private(set) var specialization: Specialization? = nil
    @Published private var usedAbilityDay: String = ""
    @Published var pendingFury = false

    init() {
        counts = UserDefaults.standard.dictionary(forKey: masteryKey) as? [String: Int] ?? [:]
        if let raw = UserDefaults.standard.string(forKey: specKey) {
            specialization = Specialization(rawValue: raw)
        }
        usedAbilityDay = UserDefaults.standard.string(forKey: abilityKey) ?? ""
    }

    private var todayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var abilityReady: Bool { usedAbilityDay != todayKey }

    func markAbilityUsed() {
        usedAbilityDay = todayKey
        UserDefaults.standard.set(usedAbilityDay, forKey: abilityKey)
    }

    func count(for category: TaskCategory) -> Int { counts[category.rawValue] ?? 0 }

    func registerCompletion(category: TaskCategory) {
        counts[category.rawValue, default: 0] += 1
        UserDefaults.standard.set(counts, forKey: masteryKey)
    }

    func unregisterCompletion(category: TaskCategory) {
        let current = counts[category.rawValue] ?? 0
        guard current > 0 else { return }
        counts[category.rawValue] = current - 1
        UserDefaults.standard.set(counts, forKey: masteryKey)
    }

    func choose(_ spec: Specialization) {
        specialization = spec
        UserDefaults.standard.set(spec.rawValue, forKey: specKey)
    }

    func xpMultiplier(for category: TaskCategory, streak: Int) -> Double {
        var value = 1.0
        value += CategoryMastery.bonus(for: count(for: category))
        switch specialization {
        case .archivist where [.bedroom, .focus].contains(category): value += 0.15
        case .zealot where [.health, .fitness].contains(category):   value += 0.20
        case .berserker where streak >= 5:                           value += 0.25
        case .tracker where streak >= 3:                             value += 0.15
        default: break
        }
        if pendingFury { value *= 2 }
        return value
    }

    func goldMultiplier(for category: TaskCategory) -> Double {
        var value = 1.0
        switch specialization {
        case .alchemist: value += 0.20
        case .treasurer: value += 0.15
        default: break
        }
        return value
    }

    var hpPenaltyMultiplier: Double {
        specialization == .guardian ? 0.5 : 1.0
    }
}

// MARK: - Panel postępu RPG
struct RPGSheetView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var progress = RPGProgress.shared
    @Environment(\.dismiss) private var dismiss

    private var race: PlayerRace? { vm.profile.race }
    private var cls: PlayerClass { vm.profile.playerClass }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(race?.icon ?? "🙂") \(race?.localizedName ?? (L10n.isEnglish ? "Hero" : "Bohater"))")
                            .font(FocusType.section)
                        Text(L10n.isEnglish ? (race?.localizedBonusText ?? "No race selected.") : (race?.realBonusText ?? "Brak wybranej rasy."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Rasa")
                }

                if let race {
                    Section {
                        LabeledContent(race.ability.localizedTitle) {
                            Text(progress.abilityReady ? "Gotowe" : "Użyte dziś")
                                .foregroundStyle(progress.abilityReady ? Color.green : Color.secondary)
                        }
                        Text(race.ability.localizedDetail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if race.ability == .fury {
                            Toggle("Podwójne XP na następne zadanie", isOn: $progress.pendingFury)
                                .disabled(!progress.abilityReady)
                        }
                        Button(L10n.isEnglish ? "Use: \(race.ability.localizedTitle)" : "Użyj: \(race.ability.title)") {
                            applyAbility(race.ability)
                        }
                        .disabled(!progress.abilityReady)
                    } header: {
                        Text("Umiejętność rasowa")
                    } footer: {
                        Text("Jedno użycie dziennie. Odnawia się o północy.")
                    }
                }

                Section {
                    LabeledContent(L10n.isEnglish ? "Class" : "Klasa", value: "\(cls.icon) \(cls.localizedName)")
                    Text(cls.localizedBonusText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(cls.localizedHpPenaltyText)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                } header: {
                    Text("Klasa")
                }

                Section {
                    if vm.level < Specialization.guardian.unlockLevel {
                        Text("Specjalizacja odblokowuje się na poziomie \(Specialization.guardian.unlockLevel). Jesteś na \(vm.level).")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(cls.specializations, id: \.self) { spec in
                            Button {
                                progress.choose(spec)
                                HapticManager.impact(.light)
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: progress.specialization == spec
                                          ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(progress.specialization == spec
                                                         ? Color.green : Color.secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(spec.localizedTitle)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(FocusPalette.text)
                                        Text(spec.localizedDetail)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        Button("Wyczyść wybór") { progress.choose(cls.specializations[0]) }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .opacity(0)
                            .frame(height: 0)
                    }
                } header: {
                    Text("Specjalizacja")
                } footer: {
                    Text("Wybór możesz zmienić w każdej chwili.")
                }

                Section {
                    ForEach(TaskCategory.allCases, id: \.self) { cat in
                        let count = progress.count(for: cat)
                        if count > 0 {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(L10n.name(cat.rawValue))
                                    Spacer()
                                    Text(L10n.isEnglish ? CategoryMastery.englishTitle(for: count) : CategoryMastery.title(for: count))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                Text(masteryLine(count: count))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Biegłości")
                } footer: {
                    Text("Biegłość zwiększa XP w danej kategorii: +2% przy 10 zadaniach, +4% przy 30, +6% przy 60, +10% przy 100.")
                }
            }
            .navigationTitle("Postęp RPG")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private func masteryLine(count: Int) -> String {
        let bonus = Int(CategoryMastery.bonus(for: count) * 100)
        if let next = CategoryMastery.nextGoal(for: count) {
            return L10n.isEnglish ? "\(count) tasks · +\(bonus)% XP · next milestone: \(next)" : "\(count) zadań · +\(bonus)% XP · następny próg: \(next)"
        }
        return L10n.isEnglish ? "\(count) tasks · max · +\(bonus)% XP" : "\(count) zadań · maksimum · +\(bonus)% XP"
    }

    private func applyAbility(_ ability: RacialAbility) {
        guard progress.abilityReady else { return }
        HapticManager.notification(true)
        switch ability {
        case .adaptability:
            vm.experience += 20
        case .focusTrance:
            vm.experience += 30
        case .stoneGrit:
            vm.gold += 15
            vm.playerHP = min(100, vm.playerHP + 10)
        case .fury:
            progress.pendingFury = true
        case .tide:
            vm.gold += 25
        }
        progress.markAbilityUsed()
        vm.saveToCloud()
        GameStore.shared.showToast(L10n.isEnglish ? "✨ \(ability.localizedTitle): active" : "✨ \(L10n.name(ability.title)): aktywne")
    }
}
