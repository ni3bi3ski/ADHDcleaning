import SwiftUI
import Combine
import UserNotifications
import Charts

extension Color {
    /// Appkowe kolory po nazwie (Achievement.color, TaskCategory.colorName)
    static func appColor(named name: String) -> Color {
        switch name {
        case "red":     return .red
        case "orange":  return .orange
        case "yellow":  return .yellow
        case "green":   return .green
        case "mint":    return .mint
        case "teal":    return .teal
        case "cyan":    return .cyan
        case "blue":    return .blue
        case "indigo":  return .indigo
        case "purple":  return .purple
        case "pink":    return .pink
        case "gray":    return .gray
        default:        return .accentColor
        }
    }

    /// Inicjalizator z hex
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        let scanner = Scanner(string: hex)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: "#")
        var value: UInt64 = 0
        guard scanner.scanHexInt64(&value) else { return nil }
        let r = Double((value >> 16) & 0xff) / 255.0
        let g = Double((value >> 8)  & 0xff) / 255.0
        let b = Double(value & 0xff)          / 255.0
        self = Color(red: r, green: g, blue: b)
    }
}

extension TaskFrequency {
    var swiftUIColor: Color {
        switch self {
        case .daily:   return Color.appColor(named: "orange")
        case .weekly:  return Color.appColor(named: "blue")
        case .monthly: return Color.appColor(named: "purple")
        }
    }
}

// NOWE – dla WeeklyChallengeCardView
extension TaskCategory {
    var swiftUIColor: Color {
        Color.appColor(named: colorName)
    }
}

extension Achievement {
    var swiftUIColor: Color {
        Color.appColor(named: color)
    }
}

// MARK: - Design system

struct GameHUD: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    var atTop: Bool = true

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().stroke(accent.opacity(0.2), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: vm.isMasterLevel ? 1 : vm.levelProgress)
                    .stroke(
                        LinearGradient(colors: [accent, accent.opacity(0.6)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: vm.levelProgress)
                Text("\(vm.level)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .contentTransition(.numericText())
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                hudBar(value: Double(vm.playerHP) / 100,
                       color: vm.playerHP < 30 ? .red : .green,
                       icon: "heart.fill",
                       text: "\(vm.playerHP)")
                hudBar(value: vm.isMasterLevel ? 1 : vm.levelProgress,
                       color: .blue,
                       icon: "bolt.fill",
                       text: vm.isMasterLevel ? "MAX" : "\(Int(Double(vm.xpForNextLevel) * vm.levelProgress))/\(vm.xpForNextLevel)")
            }

            hudChip(icon: "🪙", text: "\(vm.gold)", color: .yellow)
                .animation(.snappy, value: vm.gold)
            hudChip(icon: "🔥", text: "\(vm.streak)", color: .orange)
                .animation(.snappy, value: vm.streak)
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: atTop ? Edge.Set.top : Edge.Set.bottom)
        .overlay(alignment: atTop ? Alignment.bottom : Alignment.top) { Divider() }
    }

    private func hudBar(value: Double, color: Color, icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            PixelIconView(kind: icon == "heart.fill" ? .heart : .bolt, size: 16)
                .frame(width: 16)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemFill))
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * CGFloat(max(0, min(1, value))))
                        .animation(.spring(response: 0.5), value: value)
                }
            }
            .frame(height: 8)
            Text(text)
                .font(.system(size: 10, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .trailing)
        }
    }

    private func hudChip(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            PixelIconView(kind: icon == "🪙" ? .coin : .flame, size: 16)
            Text(text)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.14)))
    }
}

struct TitleScreenView: View {
    let name: String
    let level: Int
    let streak: Int
    let onStart: () -> Void

    @State private var appear = false
    @State private var float = false
    @State private var blink = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.07, green: 0.09, blue: 0.25),
                         Color(red: 0.32, green: 0.12, blue: 0.50),
                         Color(red: 0.90, green: 0.40, blue: 0.30)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            SparkleField(color: .white)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()

                Text("🧹")
                    .font(.system(size: 96))
                    .rotationEffect(.degrees(float ? 8 : -8))
                    .offset(y: float ? -10 : 10)
                    .shadow(color: Color.yellow.opacity(0.6), radius: 24)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: float)

                VStack(spacing: 4) {
                    Text("MISTRZ")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .tracking(8)
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text("CZYSTOŚCI")
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.yellow, .orange],
                                                        startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color.orange.opacity(0.6), radius: 12)
                }

                Text("Zamień sprzątanie w grę")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.75))

                Spacer()

                VStack(spacing: 10) {
                    Text("Witaj, \(name)!")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.white)
                    HStack(spacing: 10) {
                        titleChip("⭐️ Poziom \(level)")
                        titleChip("🔥 Seria \(streak) tyg.")
                    }
                }

                Text("DOTKNIJ, ABY ZACZĄĆ")
                    .font(.footnote.weight(.heavy))
                    .tracking(3)
                    .foregroundStyle(Color.white)
                    .opacity(blink ? 1 : 0.35)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: blink)
                    .padding(.bottom, 50)
            }
            .opacity(appear ? 1 : 0)
            .scaleEffect(appear ? 1 : 0.92)
            .animation(.easeOut(duration: 0.8), value: appear)
        }
        .contentShape(Rectangle())
        .onTapGesture { onStart() }
        .onAppear {
            appear = true
            float = true
            blink = true
        }
    }

    private func titleChip(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.bold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.15)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
    }
}

struct PulseRing: View {
    var color: Color
    @State private var animate = false
    var body: some View {
        Circle()
            .stroke(color.opacity(0.55), lineWidth: 3)
            .scaleEffect(animate ? 1.55 : 1)
            .opacity(animate ? 0 : 0.8)
            .animation(.easeOut(duration: 1.8).repeatForever(autoreverses: false), value: animate)
            .onAppear { animate = true }
    }
}

struct SparkleField: View {
    var color: Color
    @State private var on = false

    private struct Spot {
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let delay: Double
    }

    private let spots: [Spot] = [
        Spot(x: 0.10, y: 70,  size: 11, delay: 0.0),
        Spot(x: 0.86, y: 90,  size: 15, delay: 0.4),
        Spot(x: 0.52, y: 58,  size: 9,  delay: 0.8),
        Spot(x: 0.28, y: 170, size: 10, delay: 1.2),
        Spot(x: 0.93, y: 230, size: 9,  delay: 0.2),
        Spot(x: 0.06, y: 290, size: 13, delay: 0.6),
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(spots.indices, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: spots[i].size))
                    .foregroundStyle(color.opacity(0.6))
                    .scaleEffect(on ? 1.2 : 0.55)
                    .opacity(on ? 1 : 0.2)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true).delay(spots[i].delay), value: on)
                    .position(x: geo.size.width * spots[i].x, y: spots[i].y)
            }
        }
        .allowsHitTesting(false)
        .onAppear { on = true }
    }
}

struct MascotView: View {
    let emoji: String
    let message: String
    var accent: Color = .blue
    @State private var bob = false

    var body: some View {
        HStack(spacing: 14) {
            Text(emoji)
                .font(.system(size: 44))
                .offset(y: bob ? -5 : 5)
                .rotationEffect(.degrees(bob ? -5 : 5))
                .animation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true), value: bob)
                .frame(width: 66, height: 66)
                .background(Circle().fill(accent.opacity(0.15)))

            Text(message)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(accent.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(accent.opacity(0.22), lineWidth: 1)
                )
                .animation(.snappy, value: message)
        }
        .onAppear { bob = true }
    }
}

struct GainPop: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let dx: CGFloat
}

private struct GainPopLabel: View {
    let pop: GainPop
    @State private var up = false
    var body: some View {
        Text(pop.text)
            .font(.headline.weight(.heavy))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(pop.color.gradient))
            .shadow(color: pop.color.opacity(0.45), radius: 8, x: 0, y: 4)
            .scaleEffect(up ? 1.1 : 0.8)
            .offset(x: pop.dx, y: up ? -120 : 0)
            .opacity(up ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 1.3)) { up = true }
            }
    }
}

struct GainPopOverlay: View {
    let experience: Int
    let gold: Int
    @State private var pops: [GainPop] = []

    var body: some View {
        ZStack {
            ForEach(pops) { pop in
                GainPopLabel(pop: pop)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: experience) { old, new in
            if new > old { add("+\(new - old) XP", .blue, -62) }
        }
        .onChange(of: gold) { old, new in
            if new > old { add("+\(new - old) 🪙", .orange, 62) }
        }
    }

    private func add(_ text: String, _ color: Color, _ dx: CGFloat) {
        let pop = GainPop(text: text, color: color, dx: dx)
        pops.append(pop)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            pops.removeAll { $0.id == pop.id }
        }
    }
}

struct AppBackground: View {
    var accent: Color = .blue
    @ObservedObject private var game = GameStore.shared
    var body: some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground)
            if game.theme == .fantasy { FantasyBackdrop() }
            PixelSkyScene()
            LinearGradient(
                colors: [accent.opacity(0.24), accent.opacity(0.06), .clear],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 380)
            Circle()
                .fill(accent.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 60)
                .offset(x: 130, y: -110)
        }
        .ignoresSafeArea()
    }
}

struct CardModifier: ViewModifier {
    var accent: Color
    var padding: CGFloat
    @ObservedObject private var game = GameStore.shared
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(game.theme == .fantasy ? Color(red: 0.14, green: 0.10, blue: 0.24).opacity(0.94) : Color(.secondarySystemGroupedBackground))
                    .shadow(color: accent.opacity(0.14), radius: 12, x: 0, y: 5)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(game.theme == .fantasy ? FantasyPalette.gold.opacity(0.6) : accent.opacity(0.18), lineWidth: game.theme == .fantasy ? 1.5 : 1)
            )
    }
}

extension View {
    func card(accent: Color = .gray, padding: CGFloat = 16) -> some View {
        modifier(CardModifier(accent: accent, padding: padding))
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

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

    private init() {
        let d = UserDefaults.standard
        theme = GameTheme(rawValue: d.string(forKey: "game.theme") ?? "") ?? .classic
        sfxOn = d.object(forKey: "game.sfx") as? Bool ?? true
        musicOn = d.object(forKey: "game.music") as? Bool ?? true
        tutorialDone = d.bool(forKey: "game.tutorialDone")
        welcomeChestGiven = d.bool(forKey: "game.welcomeChest")
        chests = d.dictionary(forKey: "game.chests") as? [String: Int] ?? [:]
        claimedCount = d.integer(forKey: "game.claimedCount")
        lastClaim = d.string(forKey: "game.lastClaim") ?? ""
    }

    // MARK: Daty
    private static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    private var todayString: String { Self.dayString(Date()) }
    private var yesterdayString: String {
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

    func showToast(_ text: String) {
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.toast == text { self?.toast = nil }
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

    private static func roll(_ tier: ChestTier, vm: AppViewModel) -> Loot {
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

// MARK: - Pixel grid (skrzynie, maskotka)
struct PixelGridView: View {
    let rows: [String]
    let palette: [Character: Color]
    var size: CGFloat = 64

    var body: some View {
        let cols = max(1, rows.first?.count ?? 1)
        let count = max(1, rows.count)
        let height = size * CGFloat(count) / CGFloat(cols)
        return Canvas { ctx, sz in
            let unit = max(1, floor(min(sz.width / CGFloat(cols), sz.height / CGFloat(count))))
            let ox = (sz.width - unit * CGFloat(cols)) / 2
            let oy = (sz.height - unit * CGFloat(count)) / 2
            for (r, row) in rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard ch != ".", let color = palette[ch] else { continue }
                    let rect = CGRect(x: ox + CGFloat(c) * unit, y: oy + CGFloat(r) * unit, width: unit, height: unit)
                    ctx.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: size, height: height)
    }
}

enum GameSprites {
    static let chestClosed: [String] = [
        "................",
        "..LLLLLLLLLLLL..",
        ".LLLLLLLLLLLLLL.",
        ".LLLLLLLLLLLLLL.",
        ".BBBBBBBBBBBBBB.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".BBBBBBBBBBBBBB.",
        "................",
        "................",
    ]
    static let chestOpen: [String] = [
        "..LLLLLLLLLLLL..",
        "..LBBBBBBBBBBL..",
        "..LLLLLLLLLLLL..",
        "................",
        ".kkkkkkkkkkkkkk.",
        ".kkyyyyyyyyyykk.",
        ".bbbbbbbbbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbggbbbbbb.",
        ".bbbbbbbbbbbbbb.",
        ".BBBBBBBBBBBBBB.",
        "................",
    ]
    static let mascot: [String] = [
        "................",
        ".......bb.......",
        ".......bb.......",
        ".......bb.......",
        ".......bb.......",
        "......BBBB......",
        ".....yyyyyy.....",
        "....yyyyyyyy....",
        "...yyyeyyeyyy...",
        "...yyyyyyyyyy...",
        "...yyyymmyyyy...",
        "..yyyyyyyyyyyy..",
        "..yyyyyyyyyyyy..",
        "..dyyyyyyyyyyd..",
        "..d.dd.dd.dd.d..",
        "................",
    ]
}

struct PixelChestView: View {
    let tier: ChestTier
    var open: Bool = false
    var size: CGFloat = 64

    var body: some View {
        PixelGridView(rows: open ? GameSprites.chestOpen : GameSprites.chestClosed,
                      palette: tier.palette, size: size)
    }
}

struct PixelMascotView: View {
    var size: CGFloat = 96
    @State private var bob = false

    var body: some View {
        PixelGridView(
            rows: GameSprites.mascot,
            palette: ["b": gc(0.55, 0.36, 0.18), "B": gc(0.85, 0.25, 0.25), "y": gc(0.98, 0.82, 0.35),
                      "d": gc(0.86, 0.64, 0.20), "e": gc(0.12, 0.10, 0.15), "m": gc(0.80, 0.30, 0.30)],
            size: size
        )
        .offset(y: bob ? -6 : 4)
        .rotationEffect(.degrees(bob ? -4 : 4))
        .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: bob)
        .onAppear { bob = true }
    }
}

// MARK: - Karta nagród na ekranie głównym
struct RewardsCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var game = GameStore.shared

    var body: some View {
        Button {
            HapticManager.impact(.light)
            game.showRewards = true
        } label: {
            HStack(spacing: 12) {
                PixelChestView(tier: game.canClaimToday ? .golden : .wooden, open: false, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.canClaimToday ? "Nagroda dnia czeka!" : "Nagrody i skrzynie")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.primary)
                    Text("Drewniane \(game.chestCount(.wooden)) · Srebrne \(game.chestCount(.silver)) · Złote \(game.chestCount(.golden))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if game.canClaimToday {
                    Text("ODBIERZ")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(accent))
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .card(accent: accent, padding: 12)
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Centrum nagród (kalendarz + skrzynie)
struct RewardsCenterView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var game = GameStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var opening: ChestTier? = nil
    @State private var claimTick = 0
    @State private var bulk: BulkChestResult? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(spacing: 18) {
                        dailyCard
                        chestsCard
                        OpenAllChestsCard(vm: vm) { result in
                            withAnimation { bulk = result }
                            claimTick += 1
                        }
                    }
                    .padding(16)
                }
                ConfettiBurst(trigger: claimTick)
                    .allowsHitTesting(false)

                if let tier = opening {
                    ChestOpenOverlay(tier: tier, vm: vm) { opening = nil }
                        .transition(.opacity)
                        .zIndex(5)
                }

                if let result = bulk {
                    BulkChestSummaryView(result: result) { withAnimation { bulk = nil } }
                        .transition(.opacity)
                        .zIndex(6)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Nagrody")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
            .animation(.easeInOut(duration: 0.25), value: opening == nil)
        }
    }

    private var dailyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Nagroda dzienna", systemImage: "calendar.badge.clock")
                    .font(.headline)
                Spacer()
                Text("Dzień \(min(7, game.canClaimToday ? game.effectiveClaimed + 1 : game.claimedCount))/7")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 10) {
                ForEach(0..<GameStore.dailyCalendar.count, id: \.self) { index in
                    dayCell(index)
                }
            }

            if game.canClaimToday {
                Button {
                    if let reward = game.claimDaily(vm: vm) {
                        claimTick += 1
                        GameAudio.shared.play(.reward)
                        HapticManager.notification(true)
                        game.showToast("🎁 Odebrano: \(reward.label)")
                    }
                } label: {
                    Text("Odbierz nagrodę: \(GameStore.dailyCalendar[min(game.effectiveClaimed, 6)].label)")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.accentColor))
                }
                .buttonStyle(PressableStyle())
            } else {
                Text("Dzisiejsza nagroda odebrana. Wróć jutro po kolejną!")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .card(accent: .orange)
    }

    private func dayCell(_ index: Int) -> some View {
        let reward = GameStore.dailyCalendar[index]
        let claimed = index < game.effectiveClaimed
        let isNext = game.canClaimToday && index == game.effectiveClaimed
        return VStack(spacing: 4) {
            Text("Dzień \(index + 1)")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isNext ? Color.orange.opacity(0.18) : Color(.systemFill))
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isNext ? Color.orange : Color.clear, lineWidth: 2)
                rewardIcon(reward)
                    .opacity(claimed ? 0.35 : 1)
                if claimed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green)
                }
            }
            .frame(height: 52)
            Text(reward.label)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    @ViewBuilder
    private func rewardIcon(_ reward: DailyReward) -> some View {
        switch reward {
        case .gold:
            Text("🪙").font(.title2)
        case .goldXP:
            Text("💰").font(.title2)
        case .chest(let tier):
            PixelChestView(tier: tier, open: false, size: 36)
        }
    }

    private var chestsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Twoje skrzynie", systemImage: "shippingbox.fill")
                .font(.headline)
            Text("Skrzynie dostajesz za awanse, osiągnięcia i czasem za ukończone questy.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(ChestTier.allCases) { tier in
                HStack(spacing: 14) {
                    PixelChestView(tier: tier, open: false, size: 54)
                        .frame(width: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tier.title).font(.subheadline.weight(.bold))
                        Text("Posiadasz: \(game.chestCount(tier))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        HapticManager.impact(.medium)
                        opening = tier
                    } label: {
                        Text("Otwórz")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(game.chestCount(tier) > 0 ? tier.tint : Color.gray.opacity(0.4)))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(game.chestCount(tier) == 0)
                }
            }
        }
        .card(accent: .purple)
    }
}

// MARK: - Otwieranie skrzyni
struct ChestOpenOverlay: View {
    let tier: ChestTier
    @ObservedObject var vm: AppViewModel
    var onClose: () -> Void

    @ObservedObject private var game = GameStore.shared
    @State private var stage = 0
    @State private var shake = false
    @State private var loot: Loot? = nil
    @State private var tick = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()
                Text(stage == 0 ? "Dotknij skrzyni, aby ją otworzyć" : (stage == 1 ? "Otwieranie…" : "Zdobycz!"))
                    .font(.headline)
                    .foregroundStyle(Color.white.opacity(0.9))

                PixelChestView(tier: tier, open: stage == 2, size: 210)
                    .rotationEffect(.degrees(stage == 1 ? (shake ? 7 : -7) : 0))
                    .scaleEffect(stage == 2 ? 1.08 : 1)
                    .shadow(color: tier.tint.opacity(stage == 2 ? 0.8 : 0.3), radius: stage == 2 ? 36 : 14)
                    .onTapGesture { if stage == 0 { startOpening() } }
                    .animation(.spring(response: 0.4, dampingFraction: 0.6), value: stage)

                if stage == 2, let loot {
                    VStack(spacing: 6) {
                        Text(loot.emoji).font(.system(size: 54))
                        Text(loot.title)
                            .font(.title2.weight(.heavy))
                            .foregroundStyle(Color.white)
                        Text(loot.detail)
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 30)
                    .transition(.scale.combined(with: .opacity))

                    Button { onClose() } label: {
                        Text("Super!")
                            .font(.headline)
                            .foregroundStyle(Color.black)
                            .padding(.horizontal, 44)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(Color.white))
                    }
                    .buttonStyle(PressableStyle())
                }
                Spacer()
            }

            ConfettiBurst(trigger: tick)
                .allowsHitTesting(false)
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: stage)
    }

    private func startOpening() {
        stage = 1
        GameAudio.shared.play(.chestShake)
        HapticManager.chestRumble(duration: 1.0)
        withAnimation(.easeInOut(duration: 0.08).repeatForever(autoreverses: true)) { shake = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let result = game.openChest(tier, vm: vm)
            withAnimation(.easeOut(duration: 0.1)) { shake = false }
            loot = result
            stage = 2
            tick += 1
            GameAudio.shared.play(.chestOpen)
            HapticManager.chestOpen(tier: tier)
        }
    }
}

// MARK: - Samouczek z maskotką
struct TutorialStep: Identifiable {
    let id = UUID()
    let title: String
    let text: String
}

struct TutorialOverlay: View {
    var onFinish: () -> Void
    var onSkip: () -> Void
    @State private var index = 0

    private let steps: [TutorialStep] = [
        TutorialStep(title: "Cześć, jestem Miotek! 🧹",
                     text: "Zamienimy sprzątanie i ogarnianie życia w grę. Każde zrobione zadanie to punkty, złoto i rozwój Twojej postaci."),
        TutorialStep(title: "Questy to Twoje zadania",
                     text: "W zakładce Questy odhaczasz zadania. Im trudniejsze, tym rzadsze: Zwykłe, Rzadkie albo Epickie. Więcej XP i złota! Przyciskiem + u góry dodasz własne zadanie."),
        TutorialStep(title: "Pasek na górze",
                     text: "Widzisz tam poziom, życie ❤️ i XP. Pomijanie zadań odbiera HP, a robienie ich daje XP i złoto 🪙. Awans to nowy poziom i skrzynia."),
        TutorialStep(title: "Twój bohater ⚔️",
                     text: "Rasa i klasa, które wybrałeś na starcie, dają bonusy i decydują o dziennych misjach. Klasę zmienisz w zakładce Statystyki, a tam też rozdasz punkty za awans."),
        TutorialStep(title: "Misje bohatera 📜",
                     text: "Na ekranie głównym czekają dwie dzienne misje dopasowane do Twojej klasy i rasy. Zrób obie, a dostaniesz drewnianą skrzynię."),
        TutorialStep(title: "Pomodoro i małe kroki ⏱️",
                     text: "W karcie Narzędzia włączysz Pomodoro (25/5, 50/10 albo 15/3). Sesja daje XP i złoto, a do tego rani bossa. Duże zadanie podzielisz na 4-7 małych kroków, które staną się osobnymi questami."),
        TutorialStep(title: "Przypomnienia 🔔",
                     text: "Do każdego questa ustawisz własne przypomnienie. Są też ogólne, np. o nagrodzie dnia i ochronie serii. Znajdziesz je w Narzędziach."),
        TutorialStep(title: "Ekwipunek 🎒",
                     text: "Z questów, skrzyń, bossa, Pomodoro i misji wypadają przedmioty. Załóż broń, pancerz i amulet, a rzadsze dają większe bonusy. Nadmiar sprzedasz za złoto. Ekwipunek jest w Narzędziach."),
        TutorialStep(title: "Statystyki w czasie 📈",
                     text: "W zakładce Statystyki zobaczysz wykresy XP i ukończonych questów z ostatnich 7, 14 albo 30 dni. Dobrze widać, kiedy idzie Ci najlepiej."),
        TutorialStep(title: "Awatar i sklep",
                     text: "Wydawaj złoto na ubrania, fryzury i pety. Twoja postać cieszy się, gdy kończysz questa, a smuci, gdy HP spada."),
        TutorialStep(title: "Nagrody i skrzynie",
                     text: "Codziennie czeka nagroda, a skrzynie dają losowy łup: złoto, XP, eliksiry, a nawet nowe ubrania."),
        TutorialStep(title: "Do dzieła!",
                     text: "Zacznij od jednego małego questa. Na start dostajesz w prezencie drewnianą skrzynię 🎁"),
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()

            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    Button("Pomiń") { onSkip() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)

                Spacer()

                PixelMascotView(size: 128)

                VStack(alignment: .leading, spacing: 12) {
                    Text(steps[index].title)
                        .font(.title3.weight(.heavy))
                    Text(steps[index].text)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        ForEach(0..<steps.count, id: \.self) { i in
                            Capsule()
                                .fill(i == index ? Color.accentColor : Color.gray.opacity(0.3))
                                .frame(width: i == index ? 22 : 8, height: 8)
                        }
                    }

                    HStack {
                        if index > 0 {
                            Button("Wstecz") { index -= 1 }
                                .font(.subheadline.weight(.semibold))
                        }
                        Spacer()
                        Button {
                            if index < steps.count - 1 {
                                GameAudio.shared.play(.tap)
                                index += 1
                            } else {
                                onFinish()
                            }
                        } label: {
                            Text(index < steps.count - 1 ? "Dalej" : "Zaczynam!")
                                .font(.subheadline.weight(.heavy))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 26)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.accentColor))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(.systemBackground))
                )
                .padding(.horizontal, 20)
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))

                Spacer().frame(height: 36)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: index)
    }
}

// MARK: - Motyw fantasy
struct FantasyBackdrop: View {
    private let stars: [(x: Double, y: Double, s: CGFloat)] = (0..<70).map { i in
        let a = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
        let b = abs(sin(Double(i) * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
        return (a, b, i % 5 == 0 ? 3 : 2)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [gc(0.07, 0.04, 0.15), gc(0.13, 0.07, 0.24), gc(0.05, 0.05, 0.12)],
                startPoint: .top, endPoint: .bottom
            )
            GeometryReader { geo in
                ZStack {
                    Canvas { ctx, size in
                        for star in stars {
                            let rect = CGRect(x: star.x * Double(size.width), y: star.y * Double(size.height),
                                              width: Double(star.s), height: Double(star.s))
                            ctx.fill(Path(rect), with: .color(Color.white.opacity(0.35)))
                        }
                    }
                    Circle()
                        .fill(gc(0.95, 0.85, 0.55).opacity(0.14))
                        .frame(width: 180, height: 180)
                        .blur(radius: 30)
                        .position(x: geo.size.width * 0.82, y: 90)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct FantasyFrame: View {
    var body: some View {
        Canvas { ctx, size in
            let outer = CGRect(origin: .zero, size: size).insetBy(dx: 3, dy: 3)
            ctx.stroke(Path(roundedRect: outer, cornerRadius: 48),
                       with: .color(FantasyPalette.gold.opacity(0.75)), lineWidth: 1.5)
            let inner = outer.insetBy(dx: 5, dy: 5)
            ctx.stroke(Path(roundedRect: inner, cornerRadius: 43),
                       with: .color(FantasyPalette.gold.opacity(0.28)), lineWidth: 1)
            let points = [
                CGPoint(x: size.width / 2, y: 3), CGPoint(x: size.width / 2, y: size.height - 3),
                CGPoint(x: 3, y: size.height / 2), CGPoint(x: size.width - 3, y: size.height / 2),
            ]
            for p in points {
                var d = Path()
                d.move(to: CGPoint(x: p.x, y: p.y - 6))
                d.addLine(to: CGPoint(x: p.x + 6, y: p.y))
                d.addLine(to: CGPoint(x: p.x, y: p.y + 6))
                d.addLine(to: CGPoint(x: p.x - 6, y: p.y))
                d.closeSubpath()
                ctx.fill(d, with: .color(FantasyPalette.gold))
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct EmberField: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.06)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let w = Double(size.width)
                let h = Double(size.height)
                for i in 0..<18 {
                    let seed = Double(i) * 12.9898
                    let rx = abs(sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                    let ry = abs(sin(seed * 1.7) * 24634.6345).truncatingRemainder(dividingBy: 1)
                    let speed = 14 + ry * 22
                    let span = h + 20
                    let progress = (t * speed + ry * h).truncatingRemainder(dividingBy: span) / span
                    let y = h - progress * span
                    let x = rx * w + sin(t * 0.8 + seed) * 10
                    let s: Double = i % 3 == 0 ? 3 : 2
                    let alpha = max(0, 1 - progress) * 0.7
                    ctx.fill(Path(CGRect(x: x, y: y, width: s, height: s)),
                             with: .color(Color.orange.opacity(alpha)))
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Sekcja ustawień
struct GameSettingsSection: View {
    @ObservedObject private var game = GameStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            Section("Motyw") {
                Picker("Motyw", selection: $game.theme) {
                    ForEach(GameTheme.allCases) { theme in
                        Text(theme.title).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                Toggle("Efekty dźwiękowe", isOn: $game.sfxOn)
                Toggle("Muzyka w tle", isOn: $game.musicOn)
                HapticToggleRow()
            } header: {
                Text("Dźwięk")
            } footer: {
                Text("Dźwięki respektują przełącznik wyciszenia w telefonie.")
            }

            Section("Gra") {
                Button {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        GameStore.shared.showRewards = true
                    }
                } label: {
                    Label("Nagrody i skrzynie", systemImage: "gift.fill")
                }
                Button {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        withAnimation { GameStore.shared.showTutorial = true }
                    }
                } label: {
                    Label("Pokaż samouczek ponownie", systemImage: "questionmark.bubble.fill")
                }
            }
        }
    }
}

// MARK: - Warstwa gry (łączy wszystko z ContentView)
struct GameLayer: ViewModifier {
    @ObservedObject var vm: AppViewModel
    @Binding var selectedTab: Int
    var showTitle: Bool

    @ObservedObject private var game = GameStore.shared
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .overlay {
                if game.theme == .fantasy {
                    ZStack {
                        EmberField()
                        FantasyFrame()
                    }
                    .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .top) {
                Group {
                    if let text = game.toast {
                        Text(text)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color.black.opacity(0.82)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                            .padding(.top, 74)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: game.toast)
                .allowsHitTesting(false)
            }
            .overlay {
                if game.showTutorial {
                    TutorialOverlay(
                        onFinish: { finishTutorial(switchTab: true) },
                        onSkip: { finishTutorial(switchTab: false) }
                    )
                    .transition(.opacity)
                    .zIndex(15)
                }
            }
            .sheet(isPresented: $game.showRewards) {
                RewardsCenterView(vm: vm)
                    .presentationDetents([.large])
            }
            .onChange(of: showTitle) { _, isShowing in
                if !isShowing { startFlow() }
            }
            .onChange(of: vm.level) { old, new in
                guard new > old else { return }
                game.addChest(new % 5 == 0 ? .golden : .wooden)
                game.showToast(new % 5 == 0 ? "🎁 Złota skrzynia za awans!" : "🎁 Drewniana skrzynia za awans!")
            }
            .onChange(of: vm.profile.totalTasksCompleted) { old, new in
                guard new > old, Int.random(in: 1...100) <= 10 else { return }
                game.addChest(.wooden)
                game.showToast("🎁 Znalazłeś drewnianą skrzynię!")
            }
            .onChange(of: vm.showAchievementBanner) { _, isOn in
                guard isOn else { return }
                GameAudio.shared.play(.achievement)
                let big = (vm.newlyUnlockedAchievement?.xpReward ?? 0) >= 100
                game.addChest(big ? .golden : .silver)
                game.showToast(big ? "🏆 Złota skrzynia za wielkie osiągnięcie!" : "🏆 Srebrna skrzynia za osiągnięcie!")
            }
            .onChange(of: vm.profile.totalTasksCompleted) { old, new in
                if (1...3).contains(new - old) { game.hitBoss(quests: new - old, vm: vm) }
            }
            .onChange(of: missionTrigger) { _, _ in game.refreshMissions(vm: vm) }
            .onChange(of: widgetTrigger) { _, _ in WidgetBridge.update(vm: vm, game: game) }
            .onChange(of: vm.focusTimerActive) { _, isOn in game.focusChanged(isOn, vm: vm) }
            .onChange(of: game.chests) { _, _ in vm.saveToCloud() }
            .onChange(of: game.lastClaim) { _, _ in vm.saveToCloud() }
            .onChange(of: vm.showLevelUpBanner) { _, isOn in
                if isOn { GameAudio.shared.play(.levelUp) }
            }
            .onChange(of: vm.gold) { old, new in
                if new < old { GameAudio.shared.play(.purchase) }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    GameAudio.shared.resume()
                    if !showTitle {
                        game.refreshMissions(vm: vm)
                        game.refreshBoss(vm: vm)
                    }
                    if !showTitle && game.tutorialDone && !game.showTutorial && game.canClaimToday {
                        game.showRewards = true
                    }
                case .background:
                    GameAudio.shared.pause()
                    GameNotifications.reschedule(vm: vm, game: game)
                    WidgetBridge.update(vm: vm, game: game)
                default:
                    break
                }
            }
    }

    private var missionTrigger: MissionTrigger {
        MissionTrigger(tasks: vm.profile.totalTasksCompleted, xp: vm.experience,
                       gold: vm.profile.totalGoldEarned,
                       hard: vm.tasks.filter { $0.isDone && $0.difficulty == .hard }.count)
    }

    private var widgetTrigger: WidgetTrigger {
        WidgetTrigger(hp: vm.playerHP, streak: vm.streak, level: vm.level, gold: vm.gold,
                      missions: game.missionState?.missions.filter { $0.done }.count ?? 0,
                      bossHP: game.boss?.hp ?? 0)
    }

    private func startFlow() {
        game.refreshMissions(vm: vm)
        game.refreshBoss(vm: vm)
        WidgetBridge.update(vm: vm, game: game)
        GameAudio.shared.startMusic()
        if !game.tutorialDone {
            withAnimation { game.showTutorial = true }
        } else if game.canClaimToday {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { game.showRewards = true }
        }
    }

    private func finishTutorial(switchTab: Bool) {
        withAnimation { game.showTutorial = false }
        game.tutorialDone = true
        if !game.welcomeChestGiven {
            game.welcomeChestGiven = true
            game.addChest(.wooden)
            game.showToast("🎁 Prezent powitalny: drewniana skrzynia!")
        }
        GameAudio.shared.play(.reward)
        if switchTab { selectedTab = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if game.canClaimToday { game.showRewards = true }
        }
    }
}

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

    var emoji: String {
        switch kind {
        case .quests: return "✅"
        case .xp:     return "⚡️"
        case .gold:   return "🪙"
        case .hard:   return "💀"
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
            showToast("🎯 Tryb skupienia: każde 5 minut rani bossa!")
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
    private static let ids = ["game.boss", "game.streak", "game.reward"]

    static func reschedule(vm: AppViewModel, game: GameStore) {
        let streak = vm.streak
        var bossBody = "🎯 Misje dnia czekają. Jeden mały quest na rozgrzewkę!"
        if let boss = game.boss, !boss.defeated {
            bossBody = "⚔️ \(BossCatalog.name(boss.kind)) czeka! Zostało \(boss.hp) HP. Jeden quest to jeden cios!"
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
                     title: "🎁 Nagroda dnia", body: "Odbierz dzienną nagrodę i skrzynię!")
            schedule(center, id: "game.boss", hour: GeneralReminders.hour("game.boss"), minute: GeneralReminders.minute("game.boss"),
                     title: "Boss tygodnia", body: bossBody)
            if streak > 0 {
                schedule(center, id: "game.streak", hour: GeneralReminders.hour("game.streak"), minute: GeneralReminders.minute("game.streak"),
                         title: "🔥 Seria \(streak) tyg.", body: "Zrób jeden mały quest i nie psuj serii!")
            }
        }
    }

    private static func schedule(_ center: UNUserNotificationCenter, id: String, hour: Int, minute: Int,
                                 title: String, body: String) {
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
    private static func hardDoneCount(_ vm: AppViewModel) -> Int {
        vm.tasks.filter { $0.isDone && $0.difficulty == .hard }.count
    }

    private static func makeMissions(day: String, vm: AppViewModel) -> MissionState {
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

    private func saveMissions() {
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
                showToast("✅ Misja: \(state.missions[i].title)")
                GameAudio.shared.play(.coin)
            }
        }
        if state.missions.allSatisfy({ $0.done }) && !state.chestGiven {
            state.chestGiven = true
            changed = true
            addChest(.silver)
            showToast("🎁 Misje dnia ukończone! Srebrna skrzynia")
            GameAudio.shared.play(.reward)
        }
        if changed {
            missionState = state
            saveMissions()
        }
    }

    // MARK: Boss tygodnia
    private static func weekKey() -> String {
        let c = Calendar.current
        let d = Date()
        return "\(c.component(.yearForWeekOfYear, from: d))-W\(c.component(.weekOfYear, from: d))"
    }

    private func saveBoss() {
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
        b.lastHit = total
        if b.hp == 0 { b.defeated = true }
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
            showToast("🏆 \(name) pokonany! Złota skrzynia i 100 🪙" + (bossDrop.map { " · \($0.icon) \($0.name)" } ?? ""))
        } else {
            GameAudio.shared.play(.tap)
            showToast("⚔️ \(name): -\(total)\(crit ? " KRYTYK!" : "")")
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
        .card(accent: accent)
    }

    private func missionRow(_ mission: DailyMission, base: MissionBaseline) -> some View {
        let progress = min(mission.target, game.missionProgress(mission, base: base, vm: vm))
        let fraction = mission.target > 0 ? Double(progress) / Double(mission.target) : 0
        return HStack(spacing: 10) {
            Text(mission.done ? "✔️" : mission.emoji)
                .font(.title3)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(mission.title)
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
                        Capsule().fill(Color(.systemFill))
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

    var body: some View {
        Group {
            if let boss = game.boss {
                content(boss)
            } else {
                EmptyView()
            }
        }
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
                if boss.defeated {
                    Text("POKONANY")
                        .font(.system(size: 10, weight: .black))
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
                        .offset(x: hit ? 8 : 0, y: boss.defeated ? 0 : (Int(t * 2) % 2 == 0 ? 0 : -3))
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
                            Capsule().fill(Color(.systemFill))
                            Capsule()
                                .fill(LinearGradient(colors: [Color.red, Color.orange],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * CGFloat(fraction))
                                .animation(.spring(response: 0.5), value: boss.hp)
                        }
                    }
                    .frame(height: 12)
                    Text("\(boss.hp) / \(boss.maxHP) HP")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(boss.defeated ? "Nagroda odebrana: złota skrzynia 🎁"
                                       : "Każdy ukończony quest zadaje obrażenia ⚔️")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .card(accent: .red)
    }
}

// MARK: - Pixelowe ikony
enum PixelIconKind { case heart, bolt, coin, flame }

struct PixelIconView: View {
    let kind: PixelIconKind
    var size: CGFloat = 14

    private var rows: [String] {
        switch kind {
        case .heart: return PixelIconSprites.heart
        case .bolt:  return PixelIconSprites.bolt
        case .coin:  return PixelIconSprites.coin
        case .flame: return PixelIconSprites.flame
        }
    }

    private var palette: [Character: Color] {
        switch kind {
        case .heart: return ["r": gc(0.92, 0.22, 0.28), "w": gc(1.0, 0.75, 0.78)]
        case .bolt:  return ["y": gc(1.0, 0.82, 0.20)]
        case .coin:  return ["y": gc(1.0, 0.82, 0.25), "o": gc(0.78, 0.52, 0.10), "w": gc(1.0, 0.96, 0.70)]
        case .flame: return ["r": gc(0.95, 0.30, 0.15), "o": gc(1.0, 0.60, 0.15), "y": gc(1.0, 0.90, 0.35)]
        }
    }

    var body: some View {
        PixelGridView(rows: rows, palette: palette, size: size)
    }
}

enum PixelIconSprites {
    static let heart: [String] = [
        ".rr..rr.",
        "rrrrrrrr",
        "rwrrrrrr",
        "rrrrrrrr",
        ".rrrrrr.",
        "..rrrr..",
        "...rr...",
        "........",
    ]
    static let bolt: [String] = [
        "....yyy.",
        "...yyy..",
        "..yyy...",
        ".yyyyyy.",
        "...yyy..",
        "..yy....",
        ".yy.....",
        "y.......",
    ]
    static let coin: [String] = [
        "..oooo..",
        ".oyyyyo.",
        "oywyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        "oyyyyyyo",
        ".oyyyyo.",
        "..oooo..",
    ]
    static let flame: [String] = [
        "...r....",
        "..rr.r..",
        "..rrrr..",
        ".rrooor.",
        ".rooyyor",
        ".rooyyor",
        ".rrooorr",
        "..rrrrr.",
    ]
}

enum PixelTabIcon {
    enum Kind { case home, quests, stats, shop, profile }

    private static func rows(_ kind: Kind) -> [String] {
        switch kind {
        case .home:    return TabIconSprites.home
        case .quests:  return TabIconSprites.quests
        case .stats:   return TabIconSprites.stats
        case .shop:    return TabIconSprites.shop
        case .profile: return TabIconSprites.profile
        }
    }

    static func image(_ kind: Kind) -> Image {
        let grid = rows(kind)
        let unit: CGFloat = 2
        let side = unit * 12
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let ui = renderer.image { context in
            UIColor.black.setFill()
            for (r, row) in grid.enumerated() {
                for (c, ch) in row.enumerated() where ch == "#" {
                    context.cgContext.fill(CGRect(x: CGFloat(c) * unit, y: CGFloat(r) * unit, width: unit, height: unit))
                }
            }
        }
        return Image(uiImage: ui.withRenderingMode(.alwaysTemplate))
    }
}

enum TabIconSprites {
    static let home: [String] = [
        "............",
        ".....##.....",
        "....####....",
        "...######...",
        "..########..",
        ".##########.",
        "..########..",
        "..###..###..",
        "..###..###..",
        "..###..###..",
        "............",
        "............",
    ]
    static let quests: [String] = [
        ".#..........",
        ".#####......",
        ".#######....",
        ".#########..",
        ".#######....",
        ".#####......",
        ".#..........",
        ".#..........",
        ".#..........",
        ".#..........",
        ".#..........",
        ".###........",
    ]
    static let stats: [String] = [
        "............",
        "............",
        "............",
        "........##..",
        "........##..",
        ".....##.##..",
        ".....##.##..",
        "..##.##.##..",
        "..##.##.##..",
        "..##.##.##..",
        "............",
        "############",
    ]
    static let shop: [String] = [
        "............",
        "....####....",
        "...#....#...",
        "...#....#...",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "..########..",
        "............",
    ]
    static let profile: [String] = [
        "............",
        "....####....",
        "...######...",
        "...######...",
        "...######...",
        "....####....",
        "............",
        "..########..",
        ".##########.",
        ".##########.",
        ".##########.",
        "............",
    ]
}

// MARK: - Animowane pixelowe niebo
struct PixelSkyScene: View {
    @ObservedObject private var game = GameStore.shared

    private static let cloud: [String] = [
        "....####........",
        "..########......",
        ".############...",
        "################",
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let hour = Calendar.current.component(.hour, from: Date())
                let night = game.theme == .fantasy || hour >= 20 || hour < 6
                let px: Double = 4
                let w = Double(size.width)
                let h = Double(size.height)

                let top: (r: Double, g: Double, b: Double) = night ? (r: 0.05, g: 0.04, b: 0.17) : (r: 0.42, g: 0.70, b: 0.97)
                let bottom: (r: Double, g: Double, b: Double) = night ? (r: 0.24, g: 0.14, b: 0.38) : (r: 0.82, g: 0.93, b: 0.96)
                let bands = 14
                for i in 0..<bands {
                    let f = Double(i) / Double(bands - 1)
                    let color = Color(red: top.r + (bottom.r - top.r) * f,
                                      green: top.g + (bottom.g - top.g) * f,
                                      blue: top.b + (bottom.b - top.b) * f)
                    ctx.fill(Path(CGRect(x: 0, y: h * Double(i) / Double(bands), width: w, height: h / Double(bands) + 1)),
                             with: .color(color))
                }

                if night {
                    for i in 0..<36 {
                        let a = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                        let b = abs(sin(Double(i) * 78.233) * 12345.6789).truncatingRemainder(dividingBy: 1)
                        let alpha = 0.35 + 0.65 * abs(sin(t * 1.3 + Double(i)))
                        let sx = (a * w / px).rounded() * px
                        let sy = (b * h * 0.7 / px).rounded() * px
                        ctx.fill(Path(CGRect(x: sx, y: sy, width: px, height: px)),
                                 with: .color(Color.white.opacity(alpha * 0.8)))
                    }
                }

                let cx = w * 0.82
                let cy = 62.0
                for dy in -6...6 {
                    for dx in -6...6 where dx * dx + dy * dy <= 36 {
                        if night && ((dx - 3) * (dx - 3) + (dy + 1) * (dy + 1) <= 20) { continue }
                        let color = night ? Color(red: 0.95, green: 0.94, blue: 0.80) : Color(red: 1.0, green: 0.88, blue: 0.35)
                        ctx.fill(Path(CGRect(x: cx + Double(dx) * px, y: cy + Double(dy) * px, width: px, height: px)),
                                 with: .color(color))
                    }
                }

                for k in 0..<3 {
                    let speed = 6.0 + Double(k) * 4
                    let span = w + 140
                    let x = (t * speed + Double(k) * 130).truncatingRemainder(dividingBy: span) - 80
                    let y = 40.0 + Double(k) * 36
                    for (r, row) in Self.cloud.enumerated() {
                        for (c, ch) in row.enumerated() where ch == "#" {
                            ctx.fill(Path(CGRect(x: x + Double(c) * px, y: y + Double(r) * px, width: px, height: px)),
                                     with: .color(Color.white.opacity(night ? 0.12 : 0.85)))
                        }
                    }
                }

                var xx = 0.0
                while xx < w {
                    let far = 26 + 10 * sin(xx * 0.02) + 6 * sin(xx * 0.05 + 1.3)
                    let near = 14 + 8 * sin(xx * 0.03 + 2.0) + 4 * sin(xx * 0.08)
                    ctx.fill(Path(CGRect(x: xx, y: h - far - 8, width: px, height: far)),
                             with: .color(night ? Color(red: 0.12, green: 0.10, blue: 0.26) : Color(red: 0.55, green: 0.80, blue: 0.55)))
                    ctx.fill(Path(CGRect(x: xx, y: h - near - 8, width: px, height: near)),
                             with: .color(night ? Color(red: 0.08, green: 0.07, blue: 0.18) : Color(red: 0.38, green: 0.68, blue: 0.42)))
                    xx += px
                }

                if GameStore.isWinterEvent {
                    for i in 0..<40 {
                        let seed = Double(i) * 37.17
                        let rx = abs(sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                        let ry = abs(sin(seed * 1.9) * 24634.6345).truncatingRemainder(dividingBy: 1)
                        let speed = 18 + ry * 26
                        let y = (t * speed + ry * h).truncatingRemainder(dividingBy: h + 10)
                        let x = rx * w + sin(t * 0.6 + seed) * 12
                        let s: Double = i % 4 == 0 ? 4 : 3
                        let rect = CGRect(x: (x / 3).rounded() * 3, y: (y / 3).rounded() * 3 - 10, width: s, height: s)
                        ctx.fill(Path(rect), with: .color(Color.white.opacity(0.85)))
                    }
                }

                if game.theme == .fantasy {
                    let base = h - 30
                    let castle = Color(red: 0.06, green: 0.05, blue: 0.14)
                    ctx.fill(Path(CGRect(x: w * 0.10, y: base - 36, width: 36, height: 36)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 - 8, y: base - 56, width: 16, height: 56)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 + 28, y: base - 52, width: 16, height: 52)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 - 8, y: base - 64, width: 16, height: 8)), with: .color(castle))
                    ctx.fill(Path(CGRect(x: w * 0.10 + 28, y: base - 60, width: 16, height: 8)), with: .color(castle))
                }
            }
        }
        .frame(height: 230)
        .mask(
            LinearGradient(stops: [.init(color: .black, location: 0),
                                   .init(color: .black, location: 0.7),
                                   .init(color: .clear, location: 1)],
                           startPoint: .top, endPoint: .bottom)
        )
        .opacity(0.9)
        .allowsHitTesting(false)
    }
}

struct HUDPlacement: ViewModifier {
    @ObservedObject var vm: AppViewModel
    var accent: Color

    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content.safeAreaInset(edge: .bottom, spacing: 0) {
                GameHUD(vm: vm, accent: accent, atTop: false)
            }
        } else {
            content.safeAreaInset(edge: .top, spacing: 0) {
                GameHUD(vm: vm, accent: accent, atTop: true)
            }
        }
    }
}

struct PadReadable: ViewModifier {
    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGroupedBackground).ignoresSafeArea())
        } else {
            content
        }
    }
}

// MARK: - Kreator postaci
struct CharacterCreationView: View {
    @ObservedObject var vm: AppViewModel

    @State private var step = 0
    @State private var name = ""
    @State private var race: PlayerRace = .human
    @State private var playerClass: PlayerClass = .warrior
    @State private var skin = "tan"
    @State private var hair = "Krótkie"
    @State private var hairColor = "brown"
    @State private var showLogin = false
    @State private var confirm = false

    private let hairStyles = ["Krótkie", "Kolczaste", "Długie", "Kucyk", "Irokez", "Kok", "Łysy"]
    private let hairColors = ["brown", "black", "blond", "ginger", "silver", "white"]
    private let stepTitles = ["Imię i rasa", "Klasa", "Wygląd", "Podsumowanie"]

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var preview: [AvatarLayer: AvatarItem] {
        [
            .body:  AvatarItem(name: "Ciało", layer: .body, symbol: "person.fill", colorName: skin),
            .hair:  AvatarItem(name: hair, layer: .hair, symbol: "comb.fill", colorName: hairColor),
            .shirt: AvatarItem(name: "Biała koszulka", layer: .shirt, symbol: "tshirt.fill", colorName: "white")
        ]
    }

    private func swatch(_ n: String) -> Color {
        switch n {
        case "pale":   return Color(red: 0.99, green: 0.83, blue: 0.70)
        case "tan":    return Color(red: 0.93, green: 0.74, blue: 0.52)
        case "brown":  return Color(red: 0.40, green: 0.26, blue: 0.14)
        case "black":  return Color(red: 0.17, green: 0.17, blue: 0.21)
        case "green":  return Color(red: 0.55, green: 0.78, blue: 0.45)
        case "blue":   return Color(red: 0.62, green: 0.78, blue: 0.95)
        case "blond":  return Color(red: 0.95, green: 0.80, blue: 0.40)
        case "ginger": return Color(red: 0.82, green: 0.38, blue: 0.14)
        case "silver": return Color(red: 0.78, green: 0.80, blue: 0.86)
        case "white":  return Color(red: 0.96, green: 0.96, blue: 0.97)
        default:       return Color.gray
        }
    }

    private func skinSwatch(_ n: String) -> Color {
        switch n {
        case "brown": return Color(red: 0.58, green: 0.38, blue: 0.24)
        case "black": return Color(red: 0.36, green: 0.23, blue: 0.15)
        default:      return swatch(n)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.09, blue: 0.20), Color.black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                header
                PixelAvatarSprite(equipped: preview, size: 120, animated: true)
                    .frame(width: 120, height: 120)
                    .environment(\.avatarRace, race)
                    .background(Circle().fill(Color.white.opacity(0.08)))
                ScrollView(showsIndicators: false) {
                    stepContent
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }
                footer
            }
            .frame(maxWidth: 560)
            .padding(.vertical, 12)
        }
        .foregroundStyle(Color.white)
        .preferredColorScheme(.dark)
        .onChange(of: race) { _, new in
            if !new.skinOptions.contains(skin) { skin = new.skinOptions[0] }
        }
        .onAppear { skin = race.skinOptions[1 % race.skinOptions.count] }
        .sheet(isPresented: $showLogin) {
            NavigationStack {
                Form { AccountSyncSection(vm: vm) }
                    .navigationTitle("Logowanie")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Zamknij") { showLogin = false }
                        }
                    }
            }
        }
        .confirmationDialog("Utworzyć bohatera?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Tak, tworzę „\(cleanName)”") {
                SoundManager.shared.playMagic()
                withAnimation {
                    vm.createCharacter(name: cleanName, race: race, playerClass: playerClass,
                                       skin: skin, hair: hair, hairColor: hairColor)
                }
            }
            Button("Wróć", role: .cancel) {}
        } message: {
            Text("Imienia, rasy i klasy nie będzie można później zmienić.")
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("Stwórz bohatera").font(.title2.bold())
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.yellow : Color.white.opacity(0.2))
                        .frame(width: i == step ? 28 : 14, height: 6)
                }
            }
            Text(stepTitles[step]).font(.subheadline).foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0:  identityStep
        case 1:  classStep
        case 2:  lookStep
        default: summaryStep
        }
    }

    private var identityStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Jak masz na imię, bohaterze?").font(.headline)
            TextField("Imię (2–16 znaków)", text: $name)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                .autocorrectionDisabled()
                .onChange(of: name) { _, v in
                    if v.count > 16 { name = String(v.prefix(16)) }
                }
            Text("Rasa").font(.headline).padding(.top, 8)
            ForEach(PlayerRace.allCases) { r in
                optionRow(icon: r.icon, title: r.rawValue,
                          subtitle: r.perk + " · +1 " + r.bonusStat.rawValue,
                          selected: race == r) { race = r }
            }
        }
    }

    private var classStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Wybierz klasę").font(.headline)
            ForEach(PlayerClass.allCases, id: \.self) { c in
                optionRow(icon: c.icon, title: c.rawValue,
                          subtitle: c.description + " · +1 " + c.bonusStat.rawValue,
                          selected: playerClass == c) { playerClass = c }
            }
        }
    }

    private var lookStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Skóra").font(.headline)
            if race.skinOptions.count > 1 {
                HStack(spacing: 12) {
                    ForEach(race.skinOptions, id: \.self) { s in
                        swatchButton(skinSwatch(s), selected: skin == s) { skin = s }
                    }
                }
            } else {
                Text("Kolor skóry wynika z rasy: \(race.rawValue).")
                    .font(.footnote).foregroundStyle(Color.white.opacity(0.7))
            }
            Text("Fryzura").font(.headline).padding(.top, 6)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                ForEach(hairStyles, id: \.self) { h in
                    Button { hair = h } label: {
                        Text(h)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(hair == h ? 0.28 : 0.08)))
                            .overlay(Capsule().strokeBorder(hair == h ? Color.yellow.opacity(0.7) : Color.clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Kolor włosów").font(.headline).padding(.top, 6)
            HStack(spacing: 12) {
                ForEach(hairColors, id: \.self) { c in
                    swatchButton(swatch(c), selected: hairColor == c) { hairColor = c }
                }
            }
        }
    }

    private var summaryStep: some View {
        VStack(spacing: 10) {
            Text(cleanName.isEmpty ? "Bohater" : cleanName).font(.title.bold())
            Text("\(race.icon) \(race.rawValue) · \(playerClass.icon) \(playerClass.rawValue)")
                .font(.headline)
            Text("Rasa: \(race.perk)").font(.subheadline).foregroundStyle(Color.white.opacity(0.8))
            Text("Klasa: \(playerClass.description)").font(.subheadline).foregroundStyle(Color.white.opacity(0.8))
            Text("Start: +1 \(race.bonusStat.rawValue), +1 \(playerClass.bonusStat.rawValue)")
                .font(.footnote).foregroundStyle(Color.white.opacity(0.6))
            Label("Imię, rasa i klasa będą na stałe.", systemImage: "lock.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.orange)
                .padding(.top, 6)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                if step > 0 {
                    Button("Wstecz") { withAnimation { step -= 1 } }
                        .buttonStyle(.bordered)
                        .tint(.white)
                }
                Button {
                    if step < 3 { withAnimation { step += 1 } } else { confirm = true }
                } label: {
                    Text(step < 3 ? "Dalej" : "Rozpocznij przygodę")
                        .bold()
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .disabled(step == 0 && cleanName.count < 2)
            }
            .padding(.horizontal)
            Button("Mam już konto: zaloguj się") { showLogin = true }
                .font(.footnote)
        }
    }

    private func optionRow(icon: String, title: String, subtitle: String,
                           selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(icon)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.10)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(Color.white.opacity(0.7))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? Color.yellow : Color.white.opacity(0.4))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(selected ? 0.16 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(selected ? Color.yellow.opacity(0.7) : Color.clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private func swatchButton(_ color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(selected ? Color.yellow : Color.white.opacity(0.3),
                                               lineWidth: selected ? 3 : 1))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Karta bohatera (tylko do odczytu)
struct CharacterSheetView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HeroAvatarView(vm: vm, size: 120)
                    Text(vm.profile.name).font(.title.bold())
                    if let race = vm.profile.race {
                        infoCard(icon: race.icon, title: "Rasa: \(race.rawValue)",
                                 text: race.perk + " · +1 " + race.bonusStat.rawValue)
                    }
                    infoCard(icon: vm.profile.playerClass.icon,
                             title: "Klasa: \(vm.profile.playerClass.rawValue)",
                             text: vm.profile.playerClass.description + " · +1 " + vm.profile.playerClass.bonusStat.rawValue)
                    Label("Imię, rasa i klasa są na stałe.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Bohater")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private func infoCard(icon: String, title: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(icon).font(.largeTitle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }
}

// MARK: - Zestaw funkcji: przypomnienia, kroki, Pomodoro, misje bohatera, ekwipunek, wykresy

// MARK: Ogólne powiadomienia (godziny i włączenie)
enum GeneralReminders {
    struct Item: Identifiable {
        let id: String
        let title: String
        let icon: String
        let defaultMinutes: Int
    }

    static let items: [Item] = [
        Item(id: "daily-tasks-adhd", title: "Codzienne zadania", icon: "☀️", defaultMinutes: 8 * 60),
        Item(id: "game.reward", title: "Nagroda dnia", icon: "🎁", defaultMinutes: 10 * 60),
        Item(id: "game.boss", title: "Boss tygodnia", icon: "⚔️", defaultMinutes: 17 * 60 + 30),
        Item(id: "game.streak", title: "Ochrona serii", icon: "🔥", defaultMinutes: 20 * 60),
    ]

    static func enabled(_ id: String) -> Bool {
        UserDefaults.standard.object(forKey: "reminders.on.\(id)") as? Bool ?? true
    }

    static func setEnabled(_ id: String, _ on: Bool) {
        UserDefaults.standard.set(on, forKey: "reminders.on.\(id)")
    }

    static func minutes(_ id: String) -> Int {
        if let stored = UserDefaults.standard.object(forKey: "reminders.time.\(id)") as? Int { return stored }
        return items.first(where: { $0.id == id })?.defaultMinutes ?? 8 * 60
    }

    static func setMinutes(_ id: String, _ value: Int) {
        UserDefaults.standard.set(value, forKey: "reminders.time.\(id)")
    }

    static func hour(_ id: String) -> Int { minutes(id) / 60 }
    static func minute(_ id: String) -> Int { minutes(id) % 60 }
}

// MARK: Przypomnienia o konkretnych questach
struct ReminderSpec: Codable, Equatable {
    var minutes: Int
    var weekday: Int = 2
    var day: Int = 1
}

final class ReminderStore: ObservableObject {
    static let shared = ReminderStore()

    @Published var specs: [String: ReminderSpec] = [:] {
        didSet {
            if let data = try? JSONEncoder().encode(specs) {
                UserDefaults.standard.set(data, forKey: "reminders.specs")
            }
        }
    }
    @Published var revision = 0

    private init() {
        if let data = UserDefaults.standard.data(forKey: "reminders.specs"),
           let decoded = try? JSONDecoder().decode([String: ReminderSpec].self, from: data) {
            specs = decoded
        }
    }

    func set(_ spec: ReminderSpec?, for task: CleaningTask) {
        specs[task.id.uuidString] = spec
        schedule(task: task)
    }

    func schedule(task: CleaningTask) {
        let center = UNUserNotificationCenter.current()
        let identifier = "quest-\(task.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let spec = specs[task.id.uuidString] else { return }
        let title = task.title
        let frequency = task.frequency
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Quest: \(title)"
            content.body = ReminderStore.nudge()
            content.sound = .default
            var comps = DateComponents()
            comps.hour = spec.minutes / 60
            comps.minute = spec.minutes % 60
            switch frequency {
            case .daily:   break
            case .weekly:  comps.weekday = spec.weekday
            case .monthly: comps.day = spec.day
            }
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        }
    }

    static func nudge() -> String {
        ["Jeden mały krok wystarczy. Zacznij od 2 minut.",
         "Bohater nie czeka na idealny moment. Zrób to teraz!",
         "Szybki quest i masz to z głowy.",
         "Nagroda czeka. Zacznij od najmniejszego kroku."].randomElement() ?? "Czas na quest!"
    }

    func rescheduleAll(vm: AppViewModel) {
        let validIDs = Set(vm.tasks.map { "quest-\($0.id.uuidString)" })
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let stale = requests.map { $0.identifier }.filter { $0.hasPrefix("quest-") && !validIDs.contains($0) }
            if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
        }
        for task in vm.tasks where specs[task.id.uuidString] != nil {
            schedule(task: task)
        }
        scheduleDailyGeneral()
    }

    func applyGeneral(vm: AppViewModel) {
        scheduleDailyGeneral()
        GameNotifications.reschedule(vm: vm, game: GameStore.shared)
        revision += 1
        vm.saveToCloud()
    }

    private func scheduleDailyGeneral() {
        let center = UNUserNotificationCenter.current()
        let id = "daily-tasks-adhd"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard GeneralReminders.enabled(id) else { return }
        let content = UNMutableNotificationContent()
        content.title = "Daily Tasks! 🧹"
        content.body = "Sprawdź zadania zanim stracisz HP!"
        content.sound = .default
        var comps = DateComponents()
        comps.hour = GeneralReminders.hour(id)
        comps.minute = GeneralReminders.minute(id)
        center.add(UNNotificationRequest(identifier: id, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
    }
}

struct ReminderSettingsView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = ReminderStore.shared
    @Environment(\.dismiss) private var dismiss

    private let weekdayNames = ["", "Niedziela", "Poniedziałek", "Wtorek", "Środa", "Czwartek", "Piątek", "Sobota"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(GeneralReminders.items) { item in
                        generalRow(item)
                    }
                } header: {
                    Text("Ogólne powiadomienia")
                } footer: {
                    Text("Włącz lub wyłącz każde z nich i ustaw godzinę.")
                }

                Section {
                    if vm.tasks.isEmpty {
                        Text("Brak questów.").foregroundStyle(.secondary)
                    }
                    ForEach(vm.tasks) { task in
                        taskRow(task)
                    }
                } header: {
                    Text("Przypomnienia o questach")
                } footer: {
                    Text("Dzienne questy przypominają codziennie, tygodniowe w wybrany dzień tygodnia, a miesięczne w wybrany dzień miesiąca.")
                }
            }
            .navigationTitle("Przypomnienia")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: store.specs) { _, _ in vm.saveToCloud() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }

    private func timeBinding(minutes: Int, onSet: @escaping (Int) -> Void) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                onSet((c.hour ?? 0) * 60 + (c.minute ?? 0))
            }
        )
    }

    private func generalRow(_ item: GeneralReminders.Item) -> some View {
        let isOn = GeneralReminders.enabled(item.id)
        return HStack {
            Toggle(isOn: Binding(
                get: { GeneralReminders.enabled(item.id) },
                set: { on in
                    GeneralReminders.setEnabled(item.id, on)
                    store.applyGeneral(vm: vm)
                }
            )) {
                Text("\(item.icon) \(item.title)")
            }
            if isOn {
                DatePicker("", selection: timeBinding(minutes: GeneralReminders.minutes(item.id)) { value in
                    GeneralReminders.setMinutes(item.id, value)
                    store.applyGeneral(vm: vm)
                }, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .fixedSize()
            }
        }
    }

    private func taskRow(_ task: CleaningTask) -> some View {
        let spec = store.specs[task.id.uuidString]
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(task.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.specs[task.id.uuidString] != nil },
                    set: { on in
                        store.set(on ? ReminderSpec(minutes: 19 * 60) : nil, for: task)
                    }
                ))
                .labelsHidden()
            }
            if let spec {
                HStack {
                    DatePicker("Godzina", selection: timeBinding(minutes: spec.minutes) { value in
                        var s = spec
                        s.minutes = value
                        store.set(s, for: task)
                    }, displayedComponents: .hourAndMinute)
                    if task.frequency == .weekly {
                        Picker("Dzień", selection: Binding(
                            get: { spec.weekday },
                            set: { value in
                                var s = spec
                                s.weekday = value
                                store.set(s, for: task)
                            }
                        )) {
                            ForEach(1...7, id: \.self) { d in
                                Text(weekdayNames[d]).tag(d)
                            }
                        }
                    }
                    if task.frequency == .monthly {
                        Stepper("Dzień \(spec.day)", value: Binding(
                            get: { spec.day },
                            set: { value in
                                var s = spec
                                s.day = value
                                store.set(s, for: task)
                            }
                        ), in: 1...28)
                    }
                }
            }
        }
    }
}

// MARK: Podział dużego questa na kroki
enum OneShotTasks {
    private static let key = "oneshot.ids"

    static func register(_ ids: [UUID]) {
        var all = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        for id in ids { all.insert(id.uuidString) }
        UserDefaults.standard.set(Array(all), forKey: key)
    }

    static func scheduleCleanup(vm: AppViewModel) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            cleanup(vm: vm)
        }
    }

    @MainActor
    static func cleanup(vm: AppViewModel) {
        var ids = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        guard !ids.isEmpty else { return }
        let existing = Set(vm.tasks.map { $0.id.uuidString })
        ids = ids.intersection(existing)
        let finished = vm.tasks.filter { ids.contains($0.id.uuidString) && $0.isDone }.map { $0.id.uuidString }
        if !finished.isEmpty {
            vm.tasks.removeAll { finished.contains($0.id.uuidString) }
            ids.subtract(finished)
            vm.saveToCloud()
        }
        UserDefaults.standard.set(Array(ids), forKey: key)
    }
}

enum QuestBreakdown {
    static func detectCategory(_ title: String) -> TaskCategory {
        let t = title.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { t.contains($0) } }
        if has(["kuchn", "naczy", "zmywar", "lodówk", "gotow", "obiad"]) { return .kitchen }
        if has(["łazien", "toalet", "prysznic", "wann", "umywal"]) { return .bathroom }
        if has(["sypial", "łóżk", "pościel"]) { return .bedroom }
        if has(["salon", "pokój", "pokoj", "kanap"]) { return .living }
        if has(["ćwicz", "trening", "bieg", "spacer", "siłown"]) { return .fitness }
        if has(["rachun", "budżet", "faktur", "podatk", "przelew"]) { return .finance }
        if has(["mail", "projekt", "praca", "nauk", "raport", "prezentac", "egzamin"]) { return .work }
        if has(["lekarz", "leki", "dentyst", "zdrow"]) { return .health }
        return .general
    }

    static func steps(title: String, category: TaskCategory) -> [String] {
        let t = title.lowercased()
        if t.contains("pran") || t.contains("ubran") {
            return ["Zbierz brudne ubrania", "Posortuj jasne i ciemne", "Nastaw pranie", "Rozwieś lub wrzuć do suszarki",
                    "Poskładaj czyste ubrania", "Odłóż ubrania na miejsce"]
        }
        if t.contains("zakup") || t.contains("sklep") {
            return ["Sprawdź, czego brakuje", "Napisz listę zakupów", "Weź torbę i portfel", "Zrób zakupy", "Rozpakuj zakupy"]
        }
        switch category {
        case .kitchen:
            return ["Zbierz brudne naczynia w jedno miejsce", "Załaduj zmywarkę lub nalej wodę do zlewu", "Umyj lub odstaw naczynia",
                    "Wytrzyj blaty i stół", "Przetrzyj kuchenkę i zlew", "Wynieś śmieci", "Zamieć lub przetrzyj podłogę"]
        case .bathroom:
            return ["Spryskaj toaletę i umywalkę środkiem", "Wyszoruj toaletę", "Przetrzyj umywalkę i baterię", "Wyczyść lustro",
                    "Wyszoruj prysznic lub wannę", "Wymień ręczniki", "Umyj podłogę"]
        case .bedroom:
            return ["Zbierz brudne ubrania z podłogi", "Wyrównaj lub wymień pościel", "Zetrzyj kurz z szafek",
                    "Odłóż rzeczy na swoje miejsca", "Odkurz podłogę"]
        case .living:
            return ["Zbierz kubki, talerze i śmieci", "Odłóż rzeczy na swoje miejsca", "Zetrzyj kurz z mebli",
                    "Poukładaj poduszki i koce", "Odkurz podłogę"]
        case .fitness:
            return ["Przygotuj ubranie i wodę", "Rozgrzewka przez 3 minuty", "Główna część: 10 minut", "Rozciąganie", "Wypij wodę i odhacz"]
        case .finance:
            return ["Zbierz dokumenty lub dane do logowania", "Sprawdź kwotę i termin", "Zrób przelew lub zapisz wydatek",
                    "Zapisz potwierdzenie", "Odłóż dokumenty na miejsce"]
        case .work, .focus:
            return ["Otwórz materiały i zapisz cel", "Wypisz 3 małe kroki", "Pracuj 10 minut bez rozpraszaczy", "Zrób przerwę 5 minut",
                    "Dokończ najważniejszą część", "Zapisz, co zostało na później"]
        case .health:
            return ["Przygotuj to, czego potrzebujesz (leki, dokumenty, telefon)", "Zrób pierwszy krok", "Zapisz wynik lub termin",
                    "Odhacz i nagródź się czymś małym"]
        case .selfcare:
            return ["Przygotuj rzeczy do relaksu", "Wyłącz powiadomienia na 20 minut", "Zrób coś, co sprawia Ci przyjemność",
                    "Zapisz, jak się czujesz"]
        case .social:
            return ["Zdecyduj, do kogo napisać lub zadzwonić", "Napisz pierwszą wiadomość", "Ustal termin lub odpowiedź", "Zapisz w kalendarzu"]
        case .general, .custom:
            return ["Przygotuj wszystko, czego potrzebujesz", "Zrób pierwszy najmniejszy krok (2 minuty)", "Pracuj nad tym 10 minut",
                    "Zrób krótką przerwę", "Dokończ główną część", "Odłóż rzeczy i odhacz zadanie"]
        }
    }

    static func label(_ c: TaskCategory) -> String {
        switch c {
        case .kitchen:  return "🍴 Kuchnia"
        case .bathroom: return "🚿 Łazienka"
        case .living:   return "🛋 Salon"
        case .bedroom:  return "🛏 Sypialnia"
        case .general:  return "🏠 Ogólne"
        case .health:   return "❤️ Zdrowie"
        case .fitness:  return "🏃 Fitness"
        case .focus:    return "🧠 Fokus"
        case .finance:  return "💰 Finanse"
        case .social:   return "💬 Społeczne"
        case .selfcare: return "🧖 Dbanie o siebie"
        case .work:     return "📚 Praca/Nauka"
        case .custom:   return "➕ Własne"
        }
    }
}

struct QuestBreakdownView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    struct StepItem: Identifiable {
        let id = UUID()
        var text: String
    }

    @State private var title = ""
    @State private var category: TaskCategory = .general
    @State private var difficulty: TaskDifficulty = .easy
    @State private var frequency: TaskFrequency = .weekly
    @State private var items: [StepItem] = []

    private let categories: [TaskCategory] = [.kitchen, .bathroom, .living, .bedroom, .general, .health,
                                              .fitness, .focus, .finance, .social, .selfcare, .work]

    private var cleanTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var validSteps: [String] {
        items.map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Duży quest") {
                    TextField("np. Posprzątaj kuchnię", text: $title)
                    Button {
                        category = QuestBreakdown.detectCategory(cleanTitle)
                        items = QuestBreakdown.steps(title: cleanTitle, category: category).map { StepItem(text: $0) }
                    } label: {
                        Label("Podziel na kroki", systemImage: "wand.and.stars")
                    }
                    .disabled(cleanTitle.isEmpty)
                }

                if !items.isEmpty {
                    Section {
                        ForEach($items) { $item in
                            TextField("Krok", text: $item.text)
                        }
                        .onDelete { items.remove(atOffsets: $0) }
                        .onMove { items.move(fromOffsets: $0, toOffset: $1) }
                        Button {
                            items.append(StepItem(text: ""))
                        } label: {
                            Label("Dodaj krok", systemImage: "plus.circle")
                        }
                    } header: {
                        Text("Kroki (możesz je zmienić)")
                    } footer: {
                        Text("Każdy krok to osobny mały quest. Po wykonaniu znika z listy.")
                    }

                    Section("Ustawienia kroków") {
                        Picker("Kategoria", selection: $category) {
                            ForEach(categories, id: \.self) { c in
                                Text(QuestBreakdown.label(c)).tag(c)
                            }
                        }
                        Picker("Trudność", selection: $difficulty) {
                            Text("😊 Łatwe").tag(TaskDifficulty.easy)
                            Text("😤 Średnie").tag(TaskDifficulty.medium)
                            Text("💀 Trudne").tag(TaskDifficulty.hard)
                        }
                        .pickerStyle(.segmented)
                        Picker("Częstotliwość", selection: $frequency) {
                            Text("Dzienne").tag(TaskFrequency.daily)
                            Text("Tygodniowe").tag(TaskFrequency.weekly)
                            Text("Miesięczne").tag(TaskFrequency.monthly)
                        }
                        .pickerStyle(.segmented)
                    }

                    Section {
                        let xp = CleaningTask(title: "x", category: category, difficulty: difficulty, frequency: frequency).exp
                        HStack {
                            Text("\(validSteps.count) questów")
                            Spacer()
                            Label("\(xp * validSteps.count) XP razem", systemImage: "bolt.fill").foregroundColor(.blue)
                        }
                    } header: {
                        Text("Nagroda za wszystkie kroki")
                    }
                }
            }
            .navigationTitle("Podziel quest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Dodaj") { create() }
                        .bold()
                        .disabled(cleanTitle.isEmpty || validSteps.isEmpty)
                }
            }
        }
    }

    private func create() {
        let steps = validSteps
        guard !cleanTitle.isEmpty, !steps.isEmpty else { return }
        var created: [CleaningTask] = []
        for (i, step) in steps.enumerated() {
            created.append(CleaningTask(title: "\(cleanTitle) \(i + 1)/\(steps.count): \(step)",
                                        category: category, difficulty: difficulty,
                                        frequency: frequency, isCustom: true))
        }
        vm.tasks.append(contentsOf: created)
        OneShotTasks.register(created.map { $0.id })
        vm.saveToCloud()
        GameStore.shared.showToast("🪄 Dodano \(created.count) małych questów")
        dismiss()
    }
}

// MARK: Pomodoro
enum PomodoroStats {
    private static func dayString() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static var todayCount: Int {
        UserDefaults.standard.string(forKey: "pomo.day") == dayString() ? UserDefaults.standard.integer(forKey: "pomo.count") : 0
    }

    static var total: Int { UserDefaults.standard.integer(forKey: "pomo.total") }

    @discardableResult
    static func increment() -> Int {
        let d = UserDefaults.standard
        let count = todayCount + 1
        d.set(dayString(), forKey: "pomo.day")
        d.set(count, forKey: "pomo.count")
        d.set(total + 1, forKey: "pomo.total")
        return count
    }
}

final class PomodoroEngine: ObservableObject {
    static let shared = PomodoroEngine()

    enum Phase {
        case work, shortBreak, longBreak

        var title: String {
            switch self {
            case .work:       return "Skupienie"
            case .shortBreak: return "Krótka przerwa"
            case .longBreak:  return "Długa przerwa"
            }
        }

        var color: Color {
            switch self {
            case .work:       return .red
            case .shortBreak: return .green
            case .longBreak:  return .teal
            }
        }
    }

    static let presets: [(work: Int, short: Int, long: Int)] = [(25, 5, 15), (50, 10, 25), (15, 3, 10)]

    @Published var phase: Phase = .work
    @Published var running = false
    @Published var remaining: TimeInterval = 25 * 60
    @Published var series = 0
    @Published var todayCount = PomodoroStats.todayCount
    @Published var preset = 0 {
        didSet {
            UserDefaults.standard.set(preset, forKey: "pomo.preset")
            if !running { remaining = duration(for: phase) }
            vm?.saveToCloud()
        }
    }

    weak var vm: AppViewModel?
    private var endDate: Date?
    private var ticker: Timer?

    private init() {
        let stored = UserDefaults.standard.integer(forKey: "pomo.preset")
        let p = min(max(stored, 0), Self.presets.count - 1)
        preset = p
        remaining = TimeInterval(Self.presets[p].work * 60)
        PomodoroLive.end()
    }

    func duration(for phase: Phase) -> TimeInterval {
        let p = Self.presets[preset]
        switch phase {
        case .work:       return TimeInterval(p.work * 60)
        case .shortBreak: return TimeInterval(p.short * 60)
        case .longBreak:  return TimeInterval(p.long * 60)
        }
    }

    var progress: Double {
        let total = duration(for: phase)
        return total > 0 ? min(1, max(0, 1 - remaining / total)) : 0
    }

    func start() {
        guard !running else { return }
        endDate = Date().addingTimeInterval(remaining)
        running = true
        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        scheduleEndNotification(after: remaining)
        pushLive()
    }

    func pause() {
        guard running else { return }
        remaining = max(0, endDate?.timeIntervalSinceNow ?? remaining)
        stopTicker()
        running = false
        endDate = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["pomodoro.end"])
        pushLive()
    }

    func reset() {
        pause()
        phase = .work
        series = 0
        remaining = duration(for: .work)
        PomodoroLive.end()
    }

    func skipBreak() {
        guard phase != .work else { return }
        pause()
        phase = .work
        remaining = duration(for: .work)
        PomodoroLive.end()
    }

    private func pushLive() {
        PomodoroLive.sync(phase: phase, running: running, remaining: remaining,
                          total: duration(for: phase), series: series, endDate: endDate)
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func tick() {
        guard running, let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining <= 0 { complete() }
    }

    private func complete() {
        let finishedWork = (phase == .work)
        stopTicker()
        running = false
        endDate = nil
        switch phase {
        case .work:
            series += 1
            todayCount = PomodoroStats.increment()
            WeeklyReport.logPomodoro()
            rewardSession()
            if series >= 4 {
                series = 0
                rewardSeries()
                phase = .longBreak
            } else {
                phase = .shortBreak
            }
            remaining = duration(for: phase)
            start()
        case .shortBreak, .longBreak:
            phase = .work
            remaining = duration(for: .work)
            PomodoroLive.end()
        }
        if finishedWork { HapticManager.pomodoroWorkDone() } else { HapticManager.pomodoroBreakDone() }
        SoundManager.shared.playMagic()
    }

    private func rewardSession() {
        guard let vm else { return }
        let minutes = Self.presets[preset].work
        GameStore.addXP(vm, minutes)
        vm.gold += max(3, minutes / 5)
        GameStore.shared.hitBoss(quests: 1, vm: vm)
        vm.saveToCloud()
        HeroMissions.shared.evaluate(vm: vm)
        vm.refreshAchievements()
    }

    private func rewardSeries() {
        guard let vm else { return }
        GameStore.addXP(vm, 40)
        vm.gold += 25
        vm.playerHP = min(100, vm.playerHP + 10)
        GameStore.shared.addChest(.silver)
        let item = EquipmentStore.shared.rollItem(source: .pomodoro, vm: vm, chance: 0.4)
        GameStore.shared.showToast("🍅 Seria 4 sesji! Srebrna skrzynia" + (item.map { " · \($0.icon) \($0.name)" } ?? ""))
        vm.saveToCloud()
        vm.refreshAchievements()
    }

    private func scheduleEndNotification(after seconds: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        let content = UNMutableNotificationContent()
        content.title = phase == .work ? "🍅 Koniec sesji skupienia!" : "⏰ Koniec przerwy"
        content.body = phase == .work ? "Świetna robota! Czas na przerwę." : "Wracamy do działania?"
        content.sound = .default
        center.removePendingNotificationRequests(withIdentifiers: ["pomodoro.end"])
        center.add(UNNotificationRequest(
            identifier: "pomodoro.end", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)))
    }
}

struct PomodoroView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var engine = PomodoroEngine.shared
    @Environment(\.dismiss) private var dismiss

    private func format(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Picker("Tryb", selection: $engine.preset) {
                    ForEach(0..<PomodoroEngine.presets.count, id: \.self) { i in
                        let p = PomodoroEngine.presets[i]
                        Text("\(p.work)/\(p.short)").tag(i)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(engine.running)

                ZStack {
                    Circle().stroke(engine.phase.color.opacity(0.18), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: engine.progress)
                        .stroke(engine.phase.color.gradient,
                                style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.5), value: engine.progress)
                    VStack(spacing: 6) {
                        Text(format(engine.remaining))
                            .font(.system(size: 54, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                        Text(engine.phase.title)
                            .font(.headline)
                            .foregroundStyle(engine.phase.color)
                    }
                }
                .frame(width: 250, height: 250)

                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < engine.series ? Color.red : Color.gray.opacity(0.3))
                            .frame(width: 14, height: 14)
                    }
                }
                Text("Dziś: \(engine.todayCount) sesji · 4 sesje pod rząd = srebrna skrzynia")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Button {
                        if engine.running { engine.pause() } else { engine.start() }
                    } label: {
                        Label(engine.running ? "Pauza" : "Start",
                              systemImage: engine.running ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(engine.phase.color.gradient))
                    }
                    .buttonStyle(PressableStyle())

                    if engine.phase != .work {
                        Button("Pomiń przerwę") { engine.skipBreak() }
                            .buttonStyle(.bordered)
                    } else if engine.running || engine.series > 0 {
                        Button("Reset") { engine.reset() }
                            .buttonStyle(.bordered)
                    }
                }

                Text("Za każdą sesję: XP, złoto i cios w bossa. Timer działa także po zamknięciu tego okna.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding()
            .navigationTitle("Pomodoro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .onAppear { engine.vm = vm }
        }
    }
}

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

    func percent(for cls: PlayerClass) -> Int {
        classAffinity == cls ? Int((Double(rarity.bonusPercent) * 1.5).rounded()) : rarity.bonusPercent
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

    private let key = "equipment.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            owned = saved.owned
            equipped = saved.equipped
        }
    }

    private func save() {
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

    private static func rollRarity(_ source: DropSource) -> EquipRarity {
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
        guard Double.random(in: 0...1) <= chance else { return nil }
        let cls = vm.profile.playerClass
        let preferred = EquipmentCatalog.all.filter { $0.cls == cls }
        let pool = (Bool.random() && !preferred.isEmpty) ? preferred : EquipmentCatalog.all
        guard let t = pool.randomElement() else { return nil }
        let item = EquipmentItem(name: t.name, icon: t.icon, slot: t.slot, rarity: Self.rollRarity(source),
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
            GameStore.shared.showToast("🎒 Znalezisko: \(item.icon) \(item.name) (\(item.rarity.title))")
        }
    }
}

struct EquipmentView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = EquipmentStore.shared
    @Environment(\.dismiss) private var dismiss

    private var cls: PlayerClass { vm.profile.playerClass }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    VStack(spacing: 10) {
                        ForEach(EquipSlot.allCases) { slot in slotRow(slot) }
                    }
                    EquipmentCleanupCard(vm: vm, store: store)
                    backpack
                }
                .padding()
            }
            .navigationTitle("Ekwipunek")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private var summaryCard: some View {
        let b = store.bonuses(for: cls)
        return HStack(spacing: 16) {
            Text("🎒").font(.largeTitle)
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
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }

    private func slotRow(_ slot: EquipSlot) -> some View {
        let item = store.equippedItem(slot)
        return HStack(spacing: 12) {
            Text(item?.icon ?? slot.icon)
                .font(.title2)
                .frame(width: 46, height: 46)
                .background(Circle().fill((item?.rarity.color ?? Color.gray).opacity(0.18)))
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title).font(.caption).foregroundStyle(.secondary)
                if let item {
                    Text(item.name).font(.subheadline.weight(.bold))
                    Text("\(item.rarity.title) · \(item.bonusText(for: cls))")
                        .font(.caption)
                        .foregroundStyle(item.rarity.color)
                } else {
                    Text("Puste").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if item != nil {
                Button("Zdejmij") { store.unequip(slot, vm: vm) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }

    private var backpack: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Plecak (\(store.owned.count))").font(.headline)
            if store.owned.isEmpty {
                Text("Pusto. Przedmioty wypadają ze skrzyń, bossów, trudnych questów i serii Pomodoro.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(store.owned.sorted { $0.rarity.rawValue > $1.rarity.rawValue }) { item in
                HStack(spacing: 12) {
                    Text(item.icon)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(item.rarity.color.opacity(0.18)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.subheadline.weight(.semibold))
                        Text("\(item.slot.title) · \(item.rarity.title) · \(item.bonusText(for: cls))" + (item.classAffinity == cls ? " ⭐" : ""))
                            .font(.caption)
                            .foregroundStyle(item.rarity.color)
                    }
                    Spacer()
                    let isOn = store.equipped[item.slot.rawValue] == item.id
                    VStack(spacing: 6) {
                        Button(isOn ? "Założone" : "Załóż") { store.equip(item, vm: vm) }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .disabled(isOn)
                        Button("\(item.rarity.sellValue) 🪙") { store.sell(item, vm: vm) }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
            }
        }
    }
}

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
    private var loaded = false
    private let key = "hero.missions"

    private init() {}

    private static func today() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private func save() {
        if let s = state, let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func progress(_ m: HeroMission, vm: AppViewModel) -> Int {
        max(0, m.counters.reduce(0) { $0 + $1.value(vm) } - m.baseline)
    }

    private func make(_ id: String, _ emoji: String, _ title: String, _ counters: [HeroCounter],
                      _ target: Int, vm: AppViewModel, gold: Int = 20, xp: Int = 20) -> HeroMission {
        HeroMission(id: id, title: title, emoji: emoji, counters: counters, target: target,
                    baseline: counters.reduce(0) { $0 + $1.value(vm) }, rewardGold: gold, rewardXP: xp)
    }

    private func generate(vm: AppViewModel) -> HeroMissionState {
        var list: [HeroMission] = []
        switch vm.profile.playerClass {
        case .warrior: list.append(make("class", "⚔️", "Wojownik: 2 questy z kuchni lub fitnessu", [.kitchen, .fitness], 2, vm: vm))
        case .mage:    list.append(make("class", "🧙", "Mag: 2 questy fokusowe lub z pracy i nauki", [.focus, .work], 2, vm: vm))
        case .rogue:   list.append(make("class", "🗡️", "Łotrzyk: zarób 60 złota", [.gold], 60, vm: vm))
        case .cleric:  list.append(make("class", "✝️", "Kapłan: 2 questy zdrowotne lub z dbania o siebie", [.health, .selfcare], 2, vm: vm))
        case .ranger:  list.append(make("class", "🏹", "Leśniczy: ukończ 3 questy", [.tasks], 3, vm: vm))
        }
        switch vm.profile.race {
        case .human?:  list.append(make("race", "🧑", "Człowiek: ukończ 5 questów", [.tasks], 5, vm: vm, gold: 25, xp: 25))
        case .elf?:    list.append(make("race", "🧝", "Elf: zrób 1 sesję Pomodoro", [.pomodoro], 1, vm: vm, gold: 25, xp: 25))
        case .dwarf?:  list.append(make("race", "⛏️", "Krasnolud: 2 questy w kuchni", [.kitchen], 2, vm: vm, gold: 25, xp: 25))
        case .orc?:    list.append(make("race", "🪓", "Ork: 2 questy fitness", [.fitness], 2, vm: vm, gold: 25, xp: 25))
        case .triton?: list.append(make("race", "🧜", "Tryton: 2 questy w łazience", [.bathroom], 2, vm: vm, gold: 25, xp: 25))
        case nil:      list.append(make("race", "🎯", "Ukończ 3 questy", [.tasks], 3, vm: vm))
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
        refresh(vm: vm)
        guard var s = state else { return }
        var changed = false
        for i in s.missions.indices where !s.missions[i].done {
            if progress(s.missions[i], vm: vm) >= s.missions[i].target {
                s.missions[i].done = true
                changed = true
                vm.gold += s.missions[i].rewardGold
                GameStore.addXP(vm, s.missions[i].rewardXP)
                GameStore.shared.showToast("🛡️ Misja bohatera: \(s.missions[i].title)")
                if let item = EquipmentStore.shared.rollItem(source: .heroMission, vm: vm, chance: 0.2) {
                    GameStore.shared.showToast("🛡️ Misja ukończona! Znalezisko: \(item.icon) \(item.name)")
                }
            }
        }
        if s.missions.allSatisfy({ $0.done }) && !s.bonusGiven {
            s.bonusGiven = true
            changed = true
            GameStore.shared.addChest(.wooden)
            GameStore.shared.showToast("🎁 Misje bohatera ukończone! Drewniana skrzynia")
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

    var body: some View {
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
        .card(accent: accent)
        .onAppear { hero.evaluate(vm: vm) }
    }

    private func row(_ m: HeroMission) -> some View {
        let p = min(hero.progress(m, vm: vm), m.target)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(m.emoji)
                Text(m.title).font(.subheadline.weight(.semibold))
                Spacer()
                Text(m.done ? "✓" : "\(p)/\(m.target)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(m.done ? Color.green : Color.secondary)
            }
            ProgressView(value: Double(p), total: Double(max(1, m.target)))
                .tint(m.done ? Color.green : accent)
            Text("Nagroda: \(m.rewardGold) 🪙 · \(m.rewardXP) XP")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: Narzędzia na ekranie głównym
struct FeaturesCard: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color
    @ObservedObject private var pomodoro = PomodoroEngine.shared
    @ObservedObject private var equipment = EquipmentStore.shared
    @State private var showPomodoro = false
    @State private var showBreakdown = false
    @State private var showReminders = false
    @State private var showEquipment = false

    private func mmss(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Narzędzia", systemImage: "wrench.and.screwdriver.fill")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                tile("🍅", pomodoro.running ? "Pomodoro \(mmss(pomodoro.remaining))" : "Pomodoro",
                     "Skupienie z przerwami") { showPomodoro = true }
                tile("🪄", "Podziel quest", "Duże zadanie na kroki") { showBreakdown = true }
                tile("⏰", "Przypomnienia", "Godziny dla questów") { showReminders = true }
                tile("🎒", "Ekwipunek", "\(equipment.owned.count) przedmiotów") { showEquipment = true }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: accent)
        .onAppear { pomodoro.vm = vm }
        .sheet(isPresented: $showPomodoro) { PomodoroView(vm: vm) }
        .sheet(isPresented: $showBreakdown) { QuestBreakdownView(vm: vm) }
        .sheet(isPresented: $showReminders) { ReminderSettingsView(vm: vm) }
        .sheet(isPresented: $showEquipment) { EquipmentView(vm: vm) }
    }

    private func tile(_ emoji: String, _ title: String, _ subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(accent.opacity(0.10)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(accent.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: Statystyki w czasie
struct ProgressTimelineCard: View {
    @ObservedObject var vm: AppViewModel
    @State private var range = 14

    struct DayPoint: Identifiable {
        let date: Date
        let xp: Int
        let quests: Int
        var id: Date { date }
    }

    private var points: [DayPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<range).reversed().compactMap { offset -> DayPoint? in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let items = vm.dailyStats.filter { cal.isDate($0.date, inSameDayAs: day) }
            return DayPoint(date: day,
                            xp: items.reduce(0) { $0 + $1.expEarned },
                            quests: items.reduce(0) { $0 + $1.tasksCompleted })
        }
    }

    private func dayStreaks() -> (current: Int, best: Int) {
        let cal = Calendar.current
        let days = Set(vm.dailyStats.filter { $0.tasksCompleted > 0 }.map { cal.startOfDay(for: $0.date) })
        guard !days.isEmpty else { return (0, 0) }
        let sorted = days.sorted()
        var best = 1
        var run = 1
        for i in 1..<sorted.count {
            if let next = cal.date(byAdding: .day, value: 1, to: sorted[i - 1]), next == sorted[i] {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
        }
        var current = 0
        var cursor = cal.startOfDay(for: Date())
        if !days.contains(cursor), let yesterday = cal.date(byAdding: .day, value: -1, to: cursor) {
            cursor = yesterday
        }
        while days.contains(cursor) {
            current += 1
            guard let previous = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return (current, best)
    }

    var body: some View {
        let pts = points
        let totalXP = pts.reduce(0) { $0 + $1.xp }
        let totalQuests = pts.reduce(0) { $0 + $1.quests }
        let best = pts.map { $0.quests }.max() ?? 0
        let streaks = dayStreaks()
        let strideDays = range > 14 ? 7 : (range > 7 ? 2 : 1)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Postęp w czasie", systemImage: "chart.xyaxis.line")
                    .font(.headline)
                Spacer()
            }
            Picker("Zakres", selection: $range) {
                Text("7 dni").tag(7)
                Text("14 dni").tag(14)
                Text("30 dni").tag(30)
            }
            .pickerStyle(.segmented)

            Text("XP dziennie").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Chart(pts) { p in
                BarMark(x: .value("Dzień", p.date, unit: .day), y: .value("XP", p.xp))
                    .foregroundStyle(Color.blue.gradient)
                    .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: strideDays)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                }
            }
            .frame(height: 140)

            Text("Ukończone questy dziennie").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Chart(pts) { p in
                BarMark(x: .value("Dzień", p.date, unit: .day), y: .value("Questy", p.quests))
                    .foregroundStyle(Color.green.gradient)
                    .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: strideDays)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                }
            }
            .frame(height: 110)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                stat("Razem XP", "\(totalXP)")
                stat("Razem questów", "\(totalQuests)")
                stat("Średnio dziennie", String(format: "%.1f", Double(totalQuests) / Double(max(1, range))))
                stat("Najlepszy dzień", "\(best)")
                stat("Seria dni", "\(streaks.current)")
                stat("Rekord serii dni", "\(streaks.best)")
            }
            Text("Seria tygodni: \(vm.streak)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(accent: .purple)
        .padding(.horizontal)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.heavy))
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemFill)))
    }
}

// MARK: - Czcionka w motywie Fantasy
enum FantasyFont: String, CaseIterable, Identifiable {
    case standard, serif, rounded, mono
    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standardowa"
        case .serif:    return "Szeryfowa (dawna)"
        case .rounded:  return "Zaokrąglona"
        case .mono:     return "Maszynowa"
        }
    }

    var design: Font.Design {
        switch self {
        case .standard: return .default
        case .serif:    return .serif
        case .rounded:  return .rounded
        case .mono:     return .monospaced
        }
    }
}

struct FantasyFontSection: View {
    @AppStorage("fantasy.font") private var choice = FantasyFont.standard.rawValue

    var body: some View {
        Section {
            Picker("Czcionka", selection: $choice) {
                ForEach(FantasyFont.allCases) { f in
                    Text(f.title).tag(f.rawValue)
                }
            }
            Text("Bohater ratuje królestwo przed kurzem")
                .font(.system(.body, design: (FantasyFont(rawValue: choice) ?? .standard).design))
        } header: {
            Text("Czcionka w motywie Fantasy")
        } footer: {
            Text("Zmiana działa tylko w motywie Fantasy.")
        }
    }
}

struct ConfettiBurst: View {
    let trigger: Int
    @State private var phase = 0

    private struct Piece {
        let angle: Double
        let distance: CGFloat
        let color: Color
        let size: CGFloat
    }

    private let pieces: [Piece] = {
        let colors: [Color] = [.red, .orange, .yellow, .green, .mint, .blue, .purple, .pink]
        return (0..<30).map { i in
            Piece(angle: Double(i) / 30.0 * 2 * Double.pi,
                  distance: CGFloat.random(in: 80...170),
                  color: colors[i % colors.count],
                  size: CGFloat.random(in: 6...10))
        }
    }()

    var body: some View {
        ZStack {
            ForEach(pieces.indices, id: \.self) { i in
                let p = pieces[i]
                RoundedRectangle(cornerRadius: 2)
                    .fill(p.color)
                    .frame(width: p.size, height: p.size * 1.6)
                    .rotationEffect(.degrees(phase == 2 ? Double(i) * 47 : 0))
                    .offset(x: phase == 2 ? CGFloat(cos(p.angle)) * p.distance : 0,
                            y: phase == 2 ? CGFloat(sin(p.angle)) * p.distance + 50 : 0)
                    .opacity(phase == 1 ? 1 : 0)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { phase = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                withAnimation(.easeOut(duration: 1.0)) { phase = 2 }
            }
        }
    }
}

// MARK: - Otwieranie wszystkich skrzyń naraz
struct BulkChestResult {
    var opened = 0
    var gold = 0
    var xp = 0
    var hp = 0
    var extras: [String] = []
}

extension GameStore {
    func openAllChests(vm: AppViewModel) -> BulkChestResult {
        var result = BulkChestResult()
        let gold0 = vm.gold
        let xp0 = vm.experience
        let hp0 = vm.playerHP
        var counts: [String: Int] = [:]

        for tier in ChestTier.allCases {
            while chestCount(tier) > 0 {
                guard let loot = openChest(tier, vm: vm) else { break }
                result.opened += 1
                if !loot.title.hasPrefix("+") {
                    counts["\(loot.emoji) \(loot.title)", default: 0] += 1
                }
            }
        }

        result.gold = max(0, vm.gold - gold0)
        result.xp = max(0, vm.experience - xp0)
        result.hp = max(0, vm.playerHP - hp0)
        result.extras = counts.sorted { $0.key < $1.key }.map { $0.value > 1 ? "\($0.key) ×\($0.value)" : $0.key }

        if result.opened > 0 {
            vm.saveToCloud()
            vm.refreshAchievements()
        }
        return result
    }
}

struct OpenAllChestsCard: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var game = GameStore.shared
    var onDone: (BulkChestResult) -> Void

    private var countsLine: String {
        let names: [ChestTier: String] = [.wooden: "drewniane", .silver: "srebrne", .golden: "złote"]
        return ChestTier.allCases.compactMap { tier -> String? in
            let n = game.chestCount(tier)
            return n > 0 ? "\(n)× \(names[tier] ?? "")" : nil
        }.joined(separator: " · ")
    }

    var body: some View {
        if game.totalChests >= 2 {
            Button {
                let result = game.openAllChests(vm: vm)
                guard result.opened > 0 else { return }
                GameAudio.shared.play(.chestOpen)
                HapticManager.hail(count: result.opened)
                onDone(result)
            } label: {
                HStack(spacing: 12) {
                    Text("🎁").font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Otwórz wszystkie skrzynie")
                            .font(.subheadline.weight(.heavy))
                            .foregroundColor(.primary)
                        Text(countsLine)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(game.totalChests)")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.orange))
                }
                .card(accent: .orange, padding: 14)
            }
            .buttonStyle(PressableStyle())
        }
    }
}

struct BulkChestSummaryView: View {
    let result: BulkChestResult
    var onClose: () -> Void

    @State private var tick = 0

    private var title: String {
        let n = result.opened
        let word: String
        if n == 1 { word = "skrzynię" }
        else if (2...4).contains(n % 10) && !(12...14).contains(n % 100) { word = "skrzynie" }
        else { word = "skrzyń" }
        return "Otwarto \(n) \(word)!"
    }

    private func row(_ emoji: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.title2)
            Text(text)
                .font(.headline)
                .foregroundStyle(Color.white)
            Spacer()
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer()
                Text("🎁").font(.system(size: 64))
                Text(title)
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(Color.white)

                VStack(spacing: 10) {
                    if result.gold > 0 { row("🪙", "+\(result.gold) złota") }
                    if result.xp > 0   { row("⚡️", "+\(result.xp) XP") }
                    if result.hp > 0   { row("❤️", "+\(result.hp) HP") }
                    if result.gold == 0 && result.xp == 0 && result.hp == 0 && result.extras.isEmpty {
                        row("📦", "Skrzynie były puste")
                    }
                }
                .padding(.horizontal, 36)

                if !result.extras.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Przedmioty")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.white.opacity(0.7))
                        ScrollView {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(result.extras, id: \.self) { line in
                                    Text(line)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.white)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 170)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.1)))
                    .padding(.horizontal, 30)
                }

                Button { onClose() } label: {
                    Text("Super!")
                        .font(.headline)
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 44)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(PressableStyle())
                Spacer()
            }

            ConfettiBurst(trigger: tick)
                .allowsHitTesting(false)
        }
        .onAppear { tick += 1 }
    }
}

// MARK: - Wzory haptyki (skrzynie, Pomodoro) + przełącznik
extension HapticManager {
    private static func pulse(_ style: UIImpactFeedbackGenerator.FeedbackStyle, _ intensity: CGFloat = 1.0, after delay: TimeInterval = 0) {
        let level = max(0, min(1, intensity))
        let fire = {
            guard HapticManager.enabled else { return }
            UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: level)
        }
        if delay <= 0 { fire() } else { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: fire) }
    }

    private static func success(after delay: TimeInterval = 0) {
        let fire = {
            guard HapticManager.enabled else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        if delay <= 0 { fire() } else { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: fire) }
    }

    /// Narastające drżenie podczas trzęsienia skrzyni.
    static func chestRumble(duration: TimeInterval = 1.0) {
        guard enabled else { return }
        let step = 0.08
        let steps = max(1, Int(duration / step))
        for i in 0..<steps {
            let t = Double(i) / Double(steps)
            let style: UIImpactFeedbackGenerator.FeedbackStyle = t < 0.4 ? .light : (t < 0.75 ? .medium : .rigid)
            pulse(style, CGFloat(0.3 + 0.7 * t), after: Double(i) * step)
        }
    }

    /// Uderzenie przy otwarciu: im lepsza skrzynia, tym dłuższy akcent.
    static func chestOpen(tier: ChestTier) {
        guard enabled else { return }
        let rank = ChestTier.allCases.firstIndex(of: tier).map { ChestTier.allCases.distance(from: ChestTier.allCases.startIndex, to: $0) } ?? 0
        switch rank {
        case 0:
            pulse(.heavy)
            success(after: 0.10)
        case 1:
            pulse(.heavy)
            pulse(.rigid, 0.9, after: 0.09)
            success(after: 0.20)
        default:
            pulse(.heavy)
            pulse(.rigid, 1.0, after: 0.08)
            pulse(.heavy, 1.0, after: 0.16)
            success(after: 0.26)
            pulse(.soft, 0.6, after: 0.50)
        }
    }

    /// Grad uderzeń przy otwieraniu wielu skrzyń naraz.
    static func hail(count: Int) {
        guard enabled else { return }
        let n = min(max(count, 2), 14)
        let gap = 0.06
        for i in 0..<n {
            pulse(i % 2 == 0 ? .medium : .rigid, CGFloat.random(in: 0.5...1.0), after: Double(i) * gap)
        }
        let end = Double(n) * gap + 0.08
        pulse(.heavy, 1.0, after: end)
        success(after: end + 0.10)
    }

    /// Koniec sesji pracy w Pomodoro.
    static func pomodoroWorkDone() {
        guard enabled else { return }
        pulse(.heavy)
        pulse(.heavy, 1.0, after: 0.12)
        success(after: 0.25)
    }

    /// Koniec przerwy w Pomodoro (lżejszy sygnał).
    static func pomodoroBreakDone() {
        guard enabled else { return }
        pulse(.soft, 0.8)
        pulse(.light, 0.7, after: 0.15)
    }
}

struct HapticToggleRow: View {
    @AppStorage("settings.haptics") private var on = true

    var body: some View {
        Toggle("Wibracje (haptyka)", isOn: $on)
            .onChange(of: on) { _, newValue in
                if newValue { HapticManager.impact(.medium) }
            }
    }
}


// MARK: - Porządki w ekwipunku (złomowanie i łączenie duplikatów)
extension EquipmentStore {
    private struct DupKey: Hashable {
        let name: String
        let rarity: Int
    }

    private func scrapCandidates() -> Set<String> {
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

    private func mergeGroups() -> [[EquipmentItem]] {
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
                    }
                    .buttonStyle(.bordered)
                }

                if scrap.count > 0 {
                    Button {
                        let r = store.scrapDuplicates(vm: vm)
                        guard r.count > 0 else { return }
                        HapticManager.impact(.medium)
                        GameStore.shared.showToast("♻️ Złomowano \(r.count) duplikatów: +\(r.gold) 🪙")
                    } label: {
                        Label("Złomuj duplikaty (\(scrap.count)) · +\(scrap.gold) 🪙", systemImage: "arrow.3.trianglepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                }

                Text("Zostaje po jednym egzemplarzu każdego przedmiotu, założone nie są ruszane. Najpierw łącz, potem złomuj.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .card(accent: .orange, padding: 14)
        }
    }
}
