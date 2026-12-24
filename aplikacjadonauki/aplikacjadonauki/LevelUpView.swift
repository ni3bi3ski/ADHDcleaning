import SwiftUI

struct LevelUpView: View {
    let newLevel: Int
    let experience: Int
    let totalTasks: Int
    let pointsGranted: Int
    let onClose: () -> Void

    @State private var appear = false
    @State private var spin = false
    @State private var burst = 0

    private var isMaster: Bool { newLevel >= 10 }
    private var palette: [Color] { isMaster ? [.yellow, .orange, .red] : [.yellow, .orange] }
    private var glow: Color { isMaster ? .orange : .purple }

    var body: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            RadialGradient(colors: [glow.opacity(0.55), .clear],
                           center: .center, startRadius: 10, endRadius: 380)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()
                badge

                VStack(spacing: 6) {
                    Text(isMaster ? "MISTRZ CZYSTOŚCI!" : "NOWY POZIOM!")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: palette,
                                                        startPoint: .leading, endPoint: .trailing))
                    Text(isMaster ? "Osiągnąłeś maksymalny poziom. Legenda!" : "Awansowałeś na poziom \(newLevel)")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 20)
                .animation(.easeOut(duration: 0.5).delay(0.35), value: appear)

                rewards
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 20)
                    .animation(.easeOut(duration: 0.5).delay(0.55), value: appear)

                Spacer()

                Button(action: onClose) {
                    Text(isMaster ? "Odbieram tytuł!" : "Super!")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            Capsule().fill(LinearGradient(colors: palette,
                                                          startPoint: .leading, endPoint: .trailing))
                        )
                        .shadow(color: Color.orange.opacity(0.5), radius: 12, x: 0, y: 5)
                }
                .buttonStyle(PressableStyle())
                .padding(.horizontal, 36)
                .padding(.bottom, 44)
                .opacity(appear ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.8), value: appear)
            }
            .padding(.horizontal)

            ConfettiBurst(trigger: burst)
                .offset(y: -90)
        }
        .sensoryFeedback(.success, trigger: burst)
        .onAppear {
            appear = true
            spin = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { burst += 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { burst += 1 }
        }
    }

    // MARK: - Odznaka
    private var badge: some View {
        ZStack {
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    Capsule()
                        .fill(palette[0].opacity(0.22))
                        .frame(width: 30, height: 150)
                        .offset(y: -130)
                        .rotationEffect(.degrees(Double(i) * 30))
                }
            }
            .rotationEffect(.degrees(spin ? 360 : 0))
            .animation(.linear(duration: 24).repeatForever(autoreverses: false), value: spin)

            PulseRing(color: palette[0])
                .frame(width: 150, height: 150)

            Circle()
                .fill(LinearGradient(colors: palette,
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 150, height: 150)
                .shadow(color: Color.orange.opacity(0.7), radius: 24)

            Circle()
                .strokeBorder(Color.white.opacity(0.5), lineWidth: 3)
                .frame(width: 150, height: 150)

            if isMaster {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(Color.white)
            } else {
                VStack(spacing: -4) {
                    Text("LVL")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text("\(newLevel)")
                        .font(.system(size: 72, weight: .black, design: .rounded))
                        .foregroundStyle(Color.white)
                }
            }
        }
        .frame(width: 150, height: 150)
        .scaleEffect(appear ? 1 : 0.2)
        .rotationEffect(.degrees(appear ? 0 : -25))
        .animation(.spring(response: 0.7, dampingFraction: 0.55), value: appear)
    }

    // MARK: - Nagrody
    private var rewards: some View {
        HStack(spacing: 10) {
            chip(icon: "plus.circle.fill", color: .yellow, text: "+\(pointsGranted) pkt")
            chip(icon: "checkmark.seal.fill", color: .green, text: "\(totalTasks) zadań")
            chip(icon: "bolt.fill", color: .blue, text: "\(experience) XP")
        }
    }

    private func chip(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(text)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.white.opacity(0.12)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
    }
}
