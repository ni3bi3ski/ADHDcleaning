import Foundation
import Combine
import SwiftUI
import UserNotifications
import UIKit
import FirebaseAuth
import FirebaseFirestore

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
    var chatOpen = false

    private var listener: ListenerRegistration?
    private var currentCode: String?
    private var baselineDone = false

    private var myUID: String { Auth.auth().currentUser?.uid ?? "" }
    private func readKey(_ code: String) -> String { "chat.lastRead.\(code)" }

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
                  m.uid != myUID, !m.system else { continue }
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
        unread = messages.filter { $0.uid != myUID && !$0.system && $0.date.timeIntervalSince1970 > last }.count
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
        content.title = "Czat drużyny"
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "team.chat.\(UUID().uuidString)", content: content,
                                  trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }

    func send(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let code = currentCode, !myUID.isEmpty else { return }
        let name = UserDefaults.standard.string(forKey: "team.name") ?? "Bohater"
        Firestore.firestore().collection("teams").document(code).collection("messages").addDocument(data: [
            "uid": myUID,
            "name": name,
            "text": String(text.prefix(500)),
            "createdAt": FieldValue.serverTimestamp(),
            "system": false
        ]) { _ in }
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
}

struct TeamChatView: View {
    @ObservedObject private var chat = TeamChatStore.shared
    @State private var draft = ""

    private let quick = ["💪 Do roboty!", "🎉 Brawo!", "⏳ Dołączam do skupienia", "🫶 Trzymaj się!"]

    private var myUID: String { Auth.auth().currentUser?.uid ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if chat.messages.isEmpty {
                            Text("Brak wiadomości. Napisz pierwszą!")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.top, 40)
                        }
                        ForEach(chat.messages) { m in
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
                TextField("Wiadomość", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.roundedBorder)
                Button {
                    chat.send(draft)
                    draft = ""
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .navigationTitle("Czat drużyny")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            chat.chatOpen = true
            chat.markRead()
        }
        .onDisappear { chat.chatOpen = false }
        .onChange(of: chat.messages) { _, _ in
            if chat.chatOpen { chat.markRead() }
        }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        guard let last = chat.messages.last else { return }
        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
    }

    @ViewBuilder
    private func bubble(_ m: TeamChatStore.Message) -> some View {
        let mine = m.uid == myUID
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
                        Text(m.name)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                    Text(m.text)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(mine ? Color.blue : Color(.secondarySystemBackground)))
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
