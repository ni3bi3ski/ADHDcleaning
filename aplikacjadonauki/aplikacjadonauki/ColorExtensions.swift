import SwiftUI
import Combine
import UserNotifications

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

    private static func addXP(_ vm: AppViewModel, _ amount: Int) {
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

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(spacing: 18) {
                        dailyCard
                        chestsCard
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
        HapticManager.impact(.heavy)
        withAnimation(.easeInOut(duration: 0.08).repeatForever(autoreverses: true)) { shake = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let result = game.openChest(tier, vm: vm)
            withAnimation(.easeOut(duration: 0.1)) { shake = false }
            loot = result
            stage = 2
            tick += 1
            GameAudio.shared.play(.chestOpen)
            HapticManager.notification(true)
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
                     text: "W zakładce Questy odhaczasz zadania. Im trudniejsze, tym rzadsze: Zwykłe, Rzadkie albo Epickie. Więcej XP i złota!"),
        TutorialStep(title: "Pasek na górze",
                     text: "Widzisz tam poziom, życie ❤️ i XP. Pomijanie zadań odbiera HP, a robienie ich daje XP i złoto 🪙. Awans to nowy poziom i skrzynia."),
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
            schedule(center, id: "game.reward", hour: 10, minute: 0,
                     title: "🎁 Nagroda dnia", body: "Odbierz dzienną nagrodę i skrzynię!")
            schedule(center, id: "game.boss", hour: 17, minute: 30,
                     title: "Boss tygodnia", body: bossBody)
            if streak > 0 {
                schedule(center, id: "game.streak", hour: 20, minute: 0,
                         title: "🔥 Seria \(streak) tyg.", body: "Zrób jeden mały quest i nie psuj serii!")
            }
        }
    }

    private static func schedule(_ center: UNUserNotificationCenter, id: String, hour: Int, minute: Int,
                                 title: String, body: String) {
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
            if b.kind == 7 { UserDefaults.standard.set(true, forKey: "game.santaHat") }
            vm.gold += 100
            Self.addXP(vm, 100)
            GameAudio.shared.play(.levelUp)
            showToast("🏆 \(name) pokonany! Złota skrzynia i 100 🪙")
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

