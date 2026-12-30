import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showResetConfirm = false
    @State private var showReminders = false
    @AppStorage(Calm.key) private var calm = true

    private let availableColors: [(name: String, color: Color)] = [
        ("Niebieski", .blue), ("Fioletowy", .purple), ("Różowy", .pink),
        ("Czerwony", .red), ("Pomarańczowy", .orange), ("Żółty", .yellow),
        ("Zielony", .green), ("Miętowy", .mint), ("Turkusowy", .teal),
        ("Indygo", .indigo)
    ]

    var body: some View {
        NavigationStack {
            Form {
                profilSection
                personalizacjaSection
                dzwiekSection
                przypomnieniaSection
                graSection
                informacjeSection
                #if DEBUG
                debugSection
                #endif
                strefaNiebezpiecznaSection
            }
            .font(.footnote)
            .environment(\.defaultMinListRowHeight, 36)
            .listSectionSpacing(.compact)
            .navigationTitle("Ustawienia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
            .sheet(isPresented: $showReminders) { ReminderSettingsView(vm: vm) }
            .confirmationDialog(
                "Resetować wszystkie dane?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Resetuj", role: .destructive) {
                    vm.resetAll()
                    dismiss()
                }
                Button("Anuluj", role: .cancel) {}
            } message: {
                Text("Stracisz cały postęp, XP i gold. Tej operacji nie da się cofnąć.")
            }
        }
    }

    // MARK: - Konto

    private var profilSection: some View {
        Section {
            NavigationLink {
                AccountAuthView(vm: vm)
            } label: {
                Label(AuthManager.shared.email == nil ? "Zaloguj się" : "Konto i synchronizacja",
                      systemImage: "person.crop.circle")
            }
        } header: {
            Text("Konto")
        } footer: {
            Text("Opcjonalne. Po zalogowaniu postęp synchronizuje się między urządzeniami.")
        }
    }

    // MARK: - Wygląd

    private var personalizacjaSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("Motyw")
                    .font(.footnote.weight(.semibold))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: FocusSpace.s),
                                         count: 2),
                          spacing: FocusSpace.s) {
                    ForEach(AppTheme.allCases) { theme in
                        themeCard(theme)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Własny kolor akcentu")
                    .font(.footnote.weight(.semibold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(availableColors, id: \.name) { item in
                            Button {
                                settings.accentColorName = item.name
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(item.color)
                                        .frame(width: 30, height: 30)
                                    if settings.accentColorName == item.name {
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(item.name)
                            .accessibilityAddTraits(settings.accentColorName == item.name
                                                    ? [.isSelected] : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Toggle("Tryb spokojny", isOn: $calm)

            FantasyFontSection()
        } header: {
            Text("Wygląd")
        }
    }

    // MARK: - Dźwięk

    private var dzwiekSection: some View {
        SoundSettingsSection()
    }

    private func themeCard(_ theme: AppTheme) -> some View {
        let selected = SettingsStore.storedTheme == theme

        return Button {
            settings.apply(theme)
            calm = theme.calmByDefault
            HapticManager.selection()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: theme.icon)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(theme.tint)
                    Text(theme.title)
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.text)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(theme.tint)
                    }
                }

                Text(theme.subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(FocusPalette.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Capsule()
                    .fill(theme.gradient)
                    .frame(height: 6)
            }
            .padding(FocusSpace.s)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(selected ? theme.tint.opacity(0.12) : FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(selected ? theme.tint.opacity(0.5) : FocusPalette.border,
                                  lineWidth: selected ? 1.5 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityHint("Ustawia akcent \(theme.accentName)")
    }

    // MARK: - Przypomnienia

    private var przypomnieniaSection: some View {
        Section {
            Button {
                showReminders = true
            } label: {
                HStack {
                    Label("Godziny przypomnień", systemImage: "bell.badge.fill")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .foregroundStyle(.primary)

            NotificationSettingsSection()
        } header: {
            Text("Przypomnienia")
        }
    }

    // MARK: - Gra

    private var graSection: some View {
        GameSettingsSection()
    }

    private var versionText: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    // MARK: - Informacje

    private var informacjeSection: some View {
        Section {
            Link(destination: URL(string: "https://jarekzurawski.pl/focusmaster-terms.html")!) {
                Label("Regulamin", systemImage: "doc.text")
            }
            Link(destination: URL(string: "https://jarekzurawski.pl/focusmaster-privacy.html")!) {
                Label("Polityka prywatności", systemImage: "hand.raised")
            }
            Link(destination: URL(string: "mailto:kontakt@jarekzurawski.pl?subject=FocusMaster")!) {
                Label("Kontakt i pomoc", systemImage: "envelope")
            }
        } header: {
            Text("Informacje")
        }
    }

    #if DEBUG
    // MARK: - Debug

    private var debugSection: some View {
        Section {
            NavigationLink("Galeria awatarów") { AvatarGalleryView() }
        } header: {
            Text("Debug")
        } footer: {
            Text("Widoczne tylko w buildach Debug. Nie trafia do wersji w App Store.")
        }
    }
    #endif

    // MARK: - Strefa niebezpieczna

    private var strefaNiebezpiecznaSection: some View {
        Section {
            DeleteAccountSection(vm: vm)

            Button(role: .destructive) {
                showResetConfirm = true
            } label: {
                Label("Resetuj wszystkie dane", systemImage: "trash.fill")
            }
        } header: {
            Text("Strefa niebezpieczna")
        } footer: {
            Text("Reset usuwa wszystkie zadania, XP i złoto — nie da się go cofnąć. Wersja \(versionText).")
        }
    }
}

#if DEBUG
// MARK: - Galeria kontrolna awatarów
// Ekran tylko w buildzie Debug. Pozwala obejrzeć sprita w każdym rozmiarze,
// w każdym nastroju i dla każdej rasy bez przechodzenia przez kreator postaci.
struct AvatarGalleryView: View {
    private let races: [PlayerRace] = [.human, .elf, .dwarf, .orc, .triton]
    private let sizes: [CGFloat] = [32, 48, 72, 96, 160]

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
