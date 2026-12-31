import Charts
import Combine
import SwiftUI
import UserNotifications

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
                        .foregroundStyle(FocusPalette.text)
                    Text(L10n.isEnglish
                         ? "Wooden \(game.chestCount(.wooden)) · Silver \(game.chestCount(.silver)) · Golden \(game.chestCount(.golden))"
                         : "Drewniane \(game.chestCount(.wooden)) · Srebrne \(game.chestCount(.silver)) · Złote \(game.chestCount(.golden))")
                        .font(.caption2)
                        .foregroundStyle(FocusPalette.textSecondary)
                }
                Spacer()
                if game.canClaimToday {
                    Text("ODBIERZ")
                        .font(.caption2.weight(.black))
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
            .kenneyCard(accent: accent, padding: 12)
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
                        wheelCard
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
                Text(L10n.isEnglish
                     ? "Day \(min(7, game.canClaimToday ? game.effectiveClaimed + 1 : game.claimedCount))/7"
                     : "Dzień \(min(7, game.canClaimToday ? game.effectiveClaimed + 1 : game.claimedCount))/7")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(FocusPalette.textSecondary)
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
                        game.showToast(L10n.isEnglish ? "🎁 Claimed: \(L10n.name(reward.label))" : "🎁 Odebrano: \(reward.label)")
                    }
                } label: {
                    Text(L10n.isEnglish
                         ? "Claim reward: \(L10n.name(GameStore.dailyCalendar[min(game.effectiveClaimed, 6)].label))"
                         : "Odbierz nagrodę: \(GameStore.dailyCalendar[min(game.effectiveClaimed, 6)].label)")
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
                    .foregroundStyle(FocusPalette.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .kenneyCard(accent: .orange)
    }

    private func dayCell(_ index: Int) -> some View {
        let reward = GameStore.dailyCalendar[index]
        let claimed = index < game.effectiveClaimed
        let isNext = game.canClaimToday && index == game.effectiveClaimed
        return VStack(spacing: 4) {
            Text(L10n.isEnglish ? "Day \(index + 1)" : "Dzień \(index + 1)")
                .font(.caption2.weight(.bold))
                .foregroundStyle(FocusPalette.textSecondary)
            ZStack {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .fill(isNext ? FocusPalette.gold.opacity(0.18) : FocusPalette.surfaceRaised)
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(isNext ? FocusPalette.gold : FocusPalette.border, lineWidth: isNext ? 2 : 1)
                rewardIcon(reward)
                    .opacity(claimed ? 0.35 : 1)
                if claimed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green)
                }
            }
            .frame(height: 52)
            Text(L10n.name(reward.label))
                .font(.caption2.weight(.semibold))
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

    private var wheelCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Koło nagród", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Text(L10n.name(vm.hasSpunWheelToday ? "Obrócone dziś" : "Raz na dzień"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(FocusPalette.textSecondary)
            }
            Button {
                HapticManager.impact(.rigid)
                SoundManager.shared.playMagic()
                vm.spinWheel()
                claimTick += 1
            } label: {
                Text(L10n.name(vm.hasSpunWheelToday ? "Wróć jutro po kolejną nagrodę" : "Obróć koło 🎡"))
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(vm.hasSpunWheelToday ? Color.gray.opacity(0.4) : Color.purple))
            }
            .buttonStyle(PressableStyle())
            .disabled(vm.hasSpunWheelToday)
            if vm.hasSpunWheelToday, vm.showWheel, let reward = vm.wheelReward {
                TasksTabView.WheelRewardBannerView(reward: reward)
            }
        }
        .kenneyCard(accent: .purple)
    }

    private var chestsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Twoje skrzynie", systemImage: "shippingbox.fill")
                .font(.headline)
            Text("Skrzynie dostajesz za awanse, osiągnięcia i czasem za ukończone questy.")
                .font(.caption)
                .foregroundStyle(FocusPalette.textSecondary)

            ForEach(ChestTier.allCases) { tier in
                HStack(spacing: 14) {
                    PixelChestView(tier: tier, open: false, size: 54)
                        .frame(width: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.name(tier.title)).font(.subheadline.weight(.bold))
                        Text(L10n.isEnglish ? "You have: \(game.chestCount(tier))" : "Posiadasz: \(game.chestCount(tier))")
                            .font(.caption)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                    Spacer()
                    Button {
                        HapticManager.impact(.medium)
                        opening = tier
                    } label: {
                        Text(L10n.name("Otwórz"))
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
        .kenneyCard(accent: .purple)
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
                Text(L10n.name(stage == 0 ? "Dotknij skrzyni, aby ją otworzyć" : (stage == 1 ? "Otwieranie…" : "Zdobycz!")))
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
                        Text(L10n.name(loot.title))
                            .font(.title2.weight(.heavy))
                            .foregroundStyle(Color.white)
                        Text(L10n.name(loot.detail))
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 30)
                    .transition(.scale.combined(with: .opacity))

                    Button { onClose() } label: {
                        Text(L10n.name("Super!"))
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
