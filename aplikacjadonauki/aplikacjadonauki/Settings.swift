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
                ligaSection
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
                CharacterCreationView(vm: vm, editing: true)
            } label: {
                Label("Zmień wygląd", systemImage: "paintbrush.pointed")
            }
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

    // MARK: - Liga

    private var ligaSection: some View {
        Section {
            NavigationLink {
                LeagueView(vm: vm)
            } label: {
                Label("Liga znajomych", systemImage: "trophy.fill")
            }
        } header: {
            Text("Rywalizacja")
        } footer: {
            Text("Zaproś znajomych kodem i porównujcie zdobyte XP. Wymaga zalogowanego konta.")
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
                            .accessibilityLabel(L10n.name(item.name))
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
                    Text(L10n.name(theme.title))
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.text)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(theme.tint)
                    }
                }

                Text(L10n.name(theme.subtitle))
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
        .accessibilityHint(L10n.isEnglish ? "Sets the \(L10n.name(theme.accentName)) accent" : "Ustawia akcent \(theme.accentName)")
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
