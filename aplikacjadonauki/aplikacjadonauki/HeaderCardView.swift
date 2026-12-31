import SwiftUI

// MARK: - HeaderCardView
struct HeaderCardView: View {
    let level: Int
    let streak: Int
    let experience: Int
    let levelProgress: Double
    let xpForNextLevel: Int
    var onShowStats: (() -> Void)? = nil

    var isMasterLevel: Bool { level >= 30 }

    @State private var animatedProgress: Double = 0
    @State private var glowPulse: Bool = false

    private var cardColors: [Color] {
        isMasterLevel ? LevelPalette.master : levelGradient
    }

    private var levelGradient: [Color] {
        switch level {
        case 1...2: return LevelPalette.novice
        case 3...4: return LevelPalette.apprentice
        case 5...6: return LevelPalette.adept
        case 7...8: return LevelPalette.expert
        case 9:     return LevelPalette.master
        default:    return LevelPalette.legend
        }
    }

    private var streakWord: String {
        if L10n.isEnglish { return streak == 1 ? "week" : "weeks" }
        if streak == 1 { return "tydzień" }
        let last = streak % 10
        let last100 = streak % 100
        return (2...4).contains(last) && !(12...14).contains(last100) ? "tygodnie" : "tygodni"
    }

    private var xpRemaining: Int {
        isMasterLevel ? 0 : max(0, Int((Double(xpForNextLevel) * (1 - levelProgress)).rounded(.up)))
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // — Gradient tło
            RoundedRectangle(cornerRadius: FocusRadius.card)
                .fill(LinearGradient(colors: cardColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(maxWidth: .infinity)

            // — Dekoracyjne kółka w tle
            GeometryReader { geo in
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 160, height: 160)
                    .offset(x: geo.size.width - 80, y: -60)
                Circle()
                    .fill(Color.white.opacity(0.05))
                    .frame(width: 100, height: 100)
                    .offset(x: geo.size.width - 50, y: 30)
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 70, height: 70)
                    .offset(x: 20, y: 90)
            }
            .clipped()

            // — Treść
            VStack(alignment: .leading, spacing: FocusSpace.l) {
                // Górny wiersz: level badge + XP + stats
                HStack(alignment: .top) {
                    // Level badge
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.2))
                                    .frame(width: 48, height: 48)
                                if isMasterLevel {
                                    Text("").font(.title2)
                                } else {
                                    Text("\(level)")
                                        .font(Font.system(.title2, design: .rounded).weight(.black))
                                        .foregroundStyle(.white)
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.isEnglish ? (isMasterLevel ? "Master of Cleanliness" : "Level \(level)") : (isMasterLevel ? "Mistrz Czystości" : "Poziom \(level)"))
                                    .font(.title3).bold()
                                    .foregroundStyle(.white)
                                Text(isMasterLevel
                                     ? (L10n.isEnglish ? "MAX level — Legend!" : "Poziom MAX — Legenda!")
                                     : (L10n.isEnglish ? "\(xpRemaining) XP to level up" : "Jeszcze \(xpRemaining) XP do awansu"))
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }
                    }

                    Spacer()

                    // XP pill + stats button
                    VStack(alignment: .trailing, spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                                .font(FocusType.metaStrong)
                                .foregroundStyle(.white.opacity(0.85))
                            Text("\(experience) XP")
                                .font(.subheadline).bold()
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, FocusSpace.m).padding(.vertical, 6)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Capsule())

                        if let action = onShowStats {
                            Button(action: action) {
                                HStack(spacing: 4) {
                                    Image(systemName: "chart.bar.fill")
                                    Text("Statystyki")
                                }
                                .font(FocusType.metaStrong)
                                .foregroundStyle(.white)
                                .padding(.horizontal, FocusSpace.m).padding(.vertical, 6)
                                .background(Color.white.opacity(0.16))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Streak row
                HStack(spacing: 8) {
                    Text("")
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L10n.isEnglish ? "Streak: \(streak) \(streakWord) in a row" : "Seria \(streak) \(streakWord) z rzędu")
                            .font(.subheadline).bold()
                            .foregroundStyle(.white)
                        if streak >= 7 {
                            Text(L10n.isEnglish ? "Absolute fire! Keep it up " : "Absolutny ogień! Tak trzymaj ")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                        } else if streak >= 3 {
                            Text(L10n.name("Budujesz momentum!"))
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                        } else if streak == 0 {
                            Text(L10n.name("Zacznij dzisiaj — pierwszy krok!"))
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }
                    Spacer()
                    if streak >= 7 {
                        Text(L10n.name("W ogniu!"))
                            .font(FocusType.metaStrong)
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Color.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: FocusRadius.control))

                // XP Progress bar
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            // Track
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white.opacity(0.20))
                                .frame(height: 10)
                            // Fill
                            RoundedRectangle(cornerRadius: 8)
                                .fill(LinearGradient(
                                    colors: [.white.opacity(0.95), .white.opacity(0.65)],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                                .frame(width: geo.size.width * animatedProgress, height: 10)
                                .animation(.spring(response: 0.7, dampingFraction: 0.75), value: animatedProgress)
                            // Shine
                            RoundedRectangle(cornerRadius: 8)
                                .fill(LinearGradient(
                                    colors: [.white.opacity(0.5), .clear],
                                    startPoint: .top, endPoint: .bottom
                                ))
                                .frame(width: geo.size.width * animatedProgress, height: 5)
                                .animation(.spring(response: 0.7, dampingFraction: 0.75), value: animatedProgress)
                        }
                    }
                    .frame(height: 10)

                    HStack {
                        Text(L10n.isEnglish ? (isMasterLevel ? "MAX level " : "Progress to level \(level + 1)") : (isMasterLevel ? "Poziom MAX " : "Postęp do poziomu \(level + 1)"))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.70))
                        Spacer()
                        Text(isMasterLevel ? "100%" : "\(Int(levelProgress * 100))%")
                            .font(FocusType.metaStrong)
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(FocusSpace.l)
        }
        .clipShape(RoundedRectangle(cornerRadius: FocusRadius.card))
        .shadow(color: cardColors[0].opacity(0.45), radius: 20, x: 0, y: 8)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.75).delay(0.2)) {
                animatedProgress = isMasterLevel ? 1.0 : levelProgress
            }
        }
        .onChange(of: levelProgress) { _, val in
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
                animatedProgress = isMasterLevel ? 1.0 : val
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        HeaderCardView(level: 3, streak: 5, experience: 350, levelProgress: 0.60, xpForNextLevel: 300, onShowStats: {})
        HeaderCardView(level: 10, streak: 14, experience: 1500, levelProgress: 1.0, xpForNextLevel: 0, onShowStats: {})
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
