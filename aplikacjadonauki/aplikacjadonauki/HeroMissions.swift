import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: Misje bohatera (zależne od klasy i rasy)
enum HeroCounter: String, Codable {
    case tasks, gold, kitchen, bathroom, health, fitness, focus, finance, social, selfcare, work, pomodoro

    func value(_ vm: AppViewModel) -> Int {
        let p = vm.profile
        switch self {
        case .tasks:    return p.totalTasksCompleted
        case .gold:     return p.totalGoldEarned
        case .kitchen:  return p.kitchenTasksCompleted
        case .bathroom: return p.bathroomTasksCompleted
        case .health:   return p.healthTasksCompleted
        case .fitness:  return p.fitnessTasksCompleted
        case .focus:    return p.focusTasksCompleted
        case .finance:  return p.financeTasksCompleted
        case .social:   return p.socialTasksCompleted
        case .selfcare: return p.selfcareTasksCompleted
        case .work:     return p.workTasksCompleted
        case .pomodoro: return PomodoroStats.total
        }
    }
}

struct HeroMission: Codable, Identifiable {
    var id: String
    var title: String
    var emoji: String
    var counters: [HeroCounter]
    var target: Int
    var baseline: Int
    var done: Bool = false
    var rewardGold: Int
    var rewardXP: Int
}

struct HeroMissionState: Codable {
    var day: String
    var missions: [HeroMission]
    var bonusGiven: Bool
}

final class HeroMissions: ObservableObject {
    static let shared = HeroMissions()

    @Published var state: HeroMissionState? = nil
    var loaded = false
    let key = "hero.missions"

    init() {}

    static func today() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func save() {
        if let s = state, let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func progress(_ m: HeroMission, vm: AppViewModel) -> Int {
        max(0, m.counters.reduce(0) { $0 + $1.value(vm) } - m.baseline)
    }

    func make(_ id: String, _ emoji: String, _ title: String, _ counters: [HeroCounter],
                      _ target: Int, vm: AppViewModel, gold: Int = 20, xp: Int = 20) -> HeroMission {
        HeroMission(id: id, title: title, emoji: emoji, counters: counters, target: target,
                    baseline: counters.reduce(0) { $0 + $1.value(vm) }, rewardGold: gold, rewardXP: xp)
    }

    func generate(vm: AppViewModel) -> HeroMissionState {
        var list: [HeroMission] = []
        switch vm.profile.playerClass {
        case .warrior: list.append(make("class", "sword", "Wojownik: 2 questy z kuchni lub fitnessu", [.kitchen, .fitness], 2, vm: vm))
        case .mage:    list.append(make("class", "sparkle", "Mag: 2 questy fokusowe lub z pracy i nauki", [.focus, .work], 2, vm: vm))
        case .rogue:   list.append(make("class", "coin", "Łotrzyk: zarób 60 złota", [.gold], 60, vm: vm))
        case .cleric:  list.append(make("class", "amulet", "Kapłan: 2 questy zdrowotne lub z dbania o siebie", [.health, .selfcare], 2, vm: vm))
        case .ranger:  list.append(make("class", "target", "Leśniczy: ukończ 3 questy", [.tasks], 3, vm: vm))
        }
        switch vm.profile.race {
        case .human?:  list.append(make("race", "smile", "Człowiek: ukończ 5 questów", [.tasks], 5, vm: vm, gold: 25, xp: 25))
        case .elf?:    list.append(make("race", "sparkle", "Elf: zrób 1 sesję Pomodoro", [.pomodoro], 1, vm: vm, gold: 25, xp: 25))
        case .dwarf?:  list.append(make("race", "hand", "Krasnolud: 2 questy w kuchni", [.kitchen], 2, vm: vm, gold: 25, xp: 25))
        case .orc?:    list.append(make("race", "sword", "Ork: 2 questy fitness", [.fitness], 2, vm: vm, gold: 25, xp: 25))
        case .triton?: list.append(make("race", "heart", "Tryton: 2 questy w łazience", [.bathroom], 2, vm: vm, gold: 25, xp: 25))
        case nil:      list.append(make("race", "target", "Ukończ 3 questy", [.tasks], 3, vm: vm))
        }
        return HeroMissionState(day: Self.today(), missions: list, bonusGiven: false)
    }

    func refresh(vm: AppViewModel) {
        if !loaded {
            loaded = true
            if let data = UserDefaults.standard.data(forKey: key),
               let decoded = try? JSONDecoder().decode(HeroMissionState.self, from: data) {
                state = decoded
            }
        }
        if state == nil || state?.day != Self.today() {
            state = generate(vm: vm)
            save()
        }
    }

    func evaluate(vm: AppViewModel) {
        guard vm.profile.characterCreated == true else { return }
        guard PurchaseManager.shared.isFullUnlocked else { return }
        refresh(vm: vm)
        guard var s = state else { return }
        var changed = false
        for i in s.missions.indices where !s.missions[i].done {
            if progress(s.missions[i], vm: vm) >= s.missions[i].target {
                s.missions[i].done = true
                changed = true
                vm.gold += s.missions[i].rewardGold
                GameStore.addXP(vm, s.missions[i].rewardXP)
                GameStore.shared.showToast("Misja bohatera: \(s.missions[i].title)")
                if let item = EquipmentStore.shared.rollItem(source: .heroMission, vm: vm, chance: 0.2) {
                    GameStore.shared.showToast("Misja ukończona! Znalezisko: \(item.icon) \(item.name)")
                }
            }
        }
        if s.missions.allSatisfy({ $0.done }) && !s.bonusGiven {
            s.bonusGiven = true
            changed = true
            GameStore.shared.addChest(.wooden)
            GameStore.shared.showToast("Misje bohatera ukończone! Drewniana skrzynia")
        }
        if changed {
            state = s
            save()
            vm.saveToCloud()
        }
    }
}

struct HeroMissionsCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var hero = HeroMissions.shared

    @State private var showPaywall = false

    var body: some View {
        Group {
            if PurchaseManager.shared.isFullUnlocked { content } else { lockedCard }
        }
        .sheet(isPresented: $showPaywall) { PremiumPaywallView() }
    }

    private var lockedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Misje bohatera", systemImage: "shield.lefthalf.filled")
                .font(.headline)
            Text("Klasy, rasy i skrzynie z nagrodami odblokujesz w pełnej wersji.")
                .font(.caption)
                .foregroundStyle(.secondary)
            KenneyPrimaryButton(title: "Odblokuj pełną wersję", color: .blue) {
                showPaywall = true
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: accent)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Misje bohatera", systemImage: "shield.lefthalf.filled")
                    .font(.headline)
                Spacer()
                if let s = hero.state {
                    Text("\(s.missions.filter { $0.done }.count)/\(s.missions.count)")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(accent)
                }
            }
            if let s = hero.state {
                ForEach(s.missions) { m in row(m) }
                Text("Obie misje = drewniana skrzynia")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .kenneyCard(accent: accent)
        .onAppear { hero.evaluate(vm: vm) }
    }

    private func row(_ m: HeroMission) -> some View {
        let p = min(hero.progress(m, vm: vm), m.target)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                PixelOrEmojiView(emoji: m.emoji, size: 20)
                Text(m.title).font(.subheadline.weight(.semibold))
                Spacer()
                Text(m.done ? "✓" : "\(p)/\(m.target)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(m.done ? Color.green : Color.secondary)
            }
            ProgressView(value: Double(p), total: Double(max(1, m.target)))
                .tint(m.done ? Color.green : accent)
            Text("Nagroda: \(m.rewardGold) złota · \(m.rewardXP) XP")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
