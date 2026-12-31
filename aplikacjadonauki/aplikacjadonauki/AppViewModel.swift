import SwiftUI
import Combine
import UserNotifications

@MainActor
final class AppViewModel: ObservableObject {

    // MARK: - Cloud Sync
    private let cloudSync = CloudSyncManager()

    // MARK: - Published state
    @Published var tasks: [CleaningTask] = [] {
        didSet { saveTasks() }
    }
    @Published var experience: Int = 0 {
        didSet { UserDefaults.standard.set(experience, forKey: "experience") }
    }
    @Published var streak: Int = 0 {
        didSet { UserDefaults.standard.set(streak, forKey: "streak") }
    }
    @Published var gold: Int = 0 {
        didSet { UserDefaults.standard.set(gold, forKey: "gold") }
    }
    @Published var playerHP: Int = 100 {
        didSet {
            if playerHP <= 0 {
                playerHP = profile.pets.contains(where: { $0.name.contains("Feniks") }) ? 50 : 100
                streak = 0
                gold = max(0, gold - 50)
            }
            UserDefaults.standard.set(playerHP, forKey: "playerHP")
        }
    }
    @Published var dailyStats: [DailyStats] = [] {
        didSet { saveDailyStats() }
    }
    @Published var weekHistory: [WeekHistory] = [] {
        didSet { saveWeekHistory() }
    }
    @Published var lastResetDate: Date = Date() {
        didSet { UserDefaults.standard.set(lastResetDate, forKey: "lastResetDate") }
    }
    @Published var lastDailyReset: Date = Date() {
        didSet { UserDefaults.standard.set(lastDailyReset, forKey: "lastDailyReset") }
    }
    @Published var achievements: [Achievement] = Achievement.all {
        didSet { saveAchievements() }
    }
    @Published var shopItems: [ShopItem] = ShopItem.defaults {
        didSet { saveShopItems(); HeroCapeState.shared.sync(shopItems) }
    }
    @Published var profile: PlayerProfile = PlayerProfile() {
        didSet { saveProfile() }
    }
    @Published var weeklyChallenge: WeeklyChallenge? = nil {
        didSet { saveWeeklyChallenge() }
    }

    // MARK: - Bannery
    var showWeeklyResetBanner: Bool {
        get { activeBanner == .weeklyReset }
        set { if newValue { enqueueBanner(.weeklyReset) } }
    }
    @Published var showLevelUpBanner: Bool          = false
    @Published var levelUpValue: Int                = 0
    @Published var newlyUnlockedAchievement: Achievement? = nil

    // MARK: - Kolejka bannerow (Etap 2)
    enum BannerEvent: Equatable { case achievement, challengeCompleted, dailyPenalty, weeklyReset }
    @Published var bannerQueue: [BannerEvent] = []
    @Published var activeBanner: BannerEvent? = nil

    func enqueueBanner(_ event: BannerEvent) {
        if activeBanner != event && !bannerQueue.contains(event) {
            bannerQueue.append(event)
        }
        presentNextBannerIfNeeded()
    }

    func presentNextBannerIfNeeded() {
        guard activeBanner == nil, !bannerQueue.isEmpty else { return }
        let next = bannerQueue.removeFirst()
        withAnimation { activeBanner = next }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            withAnimation { self.activeBanner = nil }
            self.presentNextBannerIfNeeded()
        }
    }
    var showDailyPenaltyBanner: Bool {
        get { activeBanner == .dailyPenalty }
        set { if newValue { enqueueBanner(.dailyPenalty) } }
    }
    @Published var dailyPenaltyAmount: Int          = 0

    // MARK: - Daily Wheel
    @Published var wheelReward: WheelReward? = nil
    @Published var showWheel: Bool = false

    // MARK: - Focus Timer
    @Published var focusTimerActive: Bool       = false
    @Published var focusTimeElapsed: TimeInterval = 0
    private var focusStartTime: Date            = Date()
    private var focusTimerCancellable: AnyCancellable?

    // MARK: - Chaos Mode
    @Published var chaosModeActive: Bool = false

    // MARK: - Mood
    @Published var currentMood: MoodLevel? = nil

    // MARK: - Combo
    @Published var comboCount: Int      = 0
    @Published var isInComboState: Bool = false

    // MARK: - Flashes
    @Published var showDoubleGoldFlash: Bool = false
    @Published var showTripleXPFlash: Bool   = false

    // MARK: - Pet Expedition
    @Published var lastClaimedExpeditionReward: String? = nil
    @Published var showExpeditionRewardBanner: Bool     = false

    // MARK: - XP Thresholds
    private static let xpThresholds: [Int] = [
        0, 400, 850, 1350, 1900, 2500, 3150, 3850, 4600, 5400, 6250, 7150, 8100, 9100, 10150, 11250, 12400, 13600, 14850, 16150, 17500, 18900, 20350, 21850, 23400, 25000, 26650, 28350, 30100, 31900
    ]

    // MARK: - Computed
    var level: Int {
        let t = AppViewModel.xpThresholds
        for i in stride(from: t.count - 1, through: 0, by: -1) {
            if experience >= t[i] { return i + 1 }
        }
        return 1
    }

    var isMasterLevel: Bool  { level >= 30 }
    var xpForNextLevel: Int {
        guard !isMasterLevel else { return 0 }
        let t = AppViewModel.xpThresholds
        return t[level] - t[level - 1]
    }
    var levelProgress: Double {
        guard !isMasterLevel else { return 1.0 }
        let t = AppViewModel.xpThresholds
        let base   = t[level - 1]
        let needed = t[level] - base
        return min(1.0, Double(experience - base) / Double(needed))
    }

    var weekNumber: Int             { Calendar.current.component(.weekOfYear, from: lastResetDate) }
    var pendingTasks: [CleaningTask] { tasks.filter { !$0.isDone } }
    var randomTask: CleaningTask?   { pendingTasks.randomElement() }
    var unlockedAchievements: [Achievement] { achievements.filter { $0.isUnlocked } }
    var equippedItems: [InventoryItem]      { profile.inventory.filter { $0.isEquipped } }
    var activePets: [Pet]                   { profile.pets }
    var hasSpunWheelToday: Bool             { profile.dailyWheelLastSpin?.isToday ?? false }

    var hasTurboClean:  Bool { skillActive("TurboClean") }
    var hasGoldRush:    Bool { skillActive("GoldRush") }
    var hasFocusMaster: Bool { skillActive("FocusMaster") }
    var hasIronWill:    Bool { skillActive("IronWill") }
    var hasLuckyStrike: Bool { skillActive("LuckyStrike") }
    var hasGoldenArmor: Bool { shopItems.contains { $0.id == PremiumShopIDs.goldenArmor && $0.isPurchased } }
    var hasCrystalOrb: Bool { shopItems.contains { $0.id == PremiumShopIDs.crystalOrb && $0.isPurchased } }

    // MARK: - Limity wersji darmowej
    static let freeInventorySlots = 8
    var inventorySlotsLimit: Int {
        PremiumStore.shared.isPremium ? Int.max : AppViewModel.freeInventorySlots
    }
    var canAddInventoryItem: Bool { profile.inventory.count < inventorySlotsLimit }

    static let freeRoomsLimit = 3
    var roomsLimit: Int { PremiumStore.shared.isPremium ? Int.max : AppViewModel.freeRoomsLimit }
    var canAddRoom: Bool { profile.rooms.count < roomsLimit }

    static let freeEquipmentSlots = 10
    var equipmentSlotsLimit: Int { PremiumStore.shared.isPremium ? Int.max : AppViewModel.freeEquipmentSlots }
    var canAddEquipmentItem: Bool { EquipmentStore.shared.owned.count < equipmentSlotsLimit }

    @discardableResult
    func addRoom(name: String, icon: String = "house.fill") -> Bool {
        guard canAddRoom else { return false }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return false }
        profile.rooms.append(Room(name: String(clean.prefix(20)), icon: icon))
        saveToCloud()
        return true
    }

    func removeRoom(_ room: Room) {
        profile.rooms.removeAll { $0.id == room.id }
        saveToCloud()
    }

    // MARK: - Today Stats
    var todayTasksCompleted: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return dailyStats
            .filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
            .reduce(0) { $0 + $1.tasksCompleted }
    }
    var todayTotalTasks: Int { tasks.filter { $0.frequency == .daily }.count }

    // MARK: - Init
    private var dailyResetCancellable: AnyCancellable?

    init() {
        loadTasks()
        experience  = UserDefaults.standard.integer(forKey: "experience")
        streak      = UserDefaults.standard.integer(forKey: "streak")
        gold        = UserDefaults.standard.integer(forKey: "gold")
        playerHP    = UserDefaults.standard.integer(forKey: "playerHP")
        if playerHP <= 0 { playerHP = 100 }
        lastResetDate  = UserDefaults.standard.object(forKey: "lastResetDate")  as? Date ?? Date()
        lastDailyReset = UserDefaults.standard.object(forKey: "lastDailyReset") as? Date ?? Date()
        loadDailyStats()
        loadWeekHistory()
        loadAchievements()
        loadShopItems()
        loadProfile()
        loadWeeklyChallenge()
        checkWeeklyReset()
        refreshWeeklyChallenge()
        setupDailyResetCheck()
        expireSkills()
        loadFromCloud()
        requestNotificationPermission()
    }

    // MARK: - Toggle zadania
    func toggle(task: CleaningTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        let wasAlreadyDone = tasks[idx].isDone
        tasks[idx].isDone.toggle()

        if !wasAlreadyDone {
            tasks[idx].lastCompleted = Date()
            let oldLevel = level

            let baseExp  = tasks[idx].exp
            let baseGold = tasks[idx].gold

            let (classExp, classGold) = applyClassBonuses(baseExp: baseExp, baseGold: baseGold, task: tasks[idx])

            let xpMultiplier   = profile.hasActiveDoubleXP  ? 2.0 : 1.0
            let goldMultiplier = profile.hasActiveGoldBoost ? 1.5 : 1.0

            var finalExp  = Int(Double(classExp)  * xpMultiplier)
            var finalGold = Int(Double(classGold) * goldMultiplier)

            if isInComboState {
                let comboMultiplier = 1.0 + Double(min(comboCount, 7)) * 0.10
                finalExp  = Int(Double(finalExp)  * comboMultiplier)
                finalGold = Int(Double(finalGold) * comboMultiplier)
            }

            if hasTurboClean  { finalExp  = Int(Double(finalExp)  * 1.5) }
            if hasGoldRush    { finalGold = Int(Double(finalGold) * 1.5) }
            if hasCrystalOrb  { finalGold += max(1, finalGold / 10) }
            if equippedItems.contains(where: { $0.name == "Złoty Mop" }) { finalExp = Int(Double(finalExp) * 1.25) }

            if hasLuckyStrike && Double.random(in: 0...1) < 0.10 {
                finalExp *= 3
                DispatchQueue.main.async {
                    withAnimation { self.showTripleXPFlash = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { self.showTripleXPFlash = false }
                    }
                }
            }

            let expBefore  = experience
            let goldBefore = gold
            experience += finalExp
            gold       += finalGold

            let petBonus = activePets.reduce(0) { $0 + $1.bonusXP }
            if petBonus > 0 { experience += petBonus }

            let dex  = profile.stats[.dexterity,     default: 1]
            let int_ = profile.stats[.intelligence,  default: 1]
            if dex  > 5 { experience += finalExp / 4 }
            if int_ > 5 { experience += finalExp / 4 }

            tasks[idx].awardedExp  = experience - expBefore
            tasks[idx].awardedGold = gold - goldBefore
            recordDailyStat(exp: finalExp)
            updateProfile(for: tasks[idx])
            RPGProgress.shared.registerCompletion(category: tasks[idx].category)
            updateChallenge(for: tasks[idx])
            updateComboState()

            let newLevel = level
            if newLevel > oldLevel && newLevel > (profile.highestLevel ?? 1) {
                profile.highestLevel = newLevel
                levelUpValue = newLevel
                grantLevelUpPoints()
                withAnimation { showLevelUpBanner = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    withAnimation { self.showLevelUpBanner = false }
                }
                scheduleLevelUpNotification(newLevel: newLevel)
            }

            EquipmentStore.shared.questDrop(task: tasks[idx], vm: self)
            checkAchievements()
        } else {
            tasks[idx].lastCompleted = nil
            experience = max(0, experience - (tasks[idx].awardedExp  ?? tasks[idx].exp))
            gold       = max(0, gold       - (tasks[idx].awardedGold ?? tasks[idx].gold))
            tasks[idx].awardedExp  = nil
            tasks[idx].awardedGold = nil
            profile.decrement(category: tasks[idx].category)
            RPGProgress.shared.unregisterCompletion(category: tasks[idx].category)
            profile.totalGoldEarned = max(0, profile.totalGoldEarned - tasks[idx].gold)
            let key = "stat.progress.\(tasks[idx].category.rawValue)"
            let progress = UserDefaults.standard.integer(forKey: key)
            if progress > 0 {
                UserDefaults.standard.set(progress - 1, forKey: key)
            }
            if progress > 0 && progress % 10 == 0 {
                for stat in tasks[idx].category.statType {
                    profile.stats[stat, default: 1] = max(1, profile.stats[stat, default: 1] - 1)
                }
            }
            if var ch = weeklyChallenge, !ch.isCompleted, ch.category == tasks[idx].category {
                ch.currentCount = max(0, ch.currentCount - 1)
                weeklyChallenge = ch
            }
            if !profile.hasSkipPenalty { playerHP -= hasGoldenArmor ? 1 : 2 }
            updateComboState()
        }

        NudgePlanner.shared.refresh(vm: self, force: true)
        saveToCloud()
    }

    // MARK: - Class Bonuses
    func applyClassBonuses(baseExp: Int, baseGold: Int, task: CleaningTask) -> (exp: Int, gold: Int) {
        var exp  = baseExp
        var gold = baseGold

        switch profile.playerClass {
        case .warrior:
            if [.kitchen, .fitness].contains(task.category) { exp = Int(Double(exp) * 1.20) }
        case .mage:
            if [.focus, .bedroom].contains(task.category)   { exp = Int(Double(exp) * 1.30) }
        case .rogue:
            if Double.random(in: 0...1) < 0.15 {
                gold *= 2
                DispatchQueue.main.async {
                    withAnimation { self.showDoubleGoldFlash = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        withAnimation { self.showDoubleGoldFlash = false }
                    }
                }
            }
        case .cleric:
            if [.health, .fitness].contains(task.category) { playerHP = min(100, playerHP + 2) }
        case .ranger:
            if streak >= 3 {
                exp  = Int(Double(exp)  * 1.10)
                gold = Int(Double(gold) * 1.10)
            }
        }

        switch profile.race {
        case .human?:
            exp  = Int(Double(exp)  * 1.05)
            gold = Int(Double(gold) * 1.05)
        case .elf?:
            if task.category == .focus { exp = Int(Double(exp) * 1.15) }
        case .dwarf?:
            if task.category == .kitchen { gold = Int(Double(gold) * 1.15) }
        case .orc?:
            if task.category == .fitness { exp = Int(Double(exp) * 1.15) }
        case .triton?:
            gold = Int(Double(gold) * 1.10)
        case nil:
            break
        }

        let gear = EquipmentStore.shared.bonuses(for: profile.playerClass)
        if gear.xp > 0 { exp = Int(Double(exp) * (1 + gear.xp)) }
        if gear.gold > 0 { gold = Int(Double(gold) * (1 + gear.gold)) }

        let rpgXP = RPGProgress.shared.xpMultiplier(for: task.category, streak: streak)
        let rpgGold = RPGProgress.shared.goldMultiplier(for: task.category)
        exp = Int(Double(exp) * rpgXP)
        gold = Int(Double(gold) * rpgGold)
        if rpgXP > 1.0 || rpgGold > 1.0 { RPGProgress.shared.pendingFury = false }

        return (exp, gold)
    }

    // MARK: - HP Penalty
    func hpPenaltyForMissedTask() -> Int {
        let base: Int
        switch profile.playerClass {
        case .warrior: base = 3
        case .cleric:  base = 2
        default:       base = 5
        }
        let reduced = max(1, base - profile.stats[.willpower, default: 1] / 5)
        let withWill = hasIronWill ? max(1, reduced / 2) : reduced
        let armorFactor = hasGoldenArmor ? 0.5 : 1.0
        return max(1, Int((Double(withWill) * RPGProgress.shared.hpPenaltyMultiplier * armorFactor).rounded()))
    }

    // MARK: - Combo State
    private func updateComboState() {
        let recentCount = tasks.filter { task in
            guard let completed = task.lastCompleted else { return false }
            return Date().timeIntervalSince(completed) < 3600
        }.count
        comboCount    = recentCount
        isInComboState = recentCount >= 3
    }

    // MARK: - Daily Wheel
    func spinWheel() {
        guard !hasSpunWheelToday else { return }
        let reward = WheelReward.allCases.randomElement()!
        wheelReward = reward
        profile.dailyWheelLastSpin = Date()
        applyWheelReward(reward)
        saveToCloud()
        withAnimation { showWheel = true }
    }

    private func applyWheelReward(_ reward: WheelReward) {
        switch reward {
        case .doubleXP:    profile.activeBoosts["doubleXP"]    = Date().addingTimeInterval(86400)
        case .freePotion:  giveFreePotion()
        case .goldBoost:   profile.activeBoosts["goldBoost"]   = Date().addingTimeInterval(86400)
        case .skipPenalty: profile.activeBoosts["skipPenalty"] = Date().addingTimeInterval(86400)
        case .streakSaver: streak += 1
        case .mysteryBox:  mysteryBoxReward()
        }
    }

    private func giveFreePotion()   { playerHP = min(100, playerHP + 30) }
    private func mysteryBoxReward() { gold += [50, 100, 200].randomElement()! }

    // MARK: - Focus Timer
    func startFocusTimer() {
        focusTimerActive  = true
        focusStartTime    = Date()
        focusTimeElapsed  = 0
        focusTimerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                self.focusTimeElapsed = Date().timeIntervalSince(self.focusStartTime)
            }
    }

    func stopFocusTimer() {
        guard focusTimerActive else { return }
        focusTimerCancellable?.cancel()
        focusTimerCancellable = nil
        let duration = Date().timeIntervalSince(focusStartTime)
        let session  = FocusSession(startTime: focusStartTime, duration: duration, completedTasks: 0)
        profile.focusSessions.append(session)
        focusTimerActive = false

        if duration >= 600 {
            let clockBonus = profile.inventory.contains(where: { $0.name == "Zegar Fokusa" }) ? 10 : 0
            let timerXP = (hasFocusMaster ? 30 : 20) + clockBonus
            experience += timerXP
            checkAchievements()
        }
        saveToCloud()
    }

    // MARK: - Chaos Mode
    private var chaosTasks: [CleaningTask] = [
        CleaningTask(title: "1 min sprzątania",     category: .general,  difficulty: .easy),
        CleaningTask(title: "Wypij szklankę wody",  category: .health,   difficulty: .easy),
        CleaningTask(title: "Rozciągnij się 30s",   category: .fitness,  difficulty: .easy),
        CleaningTask(title: "Odpisz 1 wiadomość",   category: .general,  difficulty: .easy),
    ]

    func activateChaosMode() {
        let existingTitles = Set(tasks.map { $0.title })
        let newTasks = chaosTasks.filter { !existingTitles.contains($0.title) }
        tasks.append(contentsOf: newTasks)
        chaosModeActive = true
        profile.chaosBusterMode = true
        saveToCloud()
    }

    func deactivateChaosMode() {
        let chaosTitles = Set(chaosTasks.map { $0.title })
        tasks.removeAll { chaosTitles.contains($0.title) && !$0.isCustom }
        chaosModeActive = false
        profile.chaosBusterMode = false
        saveToCloud()
    }

    func toggleChaosMode() { chaosModeActive ? deactivateChaosMode() : activateChaosMode() }

    // MARK: - Mood Tracker
    func logMood(_ mood: MoodLevel) {
        currentMood = mood
        profile.moodHistory.append(mood)
        saveToCloud()
    }

    // MARK: - Crafting
    func craftRecipe(_ recipe: CraftRecipe) -> Bool {
        let available = recipe.ingredients.allSatisfy { id in
            shopItems.contains { $0.id.uuidString == id && $0.isPurchased }
        }
        guard available, gold >= recipe.resultCost else { return false }
        let producesItem = !recipe.name.contains("HP") && !recipe.name.contains("XP")
        guard !producesItem || canAddInventoryItem else { return false }
        gold -= recipe.resultCost
        if recipe.name.contains("HP") { playerHP = 100 }
        else if recipe.name.contains("XP") { profile.activeBoosts["doubleXP"] = Date().addingTimeInterval(86400) }
        else { profile.inventory.append(InventoryItem(name: recipe.name, icon: recipe.resultIcon, description: "Wytworzone w kuźni")) }
        checkAchievements()
        saveToCloud()
        return true
    }

    // MARK: - Stats System
    func allocatePoint(to stat: PlayerStat) {
        guard profile.pointsToAllocate > 0 else { return }
        profile.stats[stat, default: 1] += 1
        profile.pointsToAllocate -= 1
        saveProfile()
        saveToCloud()
        checkAchievements()
    }

    private func grantLevelUpPoints() { profile.pointsToAllocate += 1 }

    // MARK: - Daily Reset + Kary
    private func setupDailyResetCheck() {
        dailyResetCancellable = Timer.publish(every: 300, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.checkDailyReset() }
    }

    func checkDailyReset() {
        expireSkills()
        refreshAchievements()
        let today = Calendar.current.startOfDay(for: Date())
        guard !Calendar.current.isDate(today, inSameDayAs: lastDailyReset) else { return }

        let notDoneYesterday = tasks.filter { $0.frequency == .daily && !$0.isDone }
        let wasActiveBefore = !dailyStats.isEmpty
        if wasActiveBefore && !notDoneYesterday.isEmpty && !profile.hasSkipPenalty && !BadDay.wasActive(on: lastDailyReset) {
            let hpPenalty = min(10, notDoneYesterday.count * hpPenaltyForMissedTask())
            dailyPenaltyAmount = hpPenalty
            playerHP -= hpPenalty
            withAnimation { showDailyPenaltyBanner = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                withAnimation { self.showDailyPenaltyBanner = false }
            }
        }

        for idx in tasks.indices where tasks[idx].frequency == .daily {
            tasks[idx].isDone        = false
            tasks[idx].lastCompleted = nil
        }

        comboCount     = 0
        isInComboState = false
        lastDailyReset = today
        saveToCloud()
    }

    // MARK: - Inventory & Pets
    func buyPet(_ petName: String, icon: String = "🐱") {
        guard !profile.pets.contains(where: { $0.name == petName }) else { return }
        let pet = Pet(name: petName, level: 1, hp: 50, icon: icon)
        profile.pets.append(pet)
        checkAchievements()
        saveProfile()
        saveToCloud()
    }

    func feedPet(_ pet: Pet) {
        guard let idx = profile.pets.firstIndex(where: { $0.id == pet.id }),
              gold >= 5 else { return }
        profile.pets[idx].hp += 20
        gold -= 5
        if profile.pets[idx].hp > 100 {
            profile.pets[idx].level += 1
            profile.pets[idx].hp    = 50
        }
        checkAchievements()
        saveToCloud()
    }

    // MARK: - Pet Expedition
    func sendPetOnExpedition(_ pet: Pet) {
        guard let idx = profile.pets.firstIndex(where: { $0.id == pet.id }),
              !profile.pets[idx].isOnExpedition else { return }
        profile.pets[idx].isOnExpedition   = true
        profile.pets[idx].expeditionEndTime = Date().addingTimeInterval(8 * 3600)
        saveProfile()
        saveToCloud()

        let content = UNMutableNotificationContent()
        content.title = L10n.isEnglish
            ? "\(pet.icon) \(L10n.name(pet.name)) is back from an expedition!"
            : "\(pet.icon) \(pet.name) wrócił z wyprawy!"
        content.body = L10n.isEnglish
            ? "Check what they brought back!"
            : "Sprawdź co przyniósł ze świata!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 8 * 3600, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "expedition_\(pet.id)", content: content, trigger: trigger)
        )
    }

    func claimExpeditionReward(_ pet: Pet) {
        guard let idx = profile.pets.firstIndex(where: { $0.id == pet.id }),
              profile.pets[idx].expeditionReady,
              profile.pets[idx].isOnExpedition else { return }

        let roll = Int.random(in: 1...100)
        var rewardDescription = ""

        switch roll {
        case 1...50:
            let goldReward = Int.random(in: 10...30) * max(1, pet.level)
            gold += goldReward
            rewardDescription = L10n.isEnglish ? "+\(goldReward) 🪙 gold" : "+\(goldReward) 🪙 złota"
        case 51...80:
            let expReward = Int.random(in: 20...50) * max(1, pet.level)
            experience += expReward
            rewardDescription = "+\(expReward) ⚡ XP"
        case 81...95:
            profile.activeBoosts["doubleXP"] = Date().addingTimeInterval(7200)
            rewardDescription = "2h 2x XP boost! ⚡"
        case 96...100:
            if canAddInventoryItem {
                let item = InventoryItem(name: "Skarb \(pet.name)", icon: "gift.fill",
                                         description: "Rzadkie znalezisko z wyprawy 🗺️")
                profile.inventory.append(item)
                rewardDescription = L10n.isEnglish
                    ? "Rare item: Treasure \(L10n.name(pet.name))! 🎁"
                    : "Rzadki przedmiot: \(item.name)! 🎁"
            } else {
                let bonus = 100
                gold += bonus
                rewardDescription = L10n.isEnglish ? "Inventory full — +\(bonus) 🪙 gold" : "Ekwipunek pełny — +\(bonus) 🪙 złota"
            }
        default: break
        }

        profile.expeditionsCompleted = (profile.expeditionsCompleted ?? 0) + 1
        profile.pets[idx].isOnExpedition    = false
        profile.pets[idx].expeditionEndTime = nil
        lastClaimedExpeditionReward          = rewardDescription

        withAnimation { showExpeditionRewardBanner = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            withAnimation { self.showExpeditionRewardBanner = false }
        }

        saveProfile()
        checkAchievements()
        saveToCloud()
    }

    func equipItem(_ item: InventoryItem) {
        for i in profile.inventory.indices { profile.inventory[i].isEquipped = false }
        if let idx = profile.inventory.firstIndex(where: { $0.id == item.id }) {
            profile.inventory[idx].isEquipped = true
        }
        saveToCloud()
    }

    static let skillDuration: TimeInterval = 24 * 3600
    static let skillNames = ["TurboClean", "GoldRush", "FocusMaster", "IronWill", "LuckyStrike"]

    func skillActive(_ name: String) -> Bool {
        profile.skills.contains(name) && (profile.activeBoosts[name] ?? .distantPast) > Date()
    }

    /// Skille działają 24 godziny. Po wygaśnięciu znikają i można je kupić ponownie.
    func expireSkills() {
        let now = Date()
        for name in Self.skillNames {
            if profile.skills.contains(name) {
                if let expiry = profile.activeBoosts[name] {
                    guard expiry <= now else { continue }
                    profile.skills.remove(name)
                    profile.activeBoosts[name] = nil
                } else {
                    profile.activeBoosts[name] = now.addingTimeInterval(Self.skillDuration)
                    continue
                }
            }
            if let idx = shopItems.firstIndex(where: { $0.category == .skill && $0.title.contains(name) && $0.isPurchased }) {
                shopItems[idx].isPurchased = false
            }
        }
    }

    func unlockSkill(_ skillName: String) {
        profile.skills.insert(skillName)
        profile.activeBoosts[skillName] = Date().addingTimeInterval(Self.skillDuration)
        checkAchievements()
        saveToCloud()
    }

    // MARK: - Avatar
    func equipAvatar(item: AvatarItem) {
        profile.equippedAvatar[item.layer] = item
        checkAchievements()
        saveToCloud()
    }

    func unequipAvatar(layer: AvatarLayer) {
        if layer == .body { return } // ciała nie można zdjąć
        profile.equippedAvatar.removeValue(forKey: layer)
        saveToCloud()
    }

    // MARK: - Profil
    private func updateProfile(for task: CleaningTask) {
        profile.totalGoldEarned     += task.gold
        profile.increment(category: task.category)
        let key = "stat.progress.\(task.category.rawValue)"
        let progress = UserDefaults.standard.integer(forKey: key) + 1
        UserDefaults.standard.set(progress, forKey: key)
        if progress % 10 == 0 {
            for stat in task.category.statType {
                profile.stats[stat, default: 1] = min(10, profile.stats[stat, default: 1] + 1)
            }
        }
    }

    /// Tworzy bohatera. Imię, rasa i klasa są potem zablokowane.
    func createCharacter(name: String, race: PlayerRace, playerClass: PlayerClass,
                         skin: String, hair: String, hairColor: String,
                         gender: PlayerGender = .female) {
        guard profile.characterCreated != true else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.name = clean.isEmpty ? (L10n.isEnglish ? "Cleaner" : "Sprzątacz") : String(clean.prefix(16))
        profile.race = race
        profile.playerClass = playerClass
        profile.gender = gender
        UserDefaults.standard.set(gender.rawValue, forKey: "player.gender")
        profile.characterCreated = true
        profile.equippedAvatar[.body] = AvatarItem(name: "Ciało", layer: .body, symbol: "person.fill", colorName: skin)
        profile.equippedAvatar[.hair] = AvatarItem(name: hair, layer: .hair, symbol: "comb.fill", colorName: hairColor)
        profile.stats[playerClass.bonusStat, default: 1] += 1
        profile.stats[race.bonusStat, default: 1] += 1
        saveProfile()
        saveToCloud()
    }

    /// Dokończenie postaci dla konta sprzed kreatora. Klasa, poziom i postęp zostają bez zmian.
    func finalizeExistingCharacter(name: String, race: PlayerRace,
                                   skin: String, hair: String, hairColor: String,
                                   gender: PlayerGender = .female) {
        guard profile.characterCreated != true else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty { profile.name = String(clean.prefix(16)) }
        if profile.race != race { profile.stats[race.bonusStat, default: 1] += 1 }
        profile.race = race
        profile.gender = gender
        UserDefaults.standard.set(gender.rawValue, forKey: "player.gender")
        profile.characterCreated = true
        profile.equippedAvatar[.body] = AvatarItem(name: "Ciało", layer: .body, symbol: "person.fill", colorName: skin)
        profile.equippedAvatar[.hair] = AvatarItem(name: hair, layer: .hair, symbol: "comb.fill", colorName: hairColor)
        saveProfile()
        saveToCloud()
    }

    /// Zmiana wyglądu po utworzeniu postaci. Imię, rasa i klasa pozostają zablokowane.
    func updateAppearance(skin: String, hair: String, hairColor: String,
                          gender: PlayerGender? = nil) {
        if let gender {
            profile.gender = gender
            UserDefaults.standard.set(gender.rawValue, forKey: "player.gender")
        }
        profile.equippedAvatar[.body] = AvatarItem(name: "Ciało", layer: .body,
                                                   symbol: "person.fill", colorName: skin)
        profile.equippedAvatar[.hair] = AvatarItem(name: hair, layer: .hair,
                                                   symbol: "comb.fill", colorName: hairColor)
        saveProfile()
        saveToCloud()
    }

    func updatePlayerName(_ name: String) {
        guard profile.characterCreated != true else { return }
        profile.name = name
        saveToCloud()
    }
    func updatePlayerAvatar(_ emoji: String){ profile.avatarEmoji  = emoji; saveToCloud() }

    // MARK: - Wyzwanie tygodniowe
    func refreshWeeklyChallenge() {
        let current = Calendar.current.component(.weekOfYear, from: Date())
        if weeklyChallenge == nil || weeklyChallenge?.weekNumber != current {
            weeklyChallenge = WeeklyChallenge.generate(for: current)
        }
    }

    private func updateChallenge(for task: CleaningTask) {
        guard var challenge = weeklyChallenge, !challenge.isCompleted else { return }
        if task.category == challenge.category {
            challenge.currentCount += 1
            weeklyChallenge = challenge
            if challenge.isCompleted {
                let bonusXP = Int(Double(task.exp) * challenge.bonusXPMultiplier)
                experience += bonusXP
                gold       += challenge.bonusGold
                profile.challengesCompleted += 1
                enqueueBanner(.challengeCompleted)
                checkAchievements()
            }
        }
    }

    // MARK: - Sklep
    @Published var lastShopError: String?

    @discardableResult
    func buyItem(_ item: ShopItem) -> Bool {
        let premiumTitles = ["Feniks", "Smok", "FocusMaster", "Złoty Eliksir"]
        if !PremiumStore.shared.isPremium,
           premiumTitles.contains(where: { item.title.contains($0) }) {
            lastShopError = L10n.isEnglish ? "This item is available in the full version." : "Ten przedmiot jest dostępny w wersji Premium."
            return false
        }
        guard gold >= item.cost else {
            lastShopError = L10n.isEnglish
                ? "Not enough gold. You need \(item.cost), you have \(gold)."
                : "Za mało złota. Potrzebujesz \(item.cost), masz \(gold)."
            return false
        }
        gold -= item.cost
        if let idx = shopItems.firstIndex(where: { $0.id == item.id }) {
            shopItems[idx].isPurchased = true
        }

        if item.isCustom {
            checkAchievements()
            saveToCloud()
            return true
        }

        // Pety
        if item.title.contains("Kot")    { buyPet("Kot Sprzątacz",    icon: "🐱") }
        if item.title.contains("Pies")   { buyPet("Pies Porządkowy",  icon: "🐶") }
        if item.title.contains("Sowa")   { buyPet("Sowa Mądrości",    icon: "🦉") }
        if item.title.contains("Smok")   { buyPet("Smok Motywacji",   icon: "🐉") }
        if item.title.contains("Feniks") { buyPet("Feniks Odrodzenia",icon: "🦅") }

        // Skille
        if item.title.contains("TurboClean")  { unlockSkill("TurboClean") }
        if item.title.contains("GoldRush")    { unlockSkill("GoldRush") }
        if item.title.contains("FocusMaster") { unlockSkill("FocusMaster") }
        if item.title.contains("IronWill")    { unlockSkill("IronWill") }
        if item.title.contains("LuckyStrike") { unlockSkill("LuckyStrike") }

        // Eliksiry
        if item.title.contains("Potion HP")      { playerHP = min(100, playerHP + 30) }
        if item.title.contains("HP Max")         { playerHP = 100 }
        if item.title.contains("Eliksir Streak") { streak += 1 }
        if item.title.contains("XP x2")          { profile.activeBoosts["doubleXP"]  = Date().addingTimeInterval(86400) }
        if item.title.contains("Złoty Eliksir")  { profile.activeBoosts["goldBoost"] = Date().addingTimeInterval(86400) }

        // Przedmioty
        if item.title.contains("Złoty Mop") {
            profile.inventory.append(InventoryItem(name: "Złoty Mop",       icon: "sparkles",     description: "+25% XP bonus"))
        }
        if item.title.contains("Plecak") {
            profile.inventory.append(InventoryItem(name: "Plecak Bohatera", icon: "backpack.fill", description: "+1 slot ekwipunku"))
        }
        if item.title.contains("Zegar") {
            profile.inventory.append(InventoryItem(name: "Zegar Fokusa",    icon: "timer",         description: "+10 XP z każdej sesji"))
        }

        // Przedmioty premium
        if item.id == PremiumShopIDs.dragonEgg { hatchDragonEgg() }

        // Ubrania awatara — automatyczne wyposażenie po zakupie
        if item.category == .avatar {
            if let avatarItem = AvatarItem.allItems.first(where: { $0.shopItemId == item.id }) {
                equipAvatar(item: avatarItem)
            }
        }

        checkAchievements()
        saveToCloud()
        return true
    }

    private func hatchDragonEgg() {
        if let idx = profile.pets.firstIndex(where: { $0.name.contains("Smok") }) {
            profile.pets[idx].level += 1
            GameStore.shared.showToast(L10n.isEnglish
                ? "Your dragon reached level \(profile.pets[idx].level)!"
                : "Twój smok awansował na poziom \(profile.pets[idx].level)!")
        } else {
            buyPet("Smok Motywacji", icon: "🐉")
            GameStore.shared.showToast(L10n.isEnglish ? "The dragon egg hatched!" : "Smocze jajo się wykluło!")
        }
    }

    func addCustomShopItem(title: String, icon: String, cost: Int) {
        let item = ShopItem(title: title, icon: icon, cost: cost, isCustom: true)
        shopItems.append(item)
        saveToCloud()
    }

    func resetShopItem(_ item: ShopItem) {
        guard let idx = shopItems.firstIndex(where: { $0.id == item.id }) else { return }
        shopItems[idx].isPurchased = false
        saveToCloud()
    }

    // MARK: - Własne zadania
    func addCustomTask(title: String, category: TaskCategory,
                       difficulty: TaskDifficulty, frequency: TaskFrequency = .daily) {
        let task = CleaningTask(title: title, category: category,
                                difficulty: difficulty, frequency: frequency, isCustom: true)
        tasks.append(task)
        checkAchievements()
        saveToCloud()
    }

    func deleteTask(at offsets: IndexSet, in filtered: [CleaningTask]) {
        let idsToDelete = offsets.map { filtered[$0].id }
        tasks.removeAll { idsToDelete.contains($0.id) && $0.isCustom }
        saveToCloud()
    }

    // MARK: - Osiągnięcia
    func refreshAchievements() { checkAchievements() }

    private func checkAchievements() {
        var updated = achievements
        for a in Achievement.all where !updated.contains(where: { $0.id == a.id }) { updated.append(a) }

        func unlock(_ id: String) {
            guard let idx = updated.firstIndex(where: { $0.id == id }),
                  !updated[idx].isUnlocked else { return }
            updated[idx].isUnlocked   = true
            updated[idx].unlockedDate = Date()
            let unlocked = updated[idx]
            DispatchQueue.main.async {
                self.experience += unlocked.xpReward
                self.newlyUnlockedAchievement = unlocked
                self.enqueueBanner(.achievement)
                self.scheduleAchievementNotification(achievement: unlocked)
            }
        }

        if profile.totalTasksCompleted >= 1   { unlock("first_task") }
        if profile.totalTasksCompleted >= 50  { unlock("tasks_50") }
        if profile.totalTasksCompleted >= 100 { unlock("tasks_100") }
        if profile.totalTasksCompleted >= 250 { unlock("tasks_250") }
        if streak >= 4  { unlock("streak_4") }
        if streak >= 7  { unlock("streak_7") }
        if streak >= 12 { unlock("streak_12") }
        if level >= 5   { unlock("level_5") }
        if isMasterLevel { unlock("master") }
        if profile.kitchenTasksCompleted  >= 20 { unlock("kitchen_20") }
        if profile.bathroomTasksCompleted >= 20 { unlock("bathroom_20") }
        if profile.healthTasksCompleted   >= 20 { unlock("health_hero") }
        if profile.fitnessTasksCompleted  >= 7  { unlock("fitness_freak") }
        if profile.focusTasksCompleted    >= 25 { unlock("focus_god") }
        if profile.financeTasksCompleted  >= 1  { unlock("finance_first") }
        if profile.selfcareTasksCompleted >= 10 { unlock("selfcare_10") }
        if profile.socialTasksCompleted   >= 10 { unlock("social_10") }
        if profile.workTasksCompleted     >= 20 { unlock("work_20") }
        if profile.totalGoldEarned >= 500  { unlock("gold_500") }
        if profile.totalGoldEarned >= 2000 { unlock("gold_2000") }
        if profile.challengesCompleted >= 5 { unlock("challenge_5") }
        if tasks.contains(where: { $0.isCustom }) { unlock("custom_task") }
        if shopItems.contains(where: { $0.isPurchased }) { unlock("shop_first") }
        if !profile.pets.isEmpty { unlock("first_pet") }

        // Pomodoro, ekwipunek, misje bohatera
        if PomodoroStats.total >= 1      { unlock("pomo_first") }
        if PomodoroStats.total >= 10     { unlock("pomo_10") }
        if PomodoroStats.total >= 50     { unlock("pomo_50") }
        if PomodoroStats.todayCount >= 4 { unlock("pomo_series") }
        let gear = EquipmentStore.shared
        if !gear.owned.isEmpty { unlock("gear_first") }
        if EquipSlot.allCases.allSatisfy({ gear.equippedItem($0) != nil }) { unlock("gear_full") }
        if gear.owned.contains(where: { $0.rarity.rawValue >= EquipRarity.rare.rawValue }) { unlock("gear_rare") }
        if gear.owned.contains(where: { $0.rarity == .legendary }) { unlock("gear_legend") }
        var heroDays = UserDefaults.standard.stringArray(forKey: "ach.heroDays") ?? []
        if let s = HeroMissions.shared.state, s.bonusGiven, !heroDays.contains(s.day) {
            heroDays.append(s.day)
            UserDefaults.standard.set(heroDays, forKey: "ach.heroDays")
        }
        if heroDays.count >= 1 { unlock("hero_day_1") }
        if heroDays.count >= 7 { unlock("hero_day_7") }
        if profile.pets.contains(where: { $0.level >= 5 })  { unlock("pet_master") }
        if profile.pets.count >= 3                           { unlock("pet_collector") }
        if profile.stats.values.contains(where: { $0 >= 10 }) { unlock("stats_max") }
        if profile.skills.count >= 3 { unlock("skill_master") }
        if profile.inventory.count >= 5 { unlock("inventory_full") }
        if profile.focusSessions.count >= 25 { unlock("focus_god") }
        if comboCount >= 5  { unlock("combo_5") }
        if comboCount >= 10 { unlock("combo_10") }
        if (profile.expeditionsCompleted ?? 0) >= 1 { unlock("explorer") }

        let weeklyTasks  = tasks.filter { $0.frequency == .weekly }
        let monthlyTasks = tasks.filter { $0.frequency == .monthly }
        if !weeklyTasks.isEmpty  && weeklyTasks.allSatisfy(\.isDone)  { unlock("all_weekly") }
        if !monthlyTasks.isEmpty && monthlyTasks.allSatisfy(\.isDone) { unlock("all_monthly") }

        // Avatar achievements
        let equippedCount = profile.equippedAvatar.keys.filter { $0 != .body }.count
        if equippedCount >= 3 { unlock("avatar_dressed") }
        if profile.equippedAvatar[.hat]?.shopItemId == AvatarShopIDs.crown { unlock("avatar_crown") }

        achievements = updated
    }

    // MARK: - Weekly Reset
    func checkWeeklyReset() {
        let calendar = Calendar.current
        guard let nextMonday = calendar.nextDate(
            after: lastResetDate,
            matching: DateComponents(hour: 0, minute: 0, weekday: 2),
            matchingPolicy: .nextTime
        ) else { return }

        if Date() >= nextMonday {
            archiveCurrentWeek()
            for idx in tasks.indices { tasks[idx].isDone = false }
            updateStreak()
            lastResetDate = Date()
            refreshWeeklyChallenge()
            withAnimation { showWeeklyResetBanner = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                withAnimation { self.showWeeklyResetBanner = false }
            }
            saveToCloud()
        }
    }

    private func archiveCurrentWeek() {
        let weekStats = dailyStats.filter {
            Calendar.current.isDate($0.date, equalTo: lastResetDate, toGranularity: .weekOfYear)
        }
        guard !weekStats.isEmpty else { return }
        let entry = WeekHistory(
            weekNumber: weekNumber,
            startDate: lastResetDate,
            tasksCompleted: weekStats.reduce(0) { $0 + $1.tasksCompleted },
            expEarned: weekStats.reduce(0) { $0 + $1.expEarned }
        )
        weekHistory.insert(entry, at: 0)
    }

    private func updateStreak() {
        let completedThisWeek = dailyStats.contains {
            Calendar.current.isDate($0.date, equalTo: lastResetDate, toGranularity: .weekOfYear)
            && $0.tasksCompleted > 0
        }
        if completedThisWeek {
            streak += 1
        } else if !BadDay.wasProtected(week: lastResetDate) {
            streak = 0
        }
        profile.longestStreak = max(profile.longestStreak, streak)
    }

    // MARK: - Stats
    private func recordDailyStat(exp: Int) {
        let today = Calendar.current.startOfDay(for: Date())
        if let idx = dailyStats.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            dailyStats[idx].tasksCompleted += 1
            dailyStats[idx].expEarned      += exp
        } else {
            dailyStats.append(DailyStats(date: today, tasksCompleted: 1, expEarned: exp))
        }
    }

    // MARK: - Reset
    func resetAll() {
        tasks          = CleaningTask.defaults
        experience     = 0
        streak         = 0
        gold           = 0
        playerHP       = 100
        dailyStats     = []
        weekHistory    = []
        lastResetDate  = Date()
        lastDailyReset = Date()
        achievements   = Achievement.all
        shopItems      = ShopItem.defaults
        profile        = PlayerProfile()
        weeklyChallenge = nil
        chaosModeActive = false
        focusTimerActive = false
        comboCount      = 0
        isInComboState  = false
        refreshWeeklyChallenge()
        saveToCloud()
    }

    // MARK: - Cloud Sync
    func loadFromCloud() {
        Task { @MainActor in
            let remote = await cloudSync.load()
            guard let remote else { saveToCloud(); startCloudListener(); return }
            let local  = makePayload()
            let merged = cloudSync.merge(local: local, remote: remote)
            applyPayload(merged)
            ReminderStore.shared.syncAfterCloud(vm: self)
            saveToCloud()
            startCloudListener()
        }
    }

    func startCloudListener() {
        cloudSync.startListening { [weak self] remote in
            guard let self else { return }
            DispatchQueue.main.async {
                let local  = self.makePayload()
                let merged = self.cloudSync.merge(local: local, remote: remote)
                self.applyPayload(merged)
                ReminderStore.shared.syncAfterCloud(vm: self)
            }
        }
    }

    func saveToCloud() { cloudSync.save(makePayload()) }

    // Alias dla zgodności z AvatarDressingRoomView
    func saveData() { saveToCloud() }

    private func makePayload() -> SyncPayload {
        SyncPayload(
            tasks: tasks, experience: experience, streak: streak,
            gold: gold, playerHP: playerHP, lastResetDate: lastResetDate,
            lastDailyReset: lastDailyReset, dailyStats: dailyStats,
            weekHistory: weekHistory, achievements: achievements,
            shopItems: shopItems, profile: profile, weeklyChallenge: weeklyChallenge,
            game: GameStore.shared.snapshot()
        )
    }

    private func applyPayload(_ p: SyncPayload) {
        tasks          = p.tasks
        experience     = p.experience
        streak         = p.streak
        gold           = p.gold
        playerHP       = p.playerHP
        lastResetDate  = p.lastResetDate
        lastDailyReset = p.lastDailyReset
        dailyStats     = p.dailyStats
        weekHistory    = p.weekHistory
        achievements   = p.achievements
        shopItems      = p.shopItems
        profile        = p.profile
        weeklyChallenge = p.weeklyChallenge
        if let g = p.game { GameStore.shared.apply(g) }
    }

    // MARK: - Powiadomienia
    func requestNotificationPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }


    private func scheduleLevelUpNotification(newLevel: Int) {
        let content = UNMutableNotificationContent()
        content.title = L10n.name("Awans! 🎉")
        content.body = L10n.isEnglish
            ? "You reached level \(newLevel)! Keep it up!"
            : "Osiągnąłeś poziom \(newLevel)! Tak trzymaj!"
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(
                identifier: "levelup-\(newLevel)", content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )
        )
    }

    private func scheduleAchievementNotification(achievement: Achievement) {
        let content = UNMutableNotificationContent()
        content.title = L10n.isEnglish ? "Achievement! \(achievement.icon)" : "Osiągnięcie! \(achievement.icon)"
        content.body  = "\(L10n.name(achievement.title)) — \(achievement.description)"
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(
                identifier: "achievement-\(achievement.id)", content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )
        )
    }

    private func schedulepenaltyNotification(hp: Int) {
        let content = UNMutableNotificationContent()
        content.title = L10n.name("Kara! 💀")
        content.body = L10n.isEnglish
            ? "You missed your daily tasks. You lost \(hp) HP!"
            : "Pominąłeś daily tasks. Straciłeś \(hp) HP!"
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(
                identifier: "penalty-\(Date().timeIntervalSince1970)", content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )
        )
    }

    // MARK: - Persistence
    private func saveTasks() {
        if let d = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(d, forKey: "tasks-v2")
        }
    }
    private func loadTasks() {
        if let d = UserDefaults.standard.data(forKey: "tasks-v2"),
           let v = try? JSONDecoder().decode([CleaningTask].self, from: d) {
            tasks = v
        } else {
            tasks = CleaningTask.defaults
        }
    }
    private func saveDailyStats() {
        if let d = try? JSONEncoder().encode(dailyStats) {
            UserDefaults.standard.set(d, forKey: "dailyStats")
        }
    }
    private func loadDailyStats() {
        if let d = UserDefaults.standard.data(forKey: "dailyStats"),
           let v = try? JSONDecoder().decode([DailyStats].self, from: d) {
            dailyStats = v
        }
    }
    private func saveWeekHistory() {
        if let d = try? JSONEncoder().encode(weekHistory) {
            UserDefaults.standard.set(d, forKey: "weekHistory")
        }
    }
    private func loadWeekHistory() {
        if let d = UserDefaults.standard.data(forKey: "weekHistory"),
           let v = try? JSONDecoder().decode([WeekHistory].self, from: d) {
            weekHistory = v
        }
    }
    private func saveAchievements() {
        if let d = try? JSONEncoder().encode(achievements) {
            UserDefaults.standard.set(d, forKey: "achievements")
        }
    }
    private func loadAchievements() {
        if let d = UserDefaults.standard.data(forKey: "achievements"),
           let v = try? JSONDecoder().decode([Achievement].self, from: d) {
            var merged = v
            for a in Achievement.all where !merged.contains(where: { $0.id == a.id }) { merged.append(a) }
            achievements = merged
        } else {
            achievements = Achievement.all
        }
    }
    private func saveShopItems() {
        if let d = try? JSONEncoder().encode(shopItems) {
            UserDefaults.standard.set(d, forKey: "shopItems")
        }
    }
    private func loadShopItems() {
        if let d = UserDefaults.standard.data(forKey: "shopItems"),
           let v = try? JSONDecoder().decode([ShopItem].self, from: d) {
            shopItems = v
        } else {
            shopItems = ShopItem.defaults
        }
    }
    private func saveProfile() {
        UserDefaults.standard.set(profile.gender.rawValue, forKey: "avatarGender")
        if let d = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(d, forKey: "profile")
        }
    }
    private func loadProfile() {
        if let d = UserDefaults.standard.data(forKey: "profile"),
           let v = try? JSONDecoder().decode(PlayerProfile.self, from: d) {
            profile = v
        }
    }
    private func saveWeeklyChallenge() {
        if let d = try? JSONEncoder().encode(weeklyChallenge) {
            UserDefaults.standard.set(d, forKey: "weeklyChallenge")
        }
    }
    private func loadWeeklyChallenge() {
        if let d = UserDefaults.standard.data(forKey: "weeklyChallenge"),
           let v = try? JSONDecoder().decode(WeeklyChallenge?.self, from: d) {
            weeklyChallenge = v
        }
    }
}


// MARK: - Tryb "zły dzień" (raz w tygodniu)
enum BadDay {
    private static let dayKey = "badday.day"
    private static let weekKey = "badday.week"
    private static let protectedKey = "badday.protectedWeeks"

    static func dayString(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func weekString(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return "\(c.yearForWeekOfYear ?? 0)-W\(c.weekOfYear ?? 0)"
    }

    static var isActiveToday: Bool {
        UserDefaults.standard.string(forKey: dayKey) == dayString(Date())
    }

    static var isAvailable: Bool {
        UserDefaults.standard.string(forKey: weekKey) != weekString(Date())
    }

    @discardableResult
    static func activate() -> Bool {
        guard !isActiveToday, isAvailable else { return false }
        let ud = UserDefaults.standard
        ud.set(dayString(Date()), forKey: dayKey)
        ud.set(weekString(Date()), forKey: weekKey)
        var weeks = ud.stringArray(forKey: protectedKey) ?? []
        let w = weekString(Date())
        if !weeks.contains(w) { weeks.append(w) }
        ud.set(Array(weeks.suffix(8)), forKey: protectedKey)
        return true
    }

    static func cancel() {
        guard isActiveToday else { return }
        let ud = UserDefaults.standard
        let w = weekString(Date())
        ud.removeObject(forKey: dayKey)
        ud.removeObject(forKey: weekKey)
        let weeks = (ud.stringArray(forKey: protectedKey) ?? []).filter { $0 != w }
        ud.set(weeks, forKey: protectedKey)
    }

    static func wasActive(on date: Date) -> Bool {
        UserDefaults.standard.string(forKey: dayKey) == dayString(date)
    }

    static func wasProtected(week date: Date) -> Bool {
        (UserDefaults.standard.stringArray(forKey: protectedKey) ?? []).contains(weekString(date))
    }
}
