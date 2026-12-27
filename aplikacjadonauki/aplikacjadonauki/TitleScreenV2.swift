import SwiftUI

// MARK: - Ekran startowy (Kenney + ramka fantasy)
struct TitleScreenV2: View {
    let name: String
    let level: Int
    let streak: Int
    var onStart: () -> Void

    @State private var appeared = false


    private var isMaster: Bool { level >= 10 }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: FocusPalette.titleBackdrop,
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [FocusPalette.goldTitle.opacity(0.20), .clear],
                center: .top, startRadius: 20, endRadius: 420
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        HapticManager.impact(.light)
                        onStart()
                    } label: {
                        Text("Pomiń")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.white.opacity(0.75))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.10)))
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Pomiń ekran startowy")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Spacer(minLength: 20)

                framedCard
                    .scaleEffect(appeared ? 1 : 0.94)
                    .opacity(appeared ? 1 : 0)

                Spacer(minLength: 20)

                VStack(spacing: 10) {
                    Button {
                        HapticManager.impact(.medium)
                        SoundManager.shared.playMagic()
                        onStart()
                    } label: {
                        Text("Zaczynamy")
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background {
                                Image("kenneyButtonGreen")
                                    .resizable(capInsets: KenneyTheme.barCap, resizingMode: .stretch)
                            }
                            .clipShape(Capsule())
                    }
                    .buttonStyle(KenneyPressStyle())

                    Text("Jedno małe zadanie. Dasz radę!")
                        .font(.footnote)
                        .foregroundStyle(Color.white.opacity(0.55))
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)
                .opacity(appeared ? 1 : 0)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }

    private var framedCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black.opacity(0.35))

            Image("titleBorder")
                .resizable(capInsets: EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16),
                           resizingMode: .stretch)
                .opacity(0.95)

            VStack(spacing: 12) {
                Image(systemName: isMaster ? "trophy.fill" : "sparkles")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [FocusPalette.goldTitleLight, FocusPalette.goldTitle],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: FocusPalette.goldTitle.opacity(0.45), radius: 10)

                VStack(spacing: 4) {
                    Text("Witaj, \(name)")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(isMaster ? "Mistrz Czystości" : "Focus Master")
                        .font(Font.system(.title, design: .rounded).weight(.black))
                        .foregroundStyle(
                            LinearGradient(colors: [FocusPalette.goldTitleLight, FocusPalette.goldTitle],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }

                HStack(spacing: 10) {
                    chip(icon: "star.fill", text: isMaster ? "MAX" : "Poziom \(level)")
                    chip(icon: "flame.fill", text: "Seria \(streak)")
                }
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 34)
        }
        .frame(maxWidth: 330)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .combine)
    }

    private func chip(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(FocusPalette.goldTitle)
            Text(text)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.9))
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.white.opacity(0.08)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
    }
}
