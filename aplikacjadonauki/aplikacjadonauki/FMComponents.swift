import SwiftUI

private func fmc(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }

enum FMSprites {
    static let common = ["........", "..cccc..", ".caaaac.", ".cabaac.", ".caaaac.", "..cccc..", "........", "........"]
    static let rare   = ["...cc...", "..cbac..", ".cbaaac.", "cbaaaaac", ".caaaac.", "..caac..", "...cc...", "........"]
    static let epic   = ["...cc...", "...ac...", "cccaaccc", ".caabac.", "..caac..", ".caccac.", "ca....ac", "c......c"]
    static let legendary = ["c..cc..c", "cc.aa.cc", "caaaaaac", "caabbaac", "caaaaaac", "cccccccc", "........", "........"]

    static let hero = [
        "......pppp......", ".....pppppp.....", "....hhhhhhhh....", "...hhHHhhhhhh...",
        "...hhhhhhhhhh...", "...hssssssssh...", "...hsessssesh...", "....ssssssss....",
        "....sssmmsss....", "...gcccccccccg..", "..ccccgccgcccc..", "..ccccccccccccw.",
        "..sccccbbccccsw.", "..sccccccccccsw.", "....cccccccc..w.", "....ccCCCCcc..g.",
        "....lll..lll....", "...llll..llll...",
    ]
    static let heroPalette: [Character: Color] = [
        "p": fmc(0.85, 0.20, 0.25), "h": fmc(0.62, 0.66, 0.74), "H": fmc(0.88, 0.91, 0.96),
        "s": fmc(0.96, 0.78, 0.62), "e": fmc(0.10, 0.09, 0.14), "m": fmc(0.75, 0.30, 0.30),
        "c": fmc(0.24, 0.40, 0.82), "C": fmc(0.14, 0.24, 0.55), "g": fmc(1.0, 0.80, 0.25),
        "b": fmc(0.50, 0.32, 0.16), "w": fmc(0.85, 0.88, 0.92), "l": fmc(0.20, 0.16, 0.26),
    ]

    static let scroll = [
        ".oooooooooo.", "owwwwwwwwwwo", "owddddddwwwo", "owwwwwwwwwwo", "owddddwwwwwo",
        "owwwwwwwwwwo", "owdddddddwwo", "owwwwwwwwwwo", ".oooooooooo.",
    ]
    static let scrollPalette: [Character: Color] = [
        "o": fmc(0.48, 0.30, 0.14), "w": fmc(0.97, 0.90, 0.72), "d": fmc(0.62, 0.45, 0.25),
    ]
    static let warning = [
        "..rrrrrr..", ".rrrrrrrr.", "rrrrwwrrrr", "rrrrwwrrrr", "rrrrwwrrrr",
        "rrrrwwrrrr", "rrrrrrrrrr", "rrrrwwrrrr", ".rrrrrrrr.", "..rrrrrr..",
    ]
    static let warningPalette: [Character: Color] = ["r": fmc(0.85, 0.20, 0.22), "w": .white]
    static let check = [
        "..gggggg..", ".gggggggg.", "ggggggggwg", "gggggggwwg", "gwggggwwgg",
        "gwwggwwggg", "gggwwwgggg", "ggggwggggg", ".gggggggg.", "..gggggg..",
    ]
    static let checkPalette: [Character: Color] = ["g": fmc(0.20, 0.65, 0.35), "w": .white]
    static let trophy = [
        "g.gggggg.g", "gggggggggg", "gggggggggg", ".gggggggg.", "..gggggg..",
        "...gggg...", "....gg....", "....gg....", "..gggggg..", ".bbbbbbbb.",
    ]
    static let trophyPalette: [Character: Color] = ["g": fmc(1.0, 0.80, 0.25), "b": fmc(0.50, 0.32, 0.16)]
}

enum FMRarity: CaseIterable {
    case common, rare, epic, legendary

    init(_ difficulty: TaskDifficulty) {
        switch difficulty {
        case .easy:   self = .common
        case .medium: self = .rare
        case .hard:   self = .epic
        }
    }

    var title: String {
        switch self {
        case .common: return "Zwykłe"
        case .rare: return "Rzadkie"
        case .epic: return "Epickie"
        case .legendary: return "Legendarne"
        }
    }

    var tint: Color {
        switch self {
        case .common: return fmc(0.18, 0.62, 0.32)
        case .rare: return fmc(0.20, 0.50, 0.95)
        case .epic: return fmc(0.62, 0.30, 0.90)
        case .legendary: return fmc(1.0, 0.72, 0.15)
        }
    }

    var rows: [String] {
        switch self {
        case .common: return FMSprites.common
        case .rare: return FMSprites.rare
        case .epic: return FMSprites.epic
        case .legendary: return FMSprites.legendary
        }
    }
}

struct FMRarityIcon: View {
    let rarity: FMRarity
    var size: CGFloat = 24

    var body: some View {
        PixelGridView(
            rows: rarity.rows,
            palette: ["a": rarity.tint, "b": Color.white.opacity(0.85), "c": Color.black.opacity(0.6)],
            size: size
        )
        .accessibilityHidden(true)
    }
}

struct FMRarityBadge: View {
    let rarity: FMRarity

    var body: some View {
        HStack(spacing: 4) {
            FMRarityIcon(rarity: rarity, size: 16)
            Text(rarity.title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(FMColor.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}

struct FMHeroSprite: View {
    var size: CGFloat = 96
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let sprite = PixelGridView(rows: FMSprites.hero, palette: FMSprites.heroPalette, size: size)
            .accessibilityLabel("Awatar bohatera")
        if Calm.isOn || reduceMotion {
            sprite
        } else {
            sprite.phaseAnimator([0, 1]) { view, p in
                view.offset(y: CGFloat(p) * 2)
            } animation: { _ in .easeInOut(duration: 0.9) }
        }
    }
}

enum FMStateKind { case loading, empty, error, success }

struct FMStateView: View {
    let kind: FMStateKind
    let title: String
    var message: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var tint: Color {
        switch kind {
        case .loading: return .blue
        case .empty: return .orange
        case .error: return .red
        case .success: return .green
        }
    }

    @ViewBuilder private var art: some View {
        switch kind {
        case .empty: PixelGridView(rows: FMSprites.scroll, palette: FMSprites.scrollPalette, size: 96)
        case .error: PixelGridView(rows: FMSprites.warning, palette: FMSprites.warningPalette, size: 80)
        case .success: PixelGridView(rows: FMSprites.check, palette: FMSprites.checkPalette, size: 80)
        case .loading: FMLoadingCoins()
        }
    }

    var body: some View {
        VStack(spacing: FMSpace.m) {
            art.frame(minHeight: 88).accessibilityHidden(true)
            Text(title)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(FMColor.secondaryText)
                    .multilineTextAlignment(.center)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(FMPixelButtonStyle(tint: tint))
                    .padding(.top, FMSpace.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .fmPanel(accent: tint, padding: FMSpace.xl)
        .scaleEffect(appeared || reduceMotion ? 1 : 0.94)
        .opacity(appeared ? 1 : 0)
        .onAppear { withAnimation(.spring(duration: 0.4, bounce: 0.3)) { appeared = true } }
        .accessibilityElement(children: .contain)
        .sensoryFeedback(trigger: kind) { _, new in
            switch new {
            case .success: return .success
            case .error: return .error
            default: return nil
            }
        }
    }
}

struct FMLoadingCoins: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            HStack(spacing: FMSpace.m) {
                ForEach(0..<3, id: \.self) { i in
                    PixelIconView(kind: .coin, size: 24)
                        .offset(y: reduceMotion ? 0 : CGFloat(-abs(sin(t * 4 + Double(i) * 0.7)) * 14))
                }
            }
        }
        .accessibilityLabel("Ładowanie")
    }
}

struct FMDayProgress: View {
    let done: Int
    let total: Int
    var accent: Color

    private var fraction: Double { total > 0 ? min(1, Double(done) / Double(total)) : 0 }
    private var finished: Bool { total > 0 && done >= total }

    var body: some View {
        VStack(alignment: .leading, spacing: FMSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Postęp dnia").font(FMFont.sectionTitle).foregroundStyle(FMColor.secondaryText)
                Spacer()
                Text("\(done)/\(total)")
                    .font(FMFont.number)
                    .contentTransition(.numericText(value: Double(done)))
            }
            bar
            if finished {
                Label("Dzień ukończony", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FMColor.success)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.snappy, value: done)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Postęp dnia")
        .accessibilityValue("\(done) z \(total) zadań")
    }

    private var bar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                FMNotchedRect(notch: 3).fill(FMColor.track)
                FMNotchedRect(notch: 3)
                    .fill(finished ? FMColor.success : accent)
                    .frame(width: fraction > 0 ? max(12, geo.size.width * fraction) : 0)
                    .animation(.snappy, value: fraction)
                if total >= 2 && total <= 12 {
                    ForEach(1..<total, id: \.self) { i in
                        Rectangle()
                            .fill(Color.black.opacity(0.35))
                            .frame(width: 2)
                            .offset(x: geo.size.width * CGFloat(i) / CGFloat(total) - 1)
                    }
                }
            }
        }
        .frame(height: 18)
        .clipShape(FMNotchedRect(notch: 3))
    }
}

struct FMLevelBadge: View {
    let level: Int
    var accent: Color

    var body: some View {
        ZStack {
            FMNotchedRect(notch: 4).fill(accent)
            FMNotchedRect(notch: 4).fill(Color.black.opacity(0.28))
            FMNotchedRect(notch: 4).stroke(Color.white.opacity(0.6), lineWidth: 2)
            PulseRing(color: accent)
            Text("\(level)")
                .font(.system(.title3, design: .rounded).weight(.black))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
        }
        .frame(width: 48, height: 48)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Poziom")
        .accessibilityValue("\(level)")
    }
}

struct FMRewardChip: View {
    let kind: PixelIconKind
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            PixelIconView(kind: kind, size: 16)
            Text(text).font(.footnote.weight(.bold))
        }
        .padding(.horizontal, FMSpace.m)
        .frame(minHeight: 32)
        .background(FMNotchedRect(notch: 3).fill(FMColor.track))
        .accessibilityElement(children: .combine)
    }
}

struct FMNextStepCard: View {
    let title: String
    let xp: Int
    let gold: Int
    var accent: Color
    let onDone: () -> Void
    @State private var burst = 0

    var body: some View {
        VStack(alignment: .leading, spacing: FMSpace.m) {
            Label("Następny krok", systemImage: "scope")
                .font(.footnote.weight(.heavy))
                .foregroundStyle(FMColor.secondaryText)
            Text(title)
                .font(.title2.weight(.bold))
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: FMSpace.s) { rewards }
                VStack(alignment: .leading, spacing: FMSpace.s) { rewards }
            }
            Button {
                burst += 1
                onDone()
            } label: {
                Label("Zrobione", systemImage: "checkmark")
            }
            .buttonStyle(FMPixelButtonStyle(tint: accent))
            .accessibilityHint("Oznacza zadanie jako zrobione i daje nagrodę")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fmPanel(accent: accent, padding: FMSpace.l, emphasized: true)
        .overlay { FMCompleteBurst(trigger: burst) }
        .sensoryFeedback(.success, trigger: burst)
    }

    @ViewBuilder private var rewards: some View {
        FMRewardChip(kind: .bolt, text: "+\(xp) XP")
        FMRewardChip(kind: .coin, text: "+\(gold)")
    }
}

struct FMShopAwning: View {
    var body: some View {
        Canvas { ctx, size in
            let stripe: CGFloat = 24
            let count = Int(ceil(size.width / stripe))
            for i in 0..<count {
                let color = i.isMultiple(of: 2) ? Color(red: 0.85, green: 0.22, blue: 0.25) : Color(red: 0.97, green: 0.93, blue: 0.82)
                let x = CGFloat(i) * stripe
                ctx.fill(Path(CGRect(x: x, y: 0, width: stripe, height: 20)), with: .color(color))
                for step in 0..<3 {
                    let w = stripe - CGFloat(step) * 8
                    ctx.fill(Path(CGRect(x: x + CGFloat(step) * 4, y: 20 + CGFloat(step) * 4, width: w, height: 4)),
                             with: .color(color))
                }
            }
        }
        .frame(height: 36)
        .accessibilityHidden(true)
    }
}

struct FMTrophyHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: FMSpace.m) {
            PixelGridView(rows: FMSprites.trophy, palette: FMSprites.trophyPalette, size: 60)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title3.weight(.bold))
                Text(subtitle).font(.subheadline).foregroundStyle(FMColor.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .fmPanel(accent: FMColor.gold, padding: FMSpace.m)
        .accessibilityElement(children: .combine)
    }
}

struct FMPomodoroRing: View {
    let progress: Double
    let remaining: TimeInterval
    let running: Bool
    var accent: Color = .red
    @ScaledMetric private var side: CGFloat = 200

    private var timeText: String {
        let s = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var body: some View {
        ZStack {
            Circle().stroke(FMColor.track, lineWidth: 16)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(accent, style: StrokeStyle(lineWidth: 16, lineCap: .butt, dash: [8, 3]))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: progress)
            VStack(spacing: 4) {
                Text(timeText)
                    .font(.system(.largeTitle, design: .monospaced).weight(.heavy))
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText(countsDown: true))
                Label(running ? "Skupienie" : "Pauza", systemImage: running ? "flame.fill" : "pause.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(FMColor.secondaryText)
            }
        }
        .frame(width: side, height: side)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Timer Pomodoro")
        .accessibilityValue("Zostało \(Int(remaining) / 60) minut \(Int(remaining) % 60) sekund. \(running ? "W trakcie" : "Wstrzymany")")
    }
}

#Preview("Stany") {
    ScrollView {
        VStack(spacing: 20) {
            FMStateView(kind: .empty, title: "Brak questów", message: "Dodaj pierwszy — zajmie 10 sekund.",
                        actionTitle: "Dodaj quest") { }
            FMStateView(kind: .error, title: "Nie udało się wczytać", message: "Sprawdź internet.",
                        actionTitle: "Spróbuj ponownie") { }
            FMStateView(kind: .success, title: "Zakupiono!")
            FMStateView(kind: .loading, title: "Ładuję sklep…")
        }.padding()
    }
}

#Preview("Główna – komponenty") {
    VStack(spacing: 16) {
        FMDayProgress(done: 3, total: 5, accent: .blue)
        FMDayProgress(done: 5, total: 5, accent: .blue)
        FMNextStepCard(title: "Wynieś śmieci", xp: 30, gold: 10, accent: .blue) { }
        HStack { ForEach(FMRarity.allCases, id: \.self) { FMRarityBadge(rarity: $0) } }
        FMHeroSprite()
        FMTrophyHeader(title: "Osiągnięcia", subtitle: "7 z 24 odblokowanych")
        FMShopAwning()
        FMPomodoroRing(progress: 0.4, remaining: 905, running: true)
    }
    .padding()
}
