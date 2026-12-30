import SwiftUI
import FirebaseAuth

struct LeagueView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var league = LeagueManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var newName = ""
    @State private var joinCode = ""
    @State private var confirmLeave = false

    private var displayName: String {
        guard let mail = AuthManager.shared.email else { return "Gracz" }
        return String(mail.split(separator: "@").first ?? "Gracz")
    }

    private var level: Int { vm.level }

    var body: some View {
        NavigationStack {
            Group {
                if league.loading && league.league == nil {
                    ProgressView("Wczytywanie ligi…")
                } else if let lg = league.league {
                    leagueContent(lg)
                } else {
                    setupContent
                }
            }
            .navigationTitle("Liga znajomych")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }
                }
            }
            .alert("Opuścić ligę?", isPresented: $confirmLeave) {
                Button("Zostań", role: .cancel) {}
                Button("Opuść", role: .destructive) {
                    Task { await league.leave() }
                }
            } message: {
                Text("Twój wynik zniknie z rankingu. Możesz dołączyć ponownie kodem.")
            }
            .onAppear {
                league.start()
                pushScore()
            }
            .onChange(of: league.league?.code) { _, _ in pushScore() }
            .onChange(of: vm.experience) { _, _ in pushScore() }
        }
    }

    private func pushScore() {
        guard league.league != nil else { return }
        league.submitWeeklyXp(vm.experience, displayName: displayName, level: level)
    }

    private var setupContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Załóż ligę")
                        .font(.headline)
                    Text("Zaproś do 20 znajomych i rywalizujcie zdobytym XP.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    TextField("Nazwa ligi", text: $newName)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        Task { await league.create(name: newName, displayName: displayName, level: level) }
                    } label: {
                        Text("Utwórz ligę")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).count < 2 || league.loading)
                }
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Masz kod od znajomego?")
                        .font(.headline)
                    TextField("Kod ligi (8 znaków)", text: $joinCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    Button {
                        Task { await league.join(code: joinCode, displayName: displayName, level: level) }
                    } label: {
                        Text("Dołącz")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(joinCode.count != 8 || league.loading)
                }
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))

                if let msg = league.message {
                    Text(msg)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
        }
    }

    private func leagueContent(_ lg: League) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.name(lg.name))
                        .font(.title2.bold())
                    HStack {
                        Text("Kod: \(lg.code)")
                            .font(.system(.body, design: .monospaced))
                        Spacer()
                        ShareLink(item: "Dołącz do mojej ligi w FocusMaster. Kod: \(lg.code)") {
                            Label("Zaproś", systemImage: "square.and.arrow.up")
                        }
                    }
                    Text("\(lg.memberUids.count) z \(lg.maxMembers) miejsc")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Ranking") {
                ForEach(Array(league.ranking.enumerated()), id: \.element.id) { index, member in
                    HStack(spacing: 12) {
                        Text(medal(index))
                            .font(.headline)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(member.displayName)
                                .fontWeight(member.id == league.myUid ? .bold : .regular)
                            Text("Poziom \(member.level)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(member.weeklyXp) XP")
                            .font(.system(.body, design: .rounded).bold())
                    }
                }
                if league.ranking.isEmpty {
                    Text("Ranking pojawi się, gdy członkowie dołączą do ligi.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                if let rank = league.myRank {
                    Text("Twoje miejsce: \(rank) z \(league.ranking.count)")
                }
                Button("Odśwież mój wynik") { pushScore() }
                Button("Opuść ligę", role: .destructive) { confirmLeave = true }
            }

            if let msg = league.message {
                Section {
                    Text(msg).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func medal(_ index: Int) -> String {
        switch index {
        case 0: return "🥇"
        case 1: return "🥈"
        case 2: return "🥉"
        default: return "\(index + 1)."
        }
    }
}
