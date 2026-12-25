import SwiftUI
import UIKit

// MARK: - Model zdarzenia
enum FeedbackKind {
    case achievement(Achievement)
    case challenge
    case toast(String)
    case gain(xp: Int, gold: Int)
}

struct FeedbackItem: Identifiable {
    let id = UUID()
    let kind: FeedbackKind

    var priority: Int {
        switch kind {
        case .achievement: return 3
        case .challenge:   return 2
        case .toast:       return 1
        case .gain:        return 0
        }
    }

    var duration: TimeInterval {
        let base: TimeInterval
        switch kind {
        case .achievement: base = 4.0
        case .challenge:   base = 3.5
        case .toast:       base = 3.2
        case .gain:        base = 1.8
        }
        return base + (UIAccessibility.isVoiceOverRunning ? 2.5 : 0)
    }
}

// MARK: - Kolejka (jedno zdarzenie naraz)
final class FeedbackQueue: ObservableObject {
    @Published private(set) var current: FeedbackItem?

    private var pending: [FeedbackItem] = []
    private var isShowing = false

    func enqueue(_ item: FeedbackItem) {
        pending.append(item)
        pending.sort { $0.priority > $1.priority }
        showNextIfIdle()
    }

    private func showNextIfIdle() {
        guard !isShowing, !pending.isEmpty else { return }
        isShowing = true
        let item = pending.removeFirst()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            current = item
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + item.duration) { [weak self] in
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.current = nil }
            self.isShowing = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                self.showNextIfIdle()
            }
        }
    }
}

// MARK: - Nakładka
struct FeedbackOverlay: View {
    @ObservedObject var vm: AppViewModel

    @StateObject private var queue = FeedbackQueue()
    @State private var lastExp = 0
    @State private var lastGold = 0
    @State private var lastToast: String?

    @ObservedObject private var game = GameStore.shared

    var body: some View {
        VStack(spacing: DS.Space.xs) {
            if let item = queue.current {
                FeedbackBubble(item: item)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(item.id)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Space.m)
        .padding(.top, DS.Space.xs)
        .allowsHitTesting(false)
        .onAppear {
            lastExp = vm.experience
            lastGold = vm.gold
        }
        .onChange(of: vm.showAchievementBanner) { _, isOn in
            guard isOn, let ach = vm.newlyUnlockedAchievement else { return }
            queue.enqueue(FeedbackItem(kind: .achievement(ach)))
        }
        .onChange(of: vm.showChallengeCompletedBanner) { _, isOn in
            guard isOn else { return }
            queue.enqueue(FeedbackItem(kind: .challenge))
        }
        .onChange(of: game.toast) { _, new in
            guard let text = new, text != lastToast else { return }
            lastToast = text
            queue.enqueue(FeedbackItem(kind: .toast(text)))
        }
        .onChange(of: vm.experience) { old, new in
            guard new > old else { lastExp = new; return }
            lastExp = new
            queue.enqueue(FeedbackItem(kind: .gain(xp: new - old, gold: 0)))
        }
        .onChange(of: vm.gold) { old, new in
            guard new > old else { lastGold = new; return }
            lastGold = new
            queue.enqueue(FeedbackItem(kind: .gain(xp: 0, gold: new - old)))
        }
    }
}

struct FeedbackBubble: View {
    let item: FeedbackItem

    @ViewBuilder
    var body: some View {
        switch item.kind {
        case .achievement(let ach):
            AchievementBannerView(achievement: ach)
        case .challenge:
            ChallengeCompletedBannerView()
        case .toast(let text):
            Text(text)
                .font(.dsLabel)
                .foregroundStyle(Color.white)
                .padding(.horizontal, DS.Space.m)
                .padding(.vertical, DS.Space.xs)
                .background(Capsule().fill(Color.black.opacity(0.82)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isStaticText)
        case .gain(let xp, let gold):
            HStack(spacing: DS.Space.xs) {
                if xp > 0 {
                    Label("+\(xp) XP", systemImage: "bolt.fill")
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.blue))
                }
                if gold > 0 {
                    Label("+\(gold)", systemImage: "circle.fill")
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.orange))
                }
            }
            .font(.dsMeta.weight(.bold))
            .accessibilityLabel(xp > 0 ? "Plus \(xp) XP" : "Plus \(gold) złota")
        }
    }
}
