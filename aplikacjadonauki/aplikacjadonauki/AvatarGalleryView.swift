import SwiftUI

#if DEBUG
// MARK: - Galeria kontrolna awatarów
// Ekran tylko w buildzie Debug. Pozwala obejrzeć sprita w każdym rozmiarze,
// w każdym nastroju i dla każdej rasy bez przechodzenia przez kreator postaci.
struct AvatarGalleryView: View {
    private let races: [PlayerRace] = [.human, .elf, .dwarf, .orc, .triton]
    private let sizes: [CGFloat] = [32, 48, 72, 96, 160]
    private let moods: [AvatarMood] = [.normal, .happy, .sad]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                section("Rozmiary") {
                    HStack(alignment: .bottom, spacing: 16) {
                        ForEach(sizes, id: \.self) { s in
                            VStack(spacing: 4) {
                                PixelAvatarSprite(equipped: [:], size: s, animated: false)
                                    .frame(width: s, height: s)
                                Text("\(Int(s))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                section("Nastroje") {
                    HStack(spacing: 20) {
                        moodPreview(.normal, label: "Normalny")
                        moodPreview(.happy, label: "Radosny")
                        moodPreview(.sad, label: "Smutny")
                    }
                }

                section("Rasy") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 16)], spacing: 16) {
                        ForEach(races, id: \.self) { race in
                            VStack(spacing: 6) {
                                PixelAvatarSprite(equipped: [:], size: 88, animated: false)
                                    .frame(width: 88, height: 88)
                                    .environment(\.avatarRace, race)
                                Text(raceName(race))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                section("Animacja i Reduce Motion") {
                    HStack(spacing: 20) {
                        PixelAvatarSprite(equipped: [:], size: 96, animated: true)
                        PixelAvatarSprite(equipped: [:], size: 96, animated: false)
                    }
                    Text("Po lewej wersja animowana, po prawej statyczna. Przy włączonym Reduce Motion obie powinny być nieruchome.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("Galeria awatarów")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func moodPreview(_ mood: AvatarMood, label: String) -> some View {
        VStack(spacing: 6) {
            PixelAvatarSprite(equipped: [:], size: 88, animated: false, mood: mood)
                .frame(width: 88, height: 88)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func raceName(_ race: PlayerRace) -> String {
        switch race {
        case .human: return "Człowiek"
        case .elf: return "Elf"
        case .dwarf: return "Krasnolud"
        case .orc: return "Ork"
        case .triton: return "Tryton"
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
#endif
