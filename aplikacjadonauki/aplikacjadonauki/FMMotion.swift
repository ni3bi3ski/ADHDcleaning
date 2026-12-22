import SwiftUI

struct FMGoldCounter: View {
    let value: Int

    var body: some View {
        HStack(spacing: 6) {
            PixelIconView(kind: .coin, size: 20)
            Text("\(value)")
                .font(FMFont.number)
                .contentTransition(.numericText(value: Double(value)))
        }
        .animation(.snappy, value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Złoto")
        .accessibilityValue("\(value)")
    }
}

struct FMBurstValues {
    var radius: CGFloat = 0
    var opacity: Double = 0
}

struct FMCompleteBurst: View {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !reduceMotion {
            Color.clear
                .frame(width: 1, height: 1)
                .keyframeAnimator(initialValue: FMBurstValues(), trigger: trigger) { _, v in
                    ZStack {
                        ForEach(0..<8, id: \.self) { i in
                            let a = Double(i) / 8 * 2 * Double.pi
                            Rectangle()
                                .fill(i.isMultiple(of: 2) ? FMColor.gold : Color.white)
                                .frame(width: 8, height: 8)
                                .offset(x: CGFloat(cos(a)) * v.radius, y: CGFloat(sin(a)) * v.radius)
                                .opacity(v.opacity)
                        }
                    }
                } keyframes: { _ in
                    KeyframeTrack(\.radius) { CubicKeyframe(70, duration: 0.5) }
                    KeyframeTrack(\.opacity) {
                        LinearKeyframe(1, duration: 0.05)
                        LinearKeyframe(1, duration: 0.25)
                        LinearKeyframe(0, duration: 0.2)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

struct FMHitValues {
    var x: CGFloat = 0
    var flash: Double = 0
}

struct FMHitModifier: ViewModifier {
    let trigger: Int
    var color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: FMHitValues(), trigger: trigger) { view, v in
                view
                    .offset(x: reduceMotion ? 0 : v.x)
                    .overlay { color.opacity(v.flash).allowsHitTesting(false) }
            } keyframes: { _ in
                KeyframeTrack(\.x) {
                    LinearKeyframe(-7, duration: 0.05)
                    LinearKeyframe(7, duration: 0.06)
                    LinearKeyframe(-4, duration: 0.06)
                    LinearKeyframe(0, duration: 0.06)
                }
                KeyframeTrack(\.flash) {
                    LinearKeyframe(0.35, duration: 0.05)
                    LinearKeyframe(0, duration: 0.25)
                }
            }
            .sensoryFeedback(.warning, trigger: trigger)
    }
}

struct FMDamageOnDecrease: ViewModifier {
    let value: Int
    @State private var hits = 0

    func body(content: Content) -> some View {
        content
            .modifier(FMHitModifier(trigger: hits, color: .red))
            .onChange(of: value) { old, new in
                if new < old { hits += 1 }
            }
    }
}

struct FMPulseModifier: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .phaseAnimator([false, true], trigger: trigger) { view, big in
                view.scaleEffect(big && !reduceMotion ? 1.12 : 1)
            } animation: { big in
                big ? .spring(duration: 0.18, bounce: 0.5) : .smooth(duration: 0.25)
            }
            .sensoryFeedback(.success, trigger: trigger)
    }
}

struct FMJumpModifier: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, y in
                view.offset(y: reduceMotion ? 0 : y)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(-12, duration: 0.12)
                    CubicKeyframe(0, duration: 0.18)
                    CubicKeyframe(-5, duration: 0.08)
                    CubicKeyframe(0, duration: 0.1)
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: trigger)
    }
}

extension View {
    func fmHit(trigger: Int, color: Color = .red) -> some View { modifier(FMHitModifier(trigger: trigger, color: color)) }
    func fmDamage(on value: Int) -> some View { modifier(FMDamageOnDecrease(value: value)) }
    func fmPulse(trigger: Int) -> some View { modifier(FMPulseModifier(trigger: trigger)) }
    func fmJump(trigger: Int) -> some View { modifier(FMJumpModifier(trigger: trigger)) }
}

struct FMLevelUpRays: View {
    @State private var start = Date()
    @State private var finished = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: finished)) { tl in
                let t = tl.date.timeIntervalSince(start)
                Canvas { ctx, size in
                    guard t < 2.0 else { return }
                    let p = min(1, t / 1.6)
                    let cx = Double(size.width) / 2
                    let cy = Double(size.height) * 0.4
                    let px = 6.0
                    for i in 0..<16 {
                        let a = Double(i) / 16 * 2 * Double.pi
                        for k in 0..<4 {
                            let r = 30 + (240 * p) + Double(k) * 14
                            let x = ((cx + cos(a) * r) / px).rounded() * px
                            let y = ((cy + sin(a) * r) / px).rounded() * px
                            let color = i.isMultiple(of: 2) ? FMColor.gold : Color.white
                            ctx.fill(Path(CGRect(x: x, y: y, width: px, height: px)),
                                     with: .color(color.opacity((1 - p) * (1 - Double(k) * 0.2))))
                        }
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                start = Date()
                try? await Task.sleep(for: .seconds(2.2))
                finished = true
            }
        }
    }
}

#Preview("Ruch") {
    struct Demo: View {
        @State private var n = 0
        @State private var gold = 120
        var body: some View {
            VStack(spacing: 32) {
                FMGoldCounter(value: gold)
                Text("Boss").padding().fmPanel().fmHit(trigger: n)
                Text("🐾").font(.largeTitle).fmJump(trigger: n)
                Text("Kup").padding().fmPanel().fmPulse(trigger: n)
                Button("Odpal") { n += 1; gold += 15 }.frame(minHeight: 44)
            }.padding()
        }
    }
    return Demo()
}
