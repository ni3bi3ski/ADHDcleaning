import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false
    @State private var showReminders = false
    @AppStorage(Calm.key) private var calm = true

    let availableColors: [(name: String, color: Color)] = [
        ("Niebieski",    .blue),
        ("Fioletowy",    .purple),
        ("Rozowy",       .pink),
        ("Czerwony",     .red),
        ("Pomaranczowy", .orange),
        ("Zolty",        .yellow),
        ("Zielony",      .green),
        ("Mietowy",      .mint),
        ("Turkusowy",    .teal),
        ("Indygo",       .indigo)
    ]

    var body: some View {
        NavigationStack {
            Form {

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
                    Text("Godziny powiadomien i przypomnienia o questach.")
                }

                Section {
                    Toggle("Tryb spokojny", isOn: $calm)
                } header: {
                    Text("Wyglad")
                } footer: {
                    Text("Wylacza migoczace gwiazdki, pulsowanie i kolysanie maskotki. Krotkie nagrody (konfetti, +XP) zostaja.")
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
                        Text("1.0.0")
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
                    Text("Ta operacja jest nieodwracalna. Wszystkie zadania, XP i gold zostana usuniete.")
                }
            }
            .navigationTitle("Ustawienia")
            .sheet(isPresented: $showReminders) { ReminderSettingsView(vm: vm) }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                        .bold()
                }
            }
            .confirmationDialog(
                "Resetowac wszystkie dane?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Resetuj", role: .destructive) {
                    vm.resetAll()
                    dismiss()
                }
                Button("Anuluj", role: .cancel) {}
            } message: {
                Text("Stracisz caly postep, XP i gold.")
            }
        }
    }
}
