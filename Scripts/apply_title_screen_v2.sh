#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
APP="aplikacjadonauki/aplikacjadonauki"

cat > "$APP/TitleScreenV2.swift" <<'SWIFT'
import SwiftUI

// MARK: - Ekran startowy (Kenney)
struct TitleScreenV2: View {
    let name: String
    let level: Int
    let streak: Int
    var onStart: () -> Void

    @State private var appeared = false

    private let gold = Color(red: 0.86, green: 0.71, blue: 0.26)
    private let goldLight = Color(red: 0.97, green: 0.88, blue: 0.58)

    private var isMaster: Bool { level >= 10 }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.05, blue: 0.07),
                         Color(red: 0.11, green: 0.10, blue: 0.14)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [gold.opacity(0.22), .clear],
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

                Spacer(minLength: 24)

                emblem
                    .scaleEffect(appeared ? 1 : 0.85)
                    .opacity(appeared ? 1 : 0)

                VStack(spacing: 6) {
                    Text("Witaj, \(name)")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(isMaster ? "Mistrz Czystości" : "Focus Master")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [goldLight, gold],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                .padding(.top, 22)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                HStack(spacing: 10) {
                    chip(icon: "star.fill", text: isMaster ? "MAX" : "Poziom \(level)")
                    chip(icon: "flame.fill", text: "Seria \(streak)")
                }
                .padding(.top, 18)
                .opacity(appeared ? 1 : 0)

                Spacer(minLength: 24)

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

    private var emblem: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 40, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [goldLight, gold.opacity(0.5)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 6
                )
                .frame(width: 168, height: 168)

            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .strokeBorder(Color.black.opacity(0.35), lineWidth: 3)
                .frame(width: 146, height: 146)

            Image(systemName: isMaster ? "trophy.fill" : "sparkles")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(
                    LinearGradient(colors: [goldLight, gold],
                                   startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: gold.opacity(0.5), radius: 12)
        }
        .accessibilityHidden(true)
    }

    private func chip(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(gold)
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
SWIFT

python3 - "$APP/ContentView.swift" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
text = p.read_text()

if "TitleScreenView(" not in text:
    print("UWAGA: nie znaleziono wywolania TitleScreenView(")
    sys.exit(0)

p.write_text(text.replace("TitleScreenView(", "TitleScreenV2("))
print("OK: ContentView uzywa TitleScreenV2")
PY

echo "OK: TitleScreenV2.swift"
echo

echo "Sprawdz diff:"
echo "  git status --short"
