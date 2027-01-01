import Foundation
import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

// MARK: - Migawka stanu gry (skrzynie, nagroda dzienna, samouczek)
struct GameSnapshot: Codable, Sendable {
    var chests: [String: Int]
    var claimedCount: Int
    var lastClaim: String
    var tutorialDone: Bool
    var welcomeChestGiven: Bool
    var santaHat: Bool
    var equipment: String? = nil
    var extras: [String: String]? = nil
}

extension GameStore {
    func snapshot() -> GameSnapshot {
        GameSnapshot(chests: chests,
                     claimedCount: claimedCount,
                     lastClaim: lastClaim,
                     tutorialDone: tutorialDone,
                     welcomeChestGiven: welcomeChestGiven,
                     santaHat: UserDefaults.standard.bool(forKey: "game.santaHat"),
                     equipment: EquipmentStore.shared.exportJSON(),
                     extras: exportExtras())
    }

    func apply(_ s: GameSnapshot) {
        chests = s.chests
        claimedCount = s.claimedCount
        lastClaim = s.lastClaim
        tutorialDone = s.tutorialDone
        welcomeChestGiven = s.welcomeChestGiven
        UserDefaults.standard.set(s.santaHat, forKey: "game.santaHat")
        if let e = s.equipment { EquipmentStore.shared.importJSON(e) }
        if let x = s.extras { importExtras(x) }
    }
}

// MARK: - Dodatkowe dane w migawce: misje, boss, przypomnienia, Pomodoro
extension GameStore {
    static let syncedDataKeys   = ["game.missions", "game.boss", "hero.missions", "reminders.specs"]
    static let syncedIntKeys    = ["pomo.count", "pomo.total", "pomo.preset"]
    static let syncedStringKeys = ["pomo.day", "team.claimed"]
    static let syncedReminderIDs = ["daily-tasks-adhd", "game.reward", "game.boss", "game.streak"]

    func exportExtras() -> [String: String] {
        let d = UserDefaults.standard
        var out: [String: String] = [:]
        for k in Self.syncedDataKeys {
            if let data = d.data(forKey: k) { out[k] = data.base64EncodedString() }
        }
        for k in Self.syncedIntKeys where d.object(forKey: k) != nil {
            out[k] = String(d.integer(forKey: k))
        }
        for k in Self.syncedStringKeys {
            if let s = d.string(forKey: k) { out[k] = s }
        }
        for id in Self.syncedReminderIDs {
            if let on = d.object(forKey: "reminders.on.\(id)") as? Bool {
                out["reminders.on.\(id)"] = on ? "1" : "0"
            }
            if let m = d.object(forKey: "reminders.time.\(id)") as? Int {
                out["reminders.time.\(id)"] = String(m)
            }
        }
        return out
    }

    func importExtras(_ extras: [String: String]) {
        let d = UserDefaults.standard
        var remindersChanged = false
        let onPrefix = "reminders.on."
        let timePrefix = "reminders.time."

        for (k, v) in extras {
            if Self.syncedDataKeys.contains(k) {
                guard let data = Data(base64Encoded: v) else { continue }
                if k == "reminders.specs" && d.data(forKey: k) != data { remindersChanged = true }
                d.set(data, forKey: k)
            } else if Self.syncedIntKeys.contains(k) {
                if let n = Int(v) { d.set(n, forKey: k) }
            } else if Self.syncedStringKeys.contains(k) {
                d.set(v, forKey: k)
            } else if k.hasPrefix(onPrefix), Self.syncedReminderIDs.contains(String(k.dropFirst(onPrefix.count))) {
                let on = (v == "1")
                if (d.object(forKey: k) as? Bool) != on { remindersChanged = true }
                d.set(on, forKey: k)
            } else if k.hasPrefix(timePrefix), Self.syncedReminderIDs.contains(String(k.dropFirst(timePrefix.count))) {
                if let n = Int(v) {
                    if (d.object(forKey: k) as? Int) != n { remindersChanged = true }
                    d.set(n, forKey: k)
                }
            }
        }

        if let data = d.data(forKey: "game.missions"),
           let s = try? JSONDecoder().decode(MissionState.self, from: data) { missionState = s }
        if let data = d.data(forKey: "game.boss"),
           let b = try? JSONDecoder().decode(BossState.self, from: data) { boss = b }
        if let data = d.data(forKey: "hero.missions"),
           let s = try? JSONDecoder().decode(HeroMissionState.self, from: data) { HeroMissions.shared.state = s }
        if let data = d.data(forKey: "reminders.specs"),
           let s = try? JSONDecoder().decode([String: ReminderSpec].self, from: data),
           ReminderStore.shared.specs != s {
            ReminderStore.shared.specs = s
            remindersChanged = true
        }
        if remindersChanged { d.set(true, forKey: "sync.remindersDirty") }
    }
}

extension ReminderStore {
    func syncAfterCloud(vm: AppViewModel) {
        let d = UserDefaults.standard
        guard d.bool(forKey: "sync.remindersDirty") else { return }
        d.set(false, forKey: "sync.remindersDirty")
        rescheduleAll(vm: vm)
        applyGeneral(vm: vm)
    }
}

// MARK: - Konto synchronizacji (Firebase Auth)
@MainActor
final class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published var email: String? = nil
    @Published var busy = false
    @Published var message: String? = nil
    @Published var lastSync: Date? = nil

    private var handle: AuthStateDidChangeListenerHandle?

    private init() {
        email = Auth.auth().currentUser?.email
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in self?.email = user?.email }
        }
    }

    func signIn(email: String, password: String, vm: AppViewModel) {
        perform(vm: vm, success: "Zalogowano. Pobieram postęp…") {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        }
    }

    func register(email: String, password: String, vm: AppViewModel) {
        perform(vm: vm, success: "Konto założone. Wysyłam postęp do chmury…") {
            _ = try await Auth.auth().createUser(withEmail: email, password: password)
        }
    }

    func resetPassword(email: String) {
        let address = email.trimmingCharacters(in: .whitespaces)
        guard !address.isEmpty else { message = "Wpisz najpierw adres e-mail."; return }
        Task {
            do {
                try await Auth.auth().sendPasswordReset(withEmail: address)
                message = "Wysłałem link do zmiany hasła na \(address)."
            } catch {
                message = Self.describe(error)
            }
        }
    }

    func signOut(vm: AppViewModel) {
        do {
            try Auth.auth().signOut()
            UserDefaults.standard.set(false, forKey: "auth.startSkipped")
            UserDefaults.standard.set(false, forKey: "sync.localDirty")
            message = "Wylogowano. Postęp zostaje na tym urządzeniu."
            vm.loadFromCloud()
        } catch {
            message = Self.describe(error)
        }
    }

    private func perform(vm: AppViewModel, success: String, _ action: @escaping @MainActor () async throws -> Void) {
        busy = true
        message = nil
        Task {
            do {
                try await action()
                Self.uploadPushToken()
                CloudSyncManager.resetDirtyState()
                vm.loadFromCloud()
                message = success
            } catch {
                message = Self.describe(error)
            }
            busy = false
        }
    }

    private static func uploadPushToken() {
        guard let uid = Auth.auth().currentUser?.uid,
              let token = UserDefaults.standard.string(forKey: "push.fcmToken") else { return }
        Firestore.firestore().collection("users").document(uid)
            .setData(["fcmToken": token], merge: true)
    }

    private static func describe(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "FIRAuthErrorDomain" {
            switch ns.code {
            case 17008: return "Niepoprawny adres e-mail."
            case 17007: return "Ten e-mail ma już konto. Użyj „Zaloguj”."
            case 17026: return "Hasło jest za słabe (min. 6 znaków)."
            case 17009, 17004, 17011: return "Zły e-mail lub hasło."
            case 17020: return "Brak połączenia z internetem."
            case 17010: return "Za dużo prób. Spróbuj za chwilę."
            default: break
            }
        }
        return ns.localizedDescription
    }
}

// MARK: - Synchronizacja (Firestore + lokalna kopia).
// Konflikty rozstrzyga stan „lokalna zmiana oczekuje na wysłanie”, nie zegar urządzenia.
final class CloudSyncManager: @unchecked Sendable {
    private let queue = DispatchQueue(label: "local.backup", qos: .utility)
    private var listener: ListenerRegistration?
    private var uploadWork: DispatchWorkItem?
    private var pending: SyncPayload?
    private var adoptionUntil = Date.distantPast
    private var saveGeneration = 0
    private var ready = false
    private var loadDone = false

    private var localDirty: Bool {
        get { UserDefaults.standard.bool(forKey: "sync.localDirty") }
        set { UserDefaults.standard.set(newValue, forKey: "sync.localDirty") }
    }

    static func resetDirtyState() {
        UserDefaults.standard.set(false, forKey: "sync.localDirty")
    }

    static func resetStamp() {
        resetDirtyState()
    }

    private var fileURL: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("backup.json")
    }

    private var docRef: DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return Firestore.firestore().collection("users").document(uid).collection("data").document("state")
    }

    // MARK: Zapis
    func save(_ payload: SyncPayload) {
        writeBackup(payload)
        guard Auth.auth().currentUser != nil, loadDone else { return }
        saveGeneration += 1
        localDirty = true
        if ready {
            scheduleUpload(payload, generation: saveGeneration)
        } else {
            pending = payload
        }
    }

    private func writeBackup(_ payload: SyncPayload) {
        guard let url = fileURL,
              let data = try? JSONEncoder().encode(payload) else { return }
        queue.async {
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                print("Local backup failed: \(error)")
            }
        }
    }

    private func readBackup() -> SyncPayload? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SyncPayload.self, from: data)
    }

    private func scheduleUpload(_ payload: SyncPayload, generation: Int) {
        uploadWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.upload(payload, generation: generation) }
        uploadWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    private func upload(_ payload: SyncPayload, generation: Int) {
        guard let ref = docRef,
              let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        ref.setData(["json": json,
                     "updatedAt": FieldValue.serverTimestamp(),
                     "platform": "ios"]) { [weak self] error in
            guard let self else { return }
            if error == nil {
                if self.saveGeneration == generation { self.localDirty = false }
                Task { @MainActor in AuthManager.shared.lastSync = Date() }
            }
        }
    }

    private func becameReady() {
        ready = true
        if let p = pending {
            pending = nil
            if localDirty { scheduleUpload(p, generation: saveGeneration) }
        } else if localDirty, let backup = readBackup() {
            scheduleUpload(backup, generation: saveGeneration)
        }
    }

    // MARK: Odczyt
    private func decode(_ dict: [String: Any]?) -> SyncPayload? {
        guard let dict,
              let json = dict["json"] as? String,
              let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(SyncPayload.self, from: data)
    }

    func load() async -> SyncPayload? {
        loadDone = false
        ready = false
        defer { loadDone = true }
        let hasLocalChanges = localDirty
        if let ref = docRef {
            do {
                let snap = try await ref.getDocument()
                let fromServer = !snap.metadata.isFromCache
                if snap.exists, let payload = decode(snap.data()) {
                    if fromServer { ready = true }
                    guard hasLocalChanges else { return payload }
                    let local = readBackup() ?? payload
                    if ready { scheduleUpload(local, generation: saveGeneration) }
                    return local
                }
                if fromServer {
                    ready = true
                    if hasLocalChanges, let local = readBackup() {
                        scheduleUpload(local, generation: saveGeneration)
                        return local
                    }
                    return nil
                }
            } catch {
                // brak sieci: korzystamy z lokalnej kopii
            }
        }
        return readBackup()
    }

    // MARK: Nasłuchiwanie zmian z innych urządzeń
    func startListening(onChange: @escaping (SyncPayload) -> Void) {
        listener?.remove()
        listener = nil
        guard let ref = docRef else { return }
        listener = ref.addSnapshotListener { [weak self] snap, _ in
            guard let self, let snap, snap.exists, !snap.metadata.hasPendingWrites else { return }
            if !snap.metadata.isFromCache && !self.ready { self.becameReady() }
            guard !self.localDirty, let payload = self.decode(snap.data()) else { return }
            onChange(payload)
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    // MARK: Łączenie: lokalna niezsynchronizowana zmiana ma pierwszeństwo.
    func merge(local: SyncPayload, remote: SyncPayload) -> SyncPayload {
        guard Auth.auth().currentUser != nil, !localDirty else { return local }
        return remote
    }
}

// MARK: - Ustawienia: sekcja synchronizacji
struct AccountSyncSection: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var auth = AuthManager.shared
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        Section {
            if let mail = auth.email {
                HStack {
                    Label("Zalogowano", systemImage: "icloud.fill")
                    Spacer()
                    Text(mail).foregroundStyle(.secondary).lineLimit(1)
                }
                if let last = auth.lastSync {
                    HStack {
                        Label("Ostatnia synchronizacja", systemImage: "clock.arrow.circlepath")
                        Spacer()
                        Text(last, style: .time).foregroundStyle(.secondary)
                    }
                }
                Button {
                    vm.loadFromCloud()
                    vm.saveToCloud()
                } label: {
                    Label("Synchronizuj teraz", systemImage: "arrow.triangle.2.circlepath")
                }
                Button(role: .destructive) {
                    auth.signOut(vm: vm)
                } label: {
                    Label("Wyloguj", systemImage: "rectangle.portrait.and.arrow.right")
                }
            } else {
                TextField("E-mail", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Hasło (min. 6 znaków)", text: $password)
                    .textContentType(.password)
                Button {
                    auth.signIn(email: email.trimmingCharacters(in: .whitespaces), password: password, vm: vm)
                } label: {
                    Label("Zaloguj", systemImage: "person.fill.checkmark")
                }
                .disabled(email.isEmpty || password.isEmpty || auth.busy)
                Button {
                    auth.register(email: email.trimmingCharacters(in: .whitespaces), password: password, vm: vm)
                } label: {
                    Label("Załóż konto", systemImage: "person.badge.plus")
                }
                .disabled(email.isEmpty || password.count < 6 || auth.busy)
                Button("Nie pamiętam hasła") {
                    auth.resetPassword(email: email)
                }
                .font(.footnote)
            }
            if auth.busy {
                ProgressView()
            }
            if let message = auth.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Synchronizacja")
        } footer: {
            Text("Zaloguj się tym samym kontem na iPhonie, iPadzie i Macu. Konflikt rozstrzyga kolejność synchronizacji, a nie zegar urządzenia. Przy pierwszym logowaniu dane z chmury zastępują dane na tym urządzeniu.")
        }
    }
}
