import Foundation
import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore
import UserNotifications
import UIKit

// MARK: - Wspolny boss: druzyna (Firestore: teams/{KOD})
struct TeamMember: Identifiable {
    let id: String
    let name: String
    let damage: Int
    let isMe: Bool
}

final class TeamBoss: ObservableObject, @unchecked Sendable {
    static let shared = TeamBoss()
    static let maxMembers = 4
    static func maxHP(members: Int) -> Int { 350 + 250 * max(1, members) }

    @Published var code: String? = nil
    @Published var members: [TeamMember] = []
    @Published var busy = false
    @Published var message: String? = nil

    var isActive: Bool { code != nil }
    var memberCount: Int { members.count }

    private let codeKey = "team.code"
    private let claimKey = "team.claimed"
    private var listener: ListenerRegistration?
    private var lastData: [String: Any]? = nil
    private var appliedWeek = ""
    private var discoveredUID: String? = nil
    private var lastDamageSeen: [String: Int]? = nil
    private var lastDamageWeek = ""
    private weak var vm: AppViewModel?
    private var db: Firestore { Firestore.firestore() }

    private init() {
        code = UserDefaults.standard.string(forKey: codeKey)
    }

    // MARK: Start
    func ensureStarted(vm: AppViewModel) {
        self.vm = vm
        guard let uid = Auth.auth().currentUser?.uid else { return }
        if code != nil && listener == nil { startListening() }
        if code == nil && discoveredUID != uid {
            discoveredUID = uid
            discover(uid: uid)
        }
        if code != nil, appliedWeek != GameStore.weekKey(), let data = lastData { apply(data) }
    }

    private func discover(uid: String) {
        db.collection("teams").whereField("members", arrayContains: uid).limit(to: 1).getDocuments { [weak self] snap, _ in
            guard let self, let doc = snap?.documents.first else { return }
            self.setCode(doc.documentID)
        }
    }

    private func setCode(_ c: String) {
        UserDefaults.standard.set(c, forKey: codeKey)
        code = c
        busy = false
        startListening()
    }

    private func clearLocal(resetDiscovery: Bool) {
        listener?.remove()
        listener = nil
        UserDefaults.standard.removeObject(forKey: codeKey)
        TeamChatStore.shared.stop()
        code = nil
        members = []
        lastData = nil
        lastDamageSeen = nil
        appliedWeek = ""
        if resetDiscovery { discoveredUID = nil }
    }

    private func startListening() {
        listener?.remove()
        guard let code else { return }
        TeamChatStore.shared.start(code: code)
        listener = db.collection("teams").document(code).addSnapshotListener { [weak self] snap, error in
            guard let self else { return }
            if let error {
                if (error as NSError).code == 7 { self.clearLocal(resetDiscovery: true) }
                return
            }
            guard let snap, snap.exists, let data = snap.data() else { return }
            self.lastData = data
            self.apply(data)
        }
    }

    // MARK: Stan druzyny -> boss w grze
    private func apply(_ data: [String: Any]) {
        let uid = Auth.auth().currentUser?.uid ?? ""
        let ids = data["members"] as? [String] ?? []
        let names = data["names"] as? [String: String] ?? [:]
        let week = GameStore.weekKey()
        var dmg: [String: Int] = [:]
        if let all = data["dmg"] as? [String: Any], let cur = all[week] as? [String: Any] {
            for (k, v) in cur { dmg[k] = (v as? NSNumber)?.intValue ?? 0 }
        }
        let list = ids.map { id in
            TeamMember(id: id, name: names[id] ?? "Bohater", damage: dmg[id] ?? 0, isMe: id == uid)
        }.sorted { $0.damage > $1.damage }
        FocusWatcher.shared.process(data: data, myUID: uid, names: names)
        members = list
        appliedWeek = week

        let maxHP = Self.maxHP(members: ids.count)
        let total = list.reduce(0) { $0 + $1.damage }
        let hp = max(0, maxHP - total)
        let kind = GameStore.isWinterEvent ? 7 : Calendar.current.component(.weekOfYear, from: Date()) % 7
        let game = GameStore.shared
        game.boss = BossState(weekKey: week, kind: kind, maxHP: maxHP, hp: hp,
                              defeated: hp == 0, lastHit: game.boss?.lastHit ?? 0)
        game.saveBoss()
        if let prev = lastDamageSeen, lastDamageWeek == week {
            for m in list where !m.isMe {
                let gained = m.damage - (prev[m.id] ?? 0)
                if gained > 0 { notifyTeammate(name: m.name, dealt: gained, hp: hp, kind: kind) }
            }
        }
        lastDamageSeen = dmg
        lastDamageWeek = week
        if hp == 0 { claimRewardIfNeeded(myDamage: dmg[uid] ?? 0, kind: kind, week: week) }
    }

    private func claimRewardIfNeeded(myDamage: Int, kind: Int, week: String) {
        guard myDamage > 0, let vm, let code else { return }
        let key = "\(code)|\(week)"
        let d = UserDefaults.standard
        guard d.string(forKey: claimKey) != key else { return }
        d.set(key, forKey: claimKey)

        let game = GameStore.shared
        let name = BossCatalog.name(kind)
        game.addChest(.golden)
        WeeklyReport.logBoss(name)
        TeamChatStore.shared.sendSystem(id: "boss-\(week)", text: "🏆 Drużyna pokonała \(name)!")
        if kind == 7 { d.set(true, forKey: "game.santaHat") }
        let drop = EquipmentStore.shared.rollItem(source: .boss, vm: vm, chance: 1.0)
        vm.gold += 100
        GameStore.addXP(vm, 100)
        GameAudio.shared.play(.levelUp)
        game.showToast("🏆 Drużyna pokonała \(name)! Złota skrzynia i 100 🪙" + (drop.map { " · \($0.icon) \($0.name)" } ?? ""))
    }

    // MARK: Powiadomienie o ciosie kolegi z druzyny
    private func notifyTeammate(name: String, dealt: Int, hp: Int, kind: Int) {
        guard NotifPrefs.teamOn else { return }
        let boss = BossCatalog.name(kind)
        let body = hp == 0
            ? "\(name) zadał ostatni cios! \(boss) pokonany 🏆"
            : "\(name) zadał \(dealt) obrażeń. \(boss): zostało \(hp) HP"
        Task { @MainActor in
            GameStore.shared.showToast("⚔️ " + body)
            guard UIApplication.shared.applicationState != .active else { return }
            let content = UNMutableNotificationContent()
            content.title = "Drużyna atakuje bossa!"
            content.body = body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            try? await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: "team.hit.\(UUID().uuidString)", content: content, trigger: trigger))
        }
    }

    // MARK: Obrazenia
    func report(damage: Int) {
        guard let code, damage > 0, let uid = Auth.auth().currentUser?.uid else { return }
        let week = GameStore.weekKey()
        db.collection("teams").document(code).updateData([
            FieldPath(["dmg", week, uid]): FieldValue.increment(Int64(damage))
        ]) { _ in }
    }

    // MARK: Tworzenie, dolaczanie, wyjscie
    private static func randomCode() -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in chars.randomElement() ?? "A" })
    }

    private func displayName(_ input: String) -> String {
        var n = input.trimmingCharacters(in: .whitespaces)
        if n.isEmpty {
            n = Auth.auth().currentUser?.email?.components(separatedBy: "@").first ?? "Bohater"
        }
        UserDefaults.standard.set(n, forKey: "team.name")
        return n
    }

    func create(name: String) {
        guard let uid = Auth.auth().currentUser?.uid else {
            message = "Najpierw zaloguj się w Ustawieniach (Synchronizacja)."
            return
        }
        busy = true
        message = nil
        attemptCreate(uid: uid, name: displayName(name), tries: 0)
    }

    private func attemptCreate(uid: String, name: String, tries: Int) {
        let newCode = Self.randomCode()
        let data: [String: Any] = ["members": [uid], "names": [uid: name], "created": FieldValue.serverTimestamp()]
        db.collection("teams").document(newCode).setData(data) { [weak self] error in
            guard let self else { return }
            if error == nil {
                self.setCode(newCode)
            } else if tries < 3 {
                self.attemptCreate(uid: uid, name: name, tries: tries + 1)
            } else {
                self.busy = false
                self.message = "Nie udało się utworzyć drużyny. Sprawdź internet i reguły Firestore."
            }
        }
    }

    func join(code raw: String, name: String) {
        guard let uid = Auth.auth().currentUser?.uid else {
            message = "Najpierw zaloguj się w Ustawieniach (Synchronizacja)."
            return
        }
        let c = raw.trimmingCharacters(in: .whitespaces).uppercased()
        guard c.count >= 4 else { message = "Wpisz kod drużyny."; return }
        busy = true
        message = nil
        let n = displayName(name)
        db.collection("teams").document(c).updateData([
            "members": FieldValue.arrayUnion([uid]),
            "names.\(uid)": n
        ]) { [weak self] error in
            guard let self else { return }
            if error == nil {
                self.setCode(c)
            } else {
                self.busy = false
                self.message = "Nie ma takiej drużyny albo jest pełna (max \(Self.maxMembers) osoby)."
            }
        }
    }

    func leave() {
        guard let code else { return }
        listener?.remove()
        listener = nil
        if let uid = Auth.auth().currentUser?.uid {
            db.collection("teams").document(code).updateData([
                "members": FieldValue.arrayRemove([uid]),
                "names.\(uid)": FieldValue.delete()
            ]) { _ in }
        }
        clearLocal(resetDiscovery: false)
        message = "Opuściłeś drużynę."
    }
}

// MARK: - Ekran druzyny
struct TeamView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var team = TeamBoss.shared
    @ObservedObject private var auth = AuthManager.shared
    @ObservedObject private var chatStore = TeamChatStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var name = UserDefaults.standard.string(forKey: "team.name") ?? ""
    @State private var joinCode = ""

    var body: some View {
        NavigationStack {
            Form {
                if auth.email == nil {
                    Section {
                        Text("Żeby grać w drużynie, zaloguj się w Ustawieniach (sekcja Synchronizacja).")
                    }
                } else if let code = team.code {
                    Section("Kod drużyny") {
                        HStack {
                            Text(code)
                                .font(.system(.title2, design: .monospaced).weight(.heavy))
                            Spacer()
                            ShareLink(item: "Dołącz do mojej drużyny w Focus Master! Kod: \(code)") {
                                Label("Udostępnij", systemImage: "square.and.arrow.up")
                            }
                        }
                        Text("Do \(TeamBoss.maxMembers) osób. Boss ma wspólne HP, a nagrodę dostaje każdy, kto zadał choć jeden cios.")
                            .font(.footnote)
                            .foregroundStyle(FocusPalette.textSecondary)
                    }
                    Section("Obrażenia w tym tygodniu") {
                        ForEach(team.members) { m in
                            HStack {
                                Text(m.name + (m.isMe ? " (Ty)" : ""))
                                Spacer()
                                Text("\(m.damage) ⚔️").foregroundStyle(FocusPalette.textSecondary)
                            }
                        }
                    }
                    Section {
                        NavigationLink {
                            TeamChatView()
                        } label: {
                            HStack {
                                Label("Czat drużyny", systemImage: "bubble.left.and.bubble.right.fill")
                                Spacer()
                                if chatStore.unread > 0 {
                                    Text("\(chatStore.unread)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(Color.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(Color.red))
                                }
                            }
                        }
                    }
                    Section {
                        Button("Opuść drużynę", role: .destructive) { team.leave() }
                    }
                } else {
                    Section("Twoje imię w drużynie") {
                        TextField("Imię", text: $name)
                    }
                    Section {
                        Button {
                            team.create(name: name)
                        } label: {
                            Label("Utwórz drużynę", systemImage: "person.2.badge.plus")
                        }
                        .disabled(team.busy)
                    }
                    Section("Dołącz kodem") {
                        TextField("KOD", text: $joinCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Dołącz") { team.join(code: joinCode, name: name) }
                            .disabled(joinCode.count < 4 || team.busy)
                    }
                }
                if team.busy { ProgressView() }
                if let m = team.message {
                    Text(m).font(.footnote).foregroundStyle(FocusPalette.textSecondary)
                }
            }
            .navigationTitle("Drużyna")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .onAppear { team.ensureStarted(vm: vm) }
        }
    }
}
