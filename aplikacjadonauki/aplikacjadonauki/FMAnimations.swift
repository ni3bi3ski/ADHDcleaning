import SwiftUI

struct FMAnimatedNumber: View {
    let value: Int
    var tint: Color = .orange
    var font: Font = FMFont.bigNumber()

    var body: some View {
        Text("\(value)")
            .font(font)
            .foregroundStyle(tint)
            .monospacedDigit()
            .contentTransition(.numericText(value: Double(value)))
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: value)
            .accessibilityLabel("\(value)")
    }
}

struct FMRewardFloat: View {
    let trigger: Int
    let text: String
    let tint: Color
    @State private var visible = false

    var body: some View {
        Text(text)
            .font(FMFont.captionStrong())
            .foregroundStyle(Color.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(tint.gradient))
            .shadow(color: tint.opacity(0.35), radius: 8, x: 0, y: 4)
            .scaleEffect(visible ? 1 : 0.72)
            .offset(y: visible ? -54 : 0)
            .opacity(visible ? 0 : 1)
            .allowsHitTesting(false)
            .onChange(of: trigger) { _, _ in
                visible = false
                withAnimation(.easeOut(duration: 0.18)) { visible = true }
                withAnimation(.easeIn(duration: 0.8).delay(0.18)) { visible = true }
            }
    }
}

struct FMHPLossEffect: ViewModifier {
    let trigger: Int
    @State private var flash = false
    @State private var offset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(x: offset)
            .overlay {
                if flash {
                    RoundedRectangle(cornerRadius: FMRadius.large)
                        .strokeBorder(Color.red.opacity(0.65), lineWidth: 2)
                        .transition(.opacity)
                }
            }
            .onChange(of: trigger) { _, _ in
                guard !reduceMotion else { return }
                flash = true
                withAnimation(.linear(duration: 0.08).repeatCount(3, autoreverses: true)) { offset = -5 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.easeOut(duration: 0.2)) { offset = 0; flash = false }
                }
            }
    }
}

extension View {
    func fmHPLoss(trigger: Int) -> some View { modifier(FMHPLossEffect(trigger: trigger)) }
}

struct FMBossStrikeEffect: View {
    let trigger: Int
    let tint: Color
    @State private var strike = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if strike {
                Canvas { context, size in
                    var slash = Path()
                    slash.move(to: CGPoint(x: size.width * 0.12, y: size.height * 0.18))
                    slash.addLine(to: CGPoint(x: size.width * 0.88, y: size.height * 0.82))
                    context.stroke(slash, with: .color(tint.opacity(0.95)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    for index in 0..<6 {
                        let angle = Double(index) * Double.pi / 3
                        let radius = min(size.width, size.height) * 0.24
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let point = CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius)
                        context.fill(Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)), with: .color(.yellow))
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 1.08)))
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.14)) { strike = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
                withAnimation(.easeIn(duration: 0.18)) { strike = false }
            }
        }
    }
}

struct FMPomodoroDial: View {
    let remaining: TimeInterval
    let total: TimeInterval
    let tint: Color
    var size: CGFloat = 188

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(max(1 - remaining / total, 0), 1)
    }

    private var timeText: String {
        let seconds = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        ZStack {
            Circle().stroke(Color(.systemFill), lineWidth: 14)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(AngularGradient(colors: [tint.opacity(0.45), tint, tint.opacity(0.85)], center: .center), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)
            VStack(spacing: 4) {
                Image(systemName: "timer").font(.system(.title3, design: .rounded, weight: .bold)).foregroundStyle(tint)
                Text(timeText).font(.system(.largeTitle, design: .rounded, weight: .black)).monospacedDigit().foregroundStyle(FMTheme.primaryText).contentTransition(.numericText())
                Text("Pomodoro").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Timer Pomodoro")
        .accessibilityValue("Pozostało \(timeText)")
    }
}

struct FMPetReaction: View {
    let emoji: String
    let trigger: Int
    let tint: Color
    @State private var bounce = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(emoji)
            .font(.system(size: 48))
            .scaleEffect(bounce ? 1.16 : 1)
            .offset(y: bounce ? -6 : 0)
            .frame(width: 84, height: 84)
            .background(Circle().fill(tint.opacity(0.13)))
            .overlay(Circle().strokeBorder(tint.opacity(0.25), lineWidth: 1))
            .onChange(of: trigger) { _, _ in
                guard !reduceMotion else { return }
                withAnimation(.spring(response: 0.28, dampingFraction: 0.48)) { bounce = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { bounce = false }
                }
            }
            .accessibilityHidden(true)
    }
}

struct FMCompletionShine: ViewModifier {
    let isActive: Bool
    let tint: Color

    func body(content: Content) -> some View {
        content
            .overlay {
                if isActive {
                    RoundedRectangle(cornerRadius: FMRadius.medium, style: .continuous)
                        .strokeBorder(tint.opacity(0.65), lineWidth: 2)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: isActive)
    }
}

extension View {
    func fmCompletionShine(_ active: Bool, tint: Color) -> some View { modifier(FMCompletionShine(isActive: active, tint: tint)) }
}
