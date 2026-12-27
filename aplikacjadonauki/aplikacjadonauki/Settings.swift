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
                aplikacjaSection
                strefaNiebezpiecznaSection
            }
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

    // MARK: - Profil i konto

    private var profilSection: some View {
        Section {
            LabeledContent {
                Text(vm.profile.name)
            } label: {
                Label("Gracz", systemImage: "person.fill")
            }

            LabeledContent {
                Text("\(vm.level)")
            } label: {
                Label("Poziom", systemImage: "bolt.fill")
            }

            LabeledContent {
                Text("\(vm.gold) złota")
            } label: {
                Label("Portfel", systemImage: "dollarsign.circle.fill")
            }

            NavigationLink {
                AccountAuthView(vm: vm)
            } label: {
                Label(AuthManager.shared.email == nil ? "Zaloguj się" : "Konto i synchronizacja",
                      systemImage: "person.crop.circle")
            }
        } header: {
            Text("Profil")
        } footer: {
            Text("Konto jest opcjonalne. Po zalogowaniu postępy synchronizują się między urządzeniami.")
        }
    }

    // MARK: - Wygląd

    private var personalizacjaSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("Kolor akcentu")
                    .font(.subheadline.weight(.semibold))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(availableColors, id: \.name) { item in
                            Button {
                                settings.accentColorName = item.name
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(item.color)
                                        .frame(width: 36, height: 36)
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
        } footer: {
            Text("Tryb spokojny wyłącza migoczące gwiazdki, pulsowanie i kołysanie maskotki. Krótkie potwierdzenia, jak konfetti i +XP, zostają.")
        }
    }

    // MARK: - Dźwięk

    private var dzwiekSection: some View {
        SoundSettingsSection()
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
        } footer: {
            Text("Przypomnienia o questach ustawisz osobno dla każdego zadania. Powiadomienia systemowe wymagają zgody w iOS.")
        }
    }

    // MARK: - Gra

    private var graSection: some View {
        GameSettingsSection()
    }

    // MARK: - Aplikacja

    private var aplikacjaSection: some View {
        Section {
            LabeledContent {
                Text(versionText)
            } label: {
                Label("Wersja", systemImage: "info.circle.fill")
            }
        } header: {
            Text("Aplikacja")
        } footer: {
            Text("FocusMaster pomaga zacząć od jednego małego zadania. Jeśli coś nie działa, napisz do nas z ekranu konta.")
        }
    }

    private var versionText: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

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
            Text("Reset usuwa wszystkie zadania, XP i złoto. Nie da się go cofnąć.")
        }
    }
}
