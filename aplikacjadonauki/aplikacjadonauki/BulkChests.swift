import Charts
import Combine
import SwiftUI
import UserNotifications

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
                    counts["\(loot.emoji) \(L10n.name(loot.title))", default: 0] += 1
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
                    Image(systemName: "gift.fill")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Otwórz wszystkie skrzynie")
                            .font(.subheadline.weight(.heavy))
                            .foregroundStyle(.primary)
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
                .kenneyCard(accent: .orange, padding: 14)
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

    private func row(_ symbol: String, _ text: String, _ tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(tint)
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
                Image(systemName: "gift.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.orange)
                Text(title)
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(Color.white)

                VStack(spacing: 10) {
                    if result.gold > 0 { row("dollarsign.circle.fill", "+\(result.gold) złota", .yellow) }
                    if result.xp > 0   { row("bolt.fill", "+\(result.xp) XP", .yellow) }
                    if result.hp > 0   { row("heart.fill", "+\(result.hp) HP", .red) }
                    if result.gold == 0 && result.xp == 0 && result.hp == 0 && result.extras.isEmpty {
                        row("shippingbox.fill", "Skrzynie były puste", .gray)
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
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.1)))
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
