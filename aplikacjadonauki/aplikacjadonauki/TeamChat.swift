import Foundation
import Combine
import SwiftUI
import UserNotifications
import UIKit
import FirebaseAuth
import FirebaseFirestore

// MARK: - Moderacja czatu: filtr wulgaryzmow i zablokowani uzytkownicy
enum ChatModeration {
    static let contactEmail = "kontakt@jarekzurawski.pl"

    private static let stems = [
        "kurw", "chuj", "pierdol", "spierdal", "pizd", "jebac", "jebany", "jebnij", "pojeb",
        "dziwk", "szmat", "cipa", "cipk", "fuck", "shit", "bitch", "cunt", "nigg", "faggot", "whore"
    ]

    static func isObjectionable(_ text: String) -> Bool {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pl_PL"))
        let spaced = String(folded.map { $0.isLetter ? $0 : " " })
        return stems.contains { spaced.contains($0) }
    }
}

enum BlockedUsers {
    private static let key = "chat.blockedUIDs"

    static var all: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func save(_ set: Set<String>) {
        UserDefaults.standard.set(Array(set), forKey: key)
    }
}

// MARK: - Czat druzyny (Firestore: teams/{KOD}/messages)
@MainActor
final class TeamChatStore: ObservableObject {
    static let shared = TeamChatStore()

    struct Message: Identifiable, Equatable {
        let id: String
        let uid: String
        let name: String
        let text: String
        let date: Date
        let system: Bool
    }

    @Published var messages: [Message] = []
    @Published var unread = 0
    @Published var blocked: Set<String> = BlockedUsers.all
    var chatOpen = false

    private var listener: ListenerRegistration?
    private var currentCode: String?
    private var baselineDone = false

    private var myUID: String { Auth.auth().currentUser?.uid ?? "" }
    private func readKey(_ code: String) -> String { "chat.lastRead.\(code)" }

    var visibleMessages: [Message] {
        messages.filter { !blocked.contains($0.uid) }
    }

    func start(code: String) {
        if currentCode == code, listener != nil { return }
        stop()
        currentCode = code
        if UserDefaults.standard.object(forKey: readKey(code)) == nil {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: readKey(code))
        }
        listener = Firestore.firestore().collection("teams").document(code).collection("messages")
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { [weak self] snap, _ in
                guard let self, let snap else { return }
                self.handle(snap)
            }
    }

    func stop() {
        listener?.remove()
        listener = nil
        currentCode = nil
        baselineDone = false
        messages = []
        unread = 0
    }

    private func handle(_ snap: QuerySnapshot) {
        let list = snap.documents.compactMap { doc -> Message? in
            let d = doc.data()
            guard let text = d["text"] as? String else { return nil }
            return Message(id: doc.documentID,
                           uid: d["uid"] as? String ?? "",
                           name: d["name"] as? String ?? "Bohater",
                           text: text,
                           date: (d["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
                           system: d["system"] as? Bool ?? false)
        }.sorted { $0.date < $1.date }

        let wasBaseline = baselineDone
        if !baselineDone && !snap.metadata.isFromCache { baselineDone = true }
        messages = list
        recomputeUnread()

        guard wasBaseline else { return }
        for change in snap.documentChanges where change.type == .added {
            guard !change.document.metadata.hasPendingWrites,
                  let m = list.first(where: { $0.id == change.document.documentID }),
                  m.uid != myUID, !m.system,
                  !blocked.contains(m.uid),
                  !ChatModeration.isObjectionable(m.text) else { continue }
            notify(m)
        }
    }

    func markRead() {
        guard let code = currentCode else { return }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: readKey(code))
        recomputeUnread()
    }

    private func recomputeUnread() {
        guard let code = currentCode else { unread = 0; return }
        let last = UserDefaults.standard.double(forKey: readKey(code))
        unread = messages.filter {
            $0.uid != myUID && !$0.system && !blocked.contains($0.uid)
                && $0.date.timeIntervalSince1970 > last
        }.count
    }

    private func notify(_ m: Message) {
        guard NotifPrefs.teamOn else { return }
        let active = UIApplication.shared.applicationState == .active
        if active && chatOpen { return }
        let body = "\(m.name): \(m.text)"
        if active {
            GameStore.shared.showToast("💬 " + body)
            return
        }
        guard !NotifPrefs.isQuiet(Date()) else { return }
        if UserDefaults.standard.bool(forKey: "push.ready") { return }
        let content = UNMutableNotificationContent()
        content.title = L10n.name("Czat drużyny")
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "team.chat.\(UUID().uuidString)", content: content,
                                  trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }

    @discardableResult
    func send(_ raw: String) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let code = currentCode, !myUID.isEmpty else { return false }
        guard !ChatModeration.isObjectionable(text) else { return false }
        let name = UserDefaults.standard.string(forKey: "team.name") ?? "Bohater"
        Firestore.firestore().collection("teams").document(code).collection("messages").addDocument(data: [
            "uid": myUID,
            "name": name,
            "text": String(text.prefix(500)),
            "createdAt": FieldValue.serverTimestamp(),
            "system": false
        ]) { _ in }
        return true
    }

    func sendSystem(id: String, text: String) {
        guard let code = currentCode, !myUID.isEmpty else { return }
        Firestore.firestore().collection("teams").document(code).collection("messages").document(id).setData([
            "uid": myUID,
            "name": "Drużyna",
            "text": text,
            "createdAt": FieldValue.serverTimestamp(),
            "system": true
        ]) { _ in }
    }

    // MARK: Zglaszanie i blokowanie
    func report(_ m: Message) {
        guard let code = currentCode, !myUID.isEmpty else { return }
        Firestore.firestore().collection("reports").addDocument(data: [
            "reporterUid": myUID,
            "reportedUid": m.uid,
            "reportedName": m.name,
            "team": code,
            "messageId": m.id,
            "text": String(m.text.prefix(500)),
            "createdAt": FieldValue.serverTimestamp()
        ]) { _ in }
    }

    func block(_ uid: String) {
        guard !uid.isEmpty, uid != myUID else { return }
        var set = blocked
        set.insert(uid)
        blocked = set
        BlockedUsers.save(set)
        recomputeUnread()
    }

    func unblockAll() {
        blocked = []
        BlockedUsers.save([])
        recomputeUnread()
    }
}

struct TeamChatView: View {
    @ObservedObject private var chat = TeamChatStore.shared
    @State private var draft = ""
    @State private var showFilterAlert = false
    @State private var showReportedAlert = false
    @State private var blockCandidate: TeamChatStore.Message?

    private var quick: [String] {
        L10n.isEnglish
            ? ["💪 Let's go!", "🎉 Nice!", "⏳ Joining focus", "🫶 Hang in there!"]
            : ["💪 Do roboty!", "🎉 Brawo!", "⏳ Dołączam do skupienia", "🫶 Trzymaj się!"]
    }

    private var myUID: String { Auth.auth().currentUser?.uid ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        Text(L10n.name("Zasady czatu: bez wulgaryzmów i hejtu. Nadużycia zgłoś przez menu ⋯ przy wiadomości albo zablokuj użytkownika."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.bottom, 4)
                        if chat.visibleMessages.isEmpty {
                            Text(L10n.name("Brak wiadomości. Napisz pierwszą!"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.top, 40)
                        }
                        ForEach(chat.visibleMessages) { m in
                            bubble(m).id(m.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: chat.messages) { _, _ in scrollToEnd(proxy) }
                .onAppear { scrollToEnd(proxy) }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quick, id: \.self) { q in
                        Button(q) { chat.send(q) }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
                .padding(.horizontal)
            }

            HStack(spacing: 8) {
                TextField(L10n.name("Wiadomość"), text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.roundedBorder)
                Button {
                    sendDraft()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .navigationTitle(L10n.name("Czat drużyny"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let url = URL(string: "mailto:\(ChatModeration.contactEmail)?subject=Focus%20Master") {
                        Link(destination: url) {
                            Label(L10n.name("Kontakt z twórcą"), systemImage: "envelope")
                        }
                    }
                    if !chat.blocked.isEmpty {
                        Button {
                            chat.unblockAll()
                        } label: {
                            Label(L10n.isEnglish ? "Unblock everyone (\(chat.blocked.count))" : "Odblokuj wszystkich (\(chat.blocked.count))", systemImage: "hand.raised")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Wiadomość odrzucona", isPresented: $showFilterAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(L10n.name("Wiadomość zawiera niedozwolone słowa. Zmień treść i spróbuj ponownie."))
        }
        .alert("Dziękujemy za zgłoszenie", isPresented: $showReportedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(L10n.name("Sprawdzimy wiadomość i w razie potrzeby usuniemy treść oraz zablokujemy użytkownika. Możesz też zablokować go od razu."))
        }
        .confirmationDialog(
            "Zablokować użytkownika?",
            isPresented: Binding(get: { blockCandidate != nil }, set: { if !$0 { blockCandidate = nil } }),
            titleVisibility: .visible
        ) {
            Button("Zablokuj", role: .destructive) {
                if let m = blockCandidate { chat.block(m.uid) }
                blockCandidate = nil
            }
            Button("Anuluj", role: .cancel) { blockCandidate = nil }
        } message: {
            Text(L10n.isEnglish
                         ? "You won't see messages from \(blockCandidate?.name ?? "this user") anymore. You can unblock them in the ⋯ menu."
                         : "Nie zobaczysz już wiadomości od \(blockCandidate?.name ?? "tego użytkownika"). Możesz odblokować w menu ⋯.")
        }
        .onAppear {
            chat.chatOpen = true
            chat.markRead()
        }
        .onDisappear { chat.chatOpen = false }
        .onChange(of: chat.messages) { _, _ in
            if chat.chatOpen { chat.markRead() }
        }
    }

    private func sendDraft() {
        let text = draft
        if ChatModeration.isObjectionable(text) {
            showFilterAlert = true
        } else {
            chat.send(text)
            draft = ""
        }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        guard let last = chat.visibleMessages.last else { return }
        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
    }

    @ViewBuilder
    private func bubble(_ m: TeamChatStore.Message) -> some View {
        let mine = m.uid == myUID
        let hidden = !mine && !m.system && ChatModeration.isObjectionable(m.text)
        if m.system {
            Text(m.text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        } else {
            HStack {
                if mine { Spacer(minLength: 40) }
                VStack(alignment: mine ? .trailing : .leading, spacing: 2) {
                    if !mine {
                        HStack(spacing: 6) {
                            Text(L10n.name(m.name))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.secondary)
                            Menu {
                                Button {
                                    chat.report(m)
                                    showReportedAlert = true
                                } label: {
                                    Label(L10n.name("Zgłoś wiadomość"), systemImage: "exclamationmark.bubble")
                                }
                                Button(role: .destructive) {
                                    blockCandidate = m
                                } label: {
                                    Label(L10n.name("Zablokuj użytkownika"), systemImage: "hand.raised.fill")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Text(hidden ? L10n.name("Wiadomość ukryta (niewłaściwa treść)") : m.text)
                        .italic(hidden)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(mine ? Color.blue : FocusPalette.surfaceRaised))
                        .foregroundStyle(mine ? Color.white : Color.primary)
                    Text(m.date, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                if !mine { Spacer(minLength: 40) }
            }
        }
    }
}
