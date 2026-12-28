import SwiftUI

/// Górny pasek: poziom, HP, XP, złoto i seria w jednym wierszu.
struct HUDView: View {
    @ObservedObject var vm: AppViewModel
    var accent: Color = .blue
    var atTop: Bool = true

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let maxHP = 100

    private var hpFraction: Double {
        min(max(Double(vm.playerHP) / Double(maxHP), 0), 1)
    }

    private var hpTint: Color {
        vm.playerHP < 30 ? Dopamine.candy : Dopamine.rgb(0x16B36B)
    }

    var body: some View {
        HStack(spacing: 10) {
            levelBadge
            VStack(alignment: .leading, spacing: 4) {
                hpBar
                xpBar
            }
            goldChip
            streakChip
        }
        .frame(maxWidth: 720)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            Group {
                if reduceTransparency {
                    FocusPalette.surface
                } else {
                    Rectangle().fill(.ultraThinMaterial)
                }
            }
            .ignoresSafeArea(edges: atTop ? .top : .bottom)
        }
        .overlay(alignment: atTop ? .bottom : .top) { Divider() }
    }

    private var levelBadge: some View {
        ZStack {
            Circle().stroke(accent.opacity(0.2), lineWidth: 4)
            Circle()
                .trim(from: 0, to: vm.isMasterLevel ? 1 : vm.levelProgress)
                .stroke(accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: vm.levelProgress)
            Text("\(vm.level)")
                .font(FocusType.metaStrong)
                .foregroundStyle(FocusPalette.text)
                .contentTransition(.numericText())
        }
        .frame(width: 40, height: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Poziom")
        .accessibilityValue("\(vm.level)")
    }

    private var hpBar: some View {
        HStack(spacing: 6) {
            PixelIconView(kind: .heart, size: 16)
                .frame(width: 16)
            KenneyProgressBar(progress: hpFraction, tint: hpTint, height: 10)
            Text("HP \(vm.playerHP)")
                .font(FocusType.metaStrong)
                .monospacedDigit()
                .foregroundStyle(FocusPalette.text)
                .frame(width: 56, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("HP")
        .accessibilityValue("\(vm.playerHP) na \(maxHP)")
    }

    private var xpBar: some View {
        HStack(spacing: 6) {
            PixelIconView(kind: .bolt, size: 16)
                .frame(width: 16)
            KenneyProgressBar(
                progress: vm.isMasterLevel ? 1 : vm.levelProgress,
                tint: Dopamine.cobalt,
                height: 10
            )
            Text(vm.isMasterLevel
                 ? "XP MAX"
                 : "XP \(Int(Double(vm.xpForNextLevel) * vm.levelProgress))/\(vm.xpForNextLevel)")
                .font(FocusType.metaStrong)
                .monospacedDigit()
                .foregroundStyle(FocusPalette.text)
                .frame(width: 80, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Doświadczenie")
        .accessibilityValue(vm.isMasterLevel ? "Maksymalny poziom" : "\(Int(vm.levelProgress * 100)) procent")
    }

    private var goldChip: some View {
        chip(kind: .coin, text: "\(vm.gold)", tint: .yellow)
            .animation(.snappy, value: vm.gold)
            .frame(minWidth: 64)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Złoto")
            .accessibilityValue("\(vm.gold)")
    }

    private var streakChip: some View {
        chip(kind: .flame, text: "\(vm.streak)", tint: .orange)
            .animation(.snappy, value: vm.streak)
            .frame(minWidth: 56)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Seria dni")
            .accessibilityValue("\(vm.streak)")
    }

    private func chip(kind: PixelIconKind, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            PixelIconView(kind: kind, size: 16)
            Text(text)
                .font(FocusType.metaStrong)
                .monospacedDigit()
                .foregroundStyle(FocusPalette.text)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(tint.opacity(0.35)))
    }
}
