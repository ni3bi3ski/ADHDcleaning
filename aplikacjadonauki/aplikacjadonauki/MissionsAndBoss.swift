import Charts
import Combine
import SwiftUI
import UserNotifications

private func gc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

// MARK: - Misje dnia, boss tygodnia, pixelowe ikony i niebo

struct DailyMission: Codable, Identifiable {
    enum Kind: String, Codable { case quests, xp, gold, hard }
    var kind: Kind
    var target: Int
    var done: Bool = false

    var id: String { kind.rawValue }

    static func questWord(_ n: Int) -> String {
        n == 1 ? "quest" : ((2...4).contains(n) ? "questy" : "questów")
    }

    var title: String {
        switch kind {
        case .quests: return "Ukończ \(target) \(Self.questWord(target))"
        case .xp:     return "Zdobądź \(target) XP"
        case .gold:   return "Zarób \(target) złota"
        case .hard:   return target == 1 ? "Pokonaj 1 trudny quest" : "Pokonaj \(target) trudne questy"
        }
    }

    var glyph: String {
        switch kind {
        case .quests: return "target"
        case .xp:     return "bolt"
        case .gold:   return "coin"
        case .hard:   return "skull"
        }
    }
}

struct MissionBaseline: Codable {
    var tasks: Int
    var xp: Int
    var gold: Int
    var hard: Int
}

struct MissionState: Codable {
    var day: String
    var missions: [DailyMission]
    var base: MissionBaseline
    var chestGiven: Bool
}

struct BossState: Codable {
    var weekKey: String
    var kind: Int
    var maxHP: Int
    var hp: Int
    var defeated: Bool
    var lastHit: Int
}

struct MissionTrigger: Equatable {
    let tasks: Int
    let xp: Int
    let gold: Int
    let hard: Int
}

struct WidgetTrigger: Equatable {
    let hp: Int
    let streak: Int
    let level: Int
    let gold: Int
    let missions: Int
    let bossHP: Int
}

enum BossCatalog {
    static let names = ["Pyłowy Golem", "Skarpetowy Potwór", "Zlew Slime", "Pralniany Duch",
                        "Kurzowy Królik", "Brudny Talerz", "Gąbkowy Rycerz", "Bałwan Zamieciuch"]

    static func name(_ kind: Int) -> String { names[((kind % names.count) + names.count) % names.count] }

    static func rows(_ kind: Int) -> [String] {
        switch ((kind % 8) + 8) % 8 {
        case 0:  return golem
        case 1:  return monster
        case 2:  return slime
        case 3:  return ghost
        case 4:  return dustBunny
        case 5:  return plate
        case 6:  return sponge
        default: return snowman
        }
    }

    static func palette(_ kind: Int) -> [Character: Color] {
        let dark = gc(0.12, 0.10, 0.15)
        switch ((kind % 8) + 8) % 8 {
        case 0:
            return ["d": gc(0.38, 0.36, 0.40), "g": gc(0.62, 0.60, 0.64), "e": gc(0.95, 0.25, 0.20), "m": dark]
        case 1:
            return ["p": gc(0.55, 0.30, 0.78), "e": gc(1.0, 0.85, 0.20), "w": gc(0.98, 0.98, 1.0)]
        case 2:
            return ["c": gc(0.30, 0.78, 0.85), "w": gc(0.96, 0.96, 0.98), "e": dark, "m": gc(0.12, 0.40, 0.48)]
        case 3:
            return ["w": gc(0.94, 0.95, 1.0), "e": dark, "m": gc(0.45, 0.30, 0.55)]
        case 4:
            return ["g": gc(0.74, 0.73, 0.78), "d": gc(0.50, 0.48, 0.55), "p": gc(0.95, 0.70, 0.75), "e": dark]
        case 5:
            return ["w": gc(0.97, 0.97, 0.99), "b": gc(0.35, 0.55, 0.90), "e": gc(0.90, 0.20, 0.20), "m": dark, "c": gc(0.60, 0.40, 0.20)]
        case 6:
            return ["y": gc(0.98, 0.85, 0.30), "o": gc(0.84, 0.62, 0.12), "g": gc(0.30, 0.70, 0.40), "e": dark, "m": gc(0.60, 0.20, 0.20)]
        default:
            return ["w": gc(0.97, 0.98, 1.0), "g": gc(0.74, 0.80, 0.90), "e": dark, "o": gc(1.0, 0.55, 0.15),
                    "h": gc(0.15, 0.12, 0.22), "r": gc(0.85, 0.20, 0.25)]
        }
    }

    static let golem: [String] = [
        "................",
        "....dddddddd....",
        "...dggggggggd...",
        "...dgeeggeegd...",
        "...dgeeggeegd...",
        "...dggggggggd...",
        "...dgmmmmmmgd...",
        "....dddddddd....",
        "..dddggggggddd..",
        "..ddggggggggdd..",
        "..ddggggggggdd..",
        "...dddggggddd...",
        "....ddd..ddd....",
        "....ddd..ddd....",
        "...dddd..dddd...",
        "................",
    ]
    static let monster: [String] = [
        "................",
        "...p........p...",
        "...pp......pp...",
        "...pppppppppp...",
        "..pppppppppppp..",
        "..ppeeppppeepp..",
        "..ppeeppppeepp..",
        "..pppppppppppp..",
        "..ppwwppppwwpp..",
        "..pppwppppwppp..",
        "..pppppppppppp..",
        "...pppppppppp...",
        "...pp.pppp.pp...",
        "...pp......pp...",
        "................",
        "................",
    ]
    static let slime: [String] = [
        "................",
        "................",
        "....wwwwwwww....",
        "......wwww......",
        ".....cccccc.....",
        "...cccccccccc...",
        "..cccccccccccc..",
        "..cceecccceecc..",
        "..cceecccceecc..",
        "..cccccccccccc..",
        "..ccmmmmmmmmcc..",
        ".cccccccccccccc.",
        ".cccccccccccccc.",
        "..cccccccccccc..",
        "................",
        "................",
    ]
    static let ghost: [String] = [
        "................",
        ".....wwwwww.....",
        "...wwwwwwwwww...",
        "..wwwwwwwwwwww..",
        "..wwweewweewww..",
        "..wwweewweewww..",
        "..wwwwwwwwwwww..",
        "..wwwwmmmmwwww..",
        "..wwwwmmmmwwww..",
        "..wwwwwwwwwwww..",
        "..wwwwwwwwwwww..",
        "..wwwwwwwwwwww..",
        "..www.wwww.www..",
        "..ww..ww.ww.ww..",
        "................",
        "................",
    ]
}

extension BossCatalog {
    static let dustBunny: [String] = [
        "................",
        "....gg....gg....",
        "....gp....pg....",
        "....gp....pg....",
        "...gggg..gggg...",
        "..gggggggggggg..",
        ".gggggggggggggg.",
        ".ggeeggggggeegg.",
        ".ggeeggggggeegg.",
        ".gggggggddggggg.",
        ".ggggggddddgggg.",
        "..gggggggggggg..",
        "...gggggggggg...",
        "....gg....gg....",
        "...ddd....ddd...",
        "................",
    ]
    static let plate: [String] = [
        "................",
        "......bbbb......",
        "....bbwwwwbb....",
        "...bwwwwwwwwb...",
        "..bwwwwwwwwwwb..",
        "..bwweewwweewb..",
        "..bwweewwweewb..",
        "..bwwwwwwwwwwb..",
        "..bwwwmmmmwwwb..",
        "..bwwmwwwwmwwb..",
        "...bwwwwwwwwb...",
        "....bbwwwwbb....",
        "......bbbb......",
        "..c...c....c..c.",
        "................",
        "................",
    ]
    static let sponge: [String] = [
        "................",
        "...gggggggggg...",
        "..gggggggggggg..",
        "..yyyyyyyyyyyy..",
        "..yoyyyyyyyoyy..",
        "..yyyeyyyyeyyy..",
        "..yyyeyyyyeyyy..",
        "..yyyyyyyyyyyy..",
        "..yoyyymmyyyoy..",
        "..yyyyyyyyyyyy..",
        "..yyoyyyyyoyyy..",
        "..yyyyyyyyyyyy..",
        "...yyyyyyyyyy...",
        "....yy....yy....",
        "....oo....oo....",
        "................",
    ]
    static let snowman: [String] = [
        "......hhhh......",
        "......hhhh......",
        "....hhhhhhhh....",
        "......wwww......",
        ".....wwwwww.....",
        ".....wewwew.....",
        ".....wwooww.....",
        "....rrrrrrrr....",
        "...wwwwwwwwww...",
        "..wwwwewwewwww..",
        "..wwwwwwwwwwww..",
        "..wwwwewwewwww..",
        "...wwwwwwwwww...",
        "....gwwwwwwg....",
        "................",
        "................",
    ]
}

extension GameStore {
    static var isWinterEvent: Bool {
        let c = Calendar.current
        let now = Date()
        let month = c.component(.month, from: now)
        let day = c.component(.day, from: now)
        return (month == 12 && day >= 15) || (month == 1 && day <= 6)
    }

    static var santaUnlocked: Bool { UserDefaults.standard.bool(forKey: "game.santaHat") }

    func focusChanged(_ active: Bool, vm: AppViewModel) {
        if active {
            focusStart = Date()
            showToast("Tryb skupienia: każde 5 minut rani bossa!")
            return
        }
        guard let start = focusStart else { return }
        focusStart = nil
        let minutes = Int(Date().timeIntervalSince(start) / 60)
        let hits = min(8, minutes / 5)
        if hits > 0 {
            hitBoss(quests: hits, vm: vm)
        } else {
            showToast("Za krótko na cios. Wytrzymaj 5 minut!")
        }
    }
}

enum GameNotifications {
    static let ids = ["game.boss", "game.streak", "game.reward"]

    static func reschedule(vm: AppViewModel, game: GameStore) {
        let streak = vm.streak
        var bossBody = "Misje dnia czekają. Jeden mały quest na rozgrzewkę!"
        if let boss = game.boss, !boss.defeated {
            bossBody = "\(BossCatalog.name(boss.kind)) czeka! Zostało \(boss.hp) HP. Jeden quest to jeden cios!"
        }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
                return
            case .authorized, .provisional, .ephemeral:
                break
            default:
                return
            }
            center.removePendingNotificationRequests(withIdentifiers: ids)
            schedule(center, id: "game.reward", hour: GeneralReminders.hour("game.reward"), minute: GeneralReminders.minute("game.reward"),
                     title: "Nagroda dnia", body: "Odbierz dzienną nagrodę i skrzynię!")
            schedule(center, id: "game.boss", hour: GeneralReminders.hour("game.boss"), minute: GeneralReminders.minute("game.boss"),
                     title: "Boss tygodnia", body: bossBody)
            if streak > 0 {
                schedule(center, id: "game.streak", hour: GeneralReminders.hour("game.streak"), minute: GeneralReminders.minute("game.streak"),
                         title: "Seria \(streak) tyg.", body: "Zrób jeden mały quest i nie psuj serii!")
            }
        }
    }

    static func schedule(_ center: UNUserNotificationCenter, id: String, hour: Int, minute: Int,
                                 title: String, body: String) {
        if id == "game.boss" || id == "game.streak" {
            SmartNotifications.scheduleSmart(center: center, id: id, hour: hour, minute: minute, title: title, body: body)
            return
        }
        guard GeneralReminders.enabled(id) else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

// MARK: Logika misji i bossa
extension GameStore {
    static func hardDoneCount(_ vm: AppViewModel) -> Int {
        vm.tasks.filter { $0.isDone && $0.difficulty == .hard }.count
    }

    static func makeMissions(day: String, vm: AppViewModel) -> MissionState {
        var list = [DailyMission(kind: .quests, target: [3, 4, 5].randomElement() ?? 3)]
        var extras: [DailyMission] = [
            DailyMission(kind: .xp, target: 60 + 20 * Int.random(in: 0...3)),
            DailyMission(kind: .gold, target: 30 + 10 * Int.random(in: 0...3)),
            DailyMission(kind: .hard, target: Int.random(in: 1...2)),
        ]
        extras.shuffle()
        list.append(contentsOf: extras.prefix(2))
        let base = MissionBaseline(tasks: vm.profile.totalTasksCompleted,
                                   xp: vm.experience,
                                   gold: vm.profile.totalGoldEarned,
                                   hard: hardDoneCount(vm))
        return MissionState(day: day, missions: list, base: base, chestGiven: false)
    }

    func missionProgress(_ mission: DailyMission, base: MissionBaseline, vm: AppViewModel) -> Int {
        if mission.done { return mission.target }
        let value: Int
        switch mission.kind {
        case .quests: value = vm.profile.totalTasksCompleted - base.tasks
        case .xp:     value = vm.experience - base.xp
        case .gold:   value = vm.profile.totalGoldEarned - base.gold
        case .hard:   value = Self.hardDoneCount(vm) - base.hard
        }
        return max(0, value)
    }

    func saveMissions() {
        if let state = missionState, let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: "game.missions")
        }
    }

    func refreshMissions(vm: AppViewModel) {
        let today = todayString
        if !missionsLoaded {
            missionsLoaded = true
            if let data = UserDefaults.standard.data(forKey: "game.missions"),
               let decoded = try? JSONDecoder().decode(MissionState.self, from: data) {
                missionState = decoded
            }
        }
        var changed = false
        if missionState == nil || missionState?.day != today {
            missionState = Self.makeMissions(day: today, vm: vm)
            changed = true
        }
        guard var state = missionState else { return }

        for i in state.missions.indices where !state.missions[i].done {
            if missionProgress(state.missions[i], base: state.base, vm: vm) >= state.missions[i].target {
                state.missions[i].done = true
                changed = true
                showToast("Misja: \(state.missions[i].title)")
                GameAudio.shared.play(.coin)
            }
        }
        if state.missions.allSatisfy({ $0.done }) && !state.chestGiven {
            state.chestGiven = true
            changed = true
            addChest(.silver)
            showToast("Misje dnia ukończone! Srebrna skrzynia")
            GameAudio.shared.play(.reward)
        }
        if changed {
            missionState = state
            saveMissions()
        }
    }

    // MARK: Boss tygodnia
    static func weekKey() -> String {
        let c = Calendar.current
        let d = Date()
        return "\(c.component(.yearForWeekOfYear, from: d))-W\(c.component(.weekOfYear, from: d))"
    }

    func saveBoss() {
        if let b = boss, let data = try? JSONEncoder().encode(b) {
            UserDefaults.standard.set(data, forKey: "game.boss")
        }
    }

    func refreshBoss(vm: AppViewModel) {
        if !bossLoaded {
            bossLoaded = true
            if let data = UserDefaults.standard.data(forKey: "game.boss"),
               let decoded = try? JSONDecoder().decode(BossState.self, from: data) {
                boss = decoded
            }
        }
        let key = Self.weekKey()
        if boss == nil || boss?.weekKey != key {
            let week = Calendar.current.component(.weekOfYear, from: Date())
            let hp = 300 + vm.level * 40
            boss = BossState(weekKey: key, kind: Self.isWinterEvent ? 7 : week % 7,
                             maxHP: hp, hp: hp, defeated: false, lastHit: 0)
            saveBoss()
        }
        if Self.isWinterEvent, var current = boss, current.kind != 7, !current.defeated, current.hp == current.maxHP {
            current.kind = 7
            boss = current
            saveBoss()
        }
        TeamBoss.shared.ensureStarted(vm: vm)
        NudgePlanner.shared.refresh(vm: vm)
    }

    func hitBoss(quests: Int, vm: AppViewModel) {
        refreshBoss(vm: vm)
        guard var b = boss, !b.defeated, quests > 0 else { return }
        var total = 0
        var crit = false
        for _ in 0..<quests {
            var dmg = 25
            if Int.random(in: 1...100) <= 10 { dmg *= 2; crit = true }
            total += dmg
        }
        b.hp = max(0, b.hp - total)
        if TeamBoss.shared.isActive { TeamBoss.shared.report(damage: total) }
        b.lastHit = total
        if b.hp == 0 && !TeamBoss.shared.isActive { b.defeated = true }
        boss = b
        saveBoss()
        bossHitTick += 1
        let name = BossCatalog.name(b.kind)
        if b.defeated {
            addChest(.golden)
            WeeklyReport.logBoss(name)
            if b.kind == 7 { UserDefaults.standard.set(true, forKey: "game.santaHat") }
            let bossDrop = EquipmentStore.shared.rollItem(source: .boss, vm: vm, chance: 1.0)
            vm.gold += 100
            Self.addXP(vm, 100)
            GameAudio.shared.play(.levelUp)
            showToast("\(name) pokonany! Złota skrzynia i 100 złota" + (bossDrop.map { " · \($0.icon) \($0.name)" } ?? ""))
        } else {
            GameAudio.shared.play(.tap)
            showToast("\(name): -\(total)\(crit ? " KRYTYK!" : "")")
        }
    }
}

// MARK: - Karty na ekranie głównym
struct MissionsCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var game = GameStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Misje dnia", systemImage: "target")
                    .font(.headline)
                Spacer()
                if let state = game.missionState {
                    Text("\(state.missions.filter { $0.done }.count)/\(state.missions.count)")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(accent.opacity(0.14)))
                }
            }

            if let state = game.missionState {
                ForEach(state.missions) { mission in
                    missionRow(mission, base: state.base)
                }
                HStack(spacing: 8) {
                    PixelChestView(tier: .silver, open: false, size: 26)
                    Text(state.chestGiven ? "Srebrna skrzynia odebrana!" : "Wszystkie 3 = srebrna skrzynia")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Przygotowuję misje…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .kenneyCard(accent: accent)
    }

    private func missionRow(_ mission: DailyMission, base: MissionBaseline) -> some View {
        let progress = min(mission.target, game.missionProgress(mission, base: base, vm: vm))
        let fraction = mission.target > 0 ? Double(progress) / Double(mission.target) : 0
        return HStack(spacing: 10) {
            Group {
                if mission.done {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.green)
                } else {
                    PixelGlyphIconView(emoji: mission.glyph, size: 22)
                }
            }
            .font(.title3)
            .frame(width: 30)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(L10n.name(mission.title))
                        .font(.subheadline.weight(.semibold))
                        .strikethrough(mission.done)
                        .foregroundStyle(mission.done ? Color.secondary : Color.primary)
                    Spacer()
                    Text("\(progress)/\(mission.target)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(FocusPalette.surfaceRaised)
                        Capsule()
                            .fill(mission.done ? Color.green : accent)
                            .frame(width: geo.size.width * CGFloat(fraction))
                            .animation(.spring(response: 0.5), value: progress)
                    }
                }
                .frame(height: 6)
            }
        }
    }
}

struct BossCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var game = GameStore.shared
    @State private var hit = false
    @State private var showTeam = false
    @ObservedObject private var team = TeamBoss.shared
    @ObservedObject private var chatStore = TeamChatStore.shared

    var body: some View {
        Group {
            if let boss = game.boss {
                content(boss)
            } else {
                EmptyView()
            }
        }
        .sheet(isPresented: $showTeam) { TeamView(vm: vm) }
        .onChange(of: game.bossHitTick) { _, _ in
            withAnimation(.spring(response: 0.15, dampingFraction: 0.4)) { hit = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.easeOut(duration: 0.2)) { hit = false }
            }
        }
    }

    private func content(_ boss: BossState) -> some View {
        let fraction = boss.maxHP > 0 ? Double(boss.hp) / Double(boss.maxHP) : 0
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Boss tygodnia", systemImage: "flame.fill")
                    .font(.headline)
                Spacer()
                Button { showTeam = true } label: {
                    Label(team.isActive ? "Drużyna" : "Drużyna +", systemImage: "person.2.fill")
                        .font(.caption.weight(.bold))
                        .overlay(alignment: .topTrailing) {
                            if chatStore.unread > 0 {
                                Circle().fill(Color.red).frame(width: 9, height: 9).offset(x: 8, y: -6)
                            }
                        }
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                if boss.defeated {
                    Text("POKONANY")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.green))
                }
            }

            HStack(spacing: 16) {
                TimelineView(.animation(minimumInterval: 0.25)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    PixelGridView(rows: BossCatalog.rows(boss.kind),
                                  palette: BossCatalog.palette(boss.kind),
                                  size: 88)
                        .offset(x: hit ? 8 : 0, y: (boss.defeated || Calm.isOn) ? 0 : (Int(t * 2) % 2 == 0 ? 0 : -3))
                        .colorMultiply(hit ? Color.red : Color.white)
                        .saturation(boss.defeated ? 0 : 1)
                        .opacity(boss.defeated ? 0.45 : 1)
                }
                .frame(width: 96, height: 96)

                VStack(alignment: .leading, spacing: 8) {
                    Text(BossCatalog.name(boss.kind))
                        .font(.title3.weight(.heavy))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(FocusPalette.surfaceRaised)
                            Capsule()
                                .fill(LinearGradient(colors: [Color.red, Color.orange],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * CGFloat(fraction))
                                .animation(.spring(response: 0.5), value: boss.hp)
                        }
                    }
                    .frame(height: 12)
                    Text("\(boss.hp) / \(boss.maxHP) HP" + (team.isActive ? " · \(team.memberCount) os." : ""))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(boss.defeated ? "Nagroda odebrana: złota skrzynia"
                                       : "Każdy ukończony quest zadaje obrażenia")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .kenneyCard(accent: .red)
    }
}
