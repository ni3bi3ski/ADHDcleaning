import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Warstwa gry (łączy wszystko z ContentView)
struct GameLayer: ViewModifier {
    @ObservedObject var vm: AppViewModel
    @Binding var selectedTab: Int
    var showTitle: Bool

    @ObservedObject private var game = GameStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Calm.key) private var calm = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay {
                if game.theme == .fantasy {
                    ZStack {
                        if !calm && !reduceMotion { EmberField() }
                        FantasyFrame()
                    }
                    .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .top) {
                Group {
                    if let text = game.toast {
                        Text(L10n.name(text))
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
            .onChange(of: vm.activeBanner) { _, banner in
                guard banner == .achievement else { return }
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
