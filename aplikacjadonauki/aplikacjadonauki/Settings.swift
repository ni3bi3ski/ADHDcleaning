import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false
    @State private var showReminders = false
    @State private var showPaywall = false
    @State private var purchases = PurchaseManager.shared
    @AppStorage(Calm.key) private var calm = true

    let availableColors: [(name: String, color: Color)] = [
        ("Niebieski",    .blue),
        ("Fioletowy",   .purple),
        ("Różowy",      .pink),
        ("Czerwony",    .red),
        ("Pomarańczowy", .orange),
        ("Żółty",       .yellow),
        ("Zielony",     .green),
        ("Miętowy",     .mint),
        ("Turkusowy",   .teal),
        ("Indygo",      .indigo)
    ]

    var body: some View {
        NavigationStack {
            Form {

                Section {
                    Button { showPaywall = true } label: {
                        HStack(spacing: 12) {
                            Image(systemName: purchases.isFullUnlocked ? "checkmark.seal.fill" : "crown.fill")
                                .foregroundStyle(purchases.isFullUnlocked ? Color.green : Color.purple)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pełna wersja")
                                    .foregroundStyle(.primary)
                                Text(purchases.isFullUnlocked ? "Odblokowana" : "Odblokuj wszystkie funkcje")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Section("Kolor akcentu") {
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
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }

                Section {
                    Button { showReminders = true } label: {
                        HStack {
                            Label("Przypomnienia", systemImage: "bell.badge.fill")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .foregroundStyle(.primary)
                } footer: {
                    Text("Godziny powiadomień i przypomnienia o questach.")
                }

                Section {
                    Toggle("Tryb spokojny", isOn: $calm)
                } header: {
                    Text("Wygląd")
                } footer: {
                    Text("Wyłącza migoczące gwiazdki, pulsowanie i kołysanie maskotki. Krótkie nagrody (konfetti, +XP) zostają.")
                }

                FantasyFontSection()

                AccountSyncSection(vm: vm)

                DeleteAccountSection(vm: vm)

                GameSettingsSection()

                Section("Konto") {
                    HStack {
                        Label("Gracz", systemImage: "person.fill")
                        Spacer()
                        Text(vm.profile.name)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Label("Poziom", systemImage: "bolt.fill")
                        Spacer()
                        Text("\(vm.level)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Label("Gold", systemImage: "dollarsign.circle.fill")
                        Spacer()
                        Text("\(vm.gold) 🪙")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Aplikacja") {
                    HStack {
                        Label("Wersja", systemImage: "info.circle.fill")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Resetuj wszystkie dane", systemImage: "trash.fill")
                    }
                } header: {
                    Text("Strefa niebezpieczna")
                } footer: {
                    Text("Ta operacja jest nieodwracalna. Wszystkie zadania, XP i gold zostaną usunięte.")
                }
            }
            .navigationTitle("Ustawienia")
            .sheet(isPresented: $showReminders) { ReminderSettingsView(vm: vm) }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                        .bold()
                }
            }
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
                Text("Stracisz cały postęp, XP i gold.")
            }
        }
    }
}
