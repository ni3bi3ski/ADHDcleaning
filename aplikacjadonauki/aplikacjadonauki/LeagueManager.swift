import Foundation
import Combine
import FirebaseFirestore
import FirebaseAuth

struct LeagueMember: Identifiable {
    var id: String { uid }
    var uid: String
    var displayName: String
    var weeklyXp: Int
    var level: Int
}

struct League {
    var code: String
    var name: String
    var memberUids: [String]
    var createdAt: Date?
    var maxMembers: Int
}

typealias LeagueInfo = League

@MainActor
final class LeagueManager: ObservableObject {
    static let shared = LeagueManager()

    @Published var leagueCode: String?
    @Published var members: [LeagueMember] = []
    @Published var info: League?
    @Published var loading = false
    @Published var message: String?

    private let db = Firestore.firestore()
    private let codeKey = "league.code"
    private var membersListener: ListenerRegistration?
    private var leagueListener: ListenerRegistration?
    private var userListener: ListenerRegistration?

    var myUid: String? { Auth.auth().currentUser?.uid }
    var isInLeague: Bool { leagueCode != nil }
    var league: League? { info }
    var ranking: [LeagueMember] { members }

    var myRank: Int? {
        guard let uid = myUid,
              let index = members.firstIndex(where: { $0.uid == uid }) else {
            return nil
        }
        return index + 1
    }

    private init() {
        leagueCode = UserDefaults.standard.string(forKey: codeKey)
    }

    func start() {
        if let code = leagueCode { Task { await attach(code: code) } }
        guard userListener == nil, let uid = myUid else { return }
        userListener = db.collection("users").document(uid)
            .addSnapshotListener { [weak self] snap, _ in
                guard let self else { return }
                let code = snap?.data()?["leagueId"] as? String
                Task { @MainActor in
                    if let code, !code.isEmpty, code != self.leagueCode {
                        UserDefaults.standard.set(code, forKey: self.codeKey)
                        self.leagueCode = code
                        await self.attach(code: code)
                    } else if code == nil, self.leagueCode != nil {
                        self.detach()
                    }
                }
            }
    }

    func stop() {
        membersListener?.remove(); membersListener = nil
        leagueListener?.remove(); leagueListener = nil
        userListener?.remove(); userListener = nil
    }

    // MARK: - Create

    func create(name rawName: String, displayName: String, level: Int) async -> String? {
        guard let uid = myUid else { message = "Zaloguj się, żeby utworzyć ligę."; return nil }
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 2 else { message = "Nazwa ligi jest za krótka."; return nil }
        let code = Self.generateCode()
        let ref = db.collection("leagues").document(code)
        let memberName = displayName.isEmpty ? "Gracz" : displayName
        loading = true
        defer { loading = false }
        do {
            try await ref.setData([
                "ownerUid": uid,
                "name": name,
                "memberUids": [uid],
                "createdAt": FieldValue.serverTimestamp(),
                "maxMembers": 20
            ])
            try await ref.collection("members").document(uid).setData([
                "displayName": memberName,
                "weeklyXp": 0,
                "level": level,
                "joinedAt": FieldValue.serverTimestamp()
            ])
            try await db.collection("users").document(uid).setData(["leagueId": code], merge: true)
            UserDefaults.standard.set(code, forKey: codeKey)
            await attach(code: code)
            return code
        } catch {
            message = Self.describe(error)
            return nil
        }
    }

    static func generateCode() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<8).map { _ in alphabet.randomElement()! })
    }

    // MARK: - Join

    func join(code raw: String, displayName: String, level: Int) async {
        guard let uid = myUid else { message = "Zaloguj się, żeby dołączyć."; return }
        let code = raw.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard code.count == 8 else { message = "Kod ma 8 znaków."; return }
        loading = true
        defer { loading = false }
        do {
            let ref = db.collection("leagues").document(code)
            let userRef = db.collection("users").document(uid)
            let memberRef = ref.collection("members").document(uid)
            let name = displayName.isEmpty ? "Gracz" : displayName

            let _ = try await db.runTransaction({ (transaction, errorPointer) -> Any? in
                let snap: DocumentSnapshot
                do {
                    snap = try transaction.getDocument(ref)
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
                guard snap.exists, let data = snap.data() else {
                    errorPointer?.pointee = NSError(
                        domain: "League",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Nie ma ligi o tym kodzie."]
                    )
                    return nil
                }
                let uids = (data["memberUids"] as? [String]) ?? []
                let limit = (data["maxMembers"] as? Int) ?? 20
                if uids.contains(uid) { return nil }
                guard uids.count < limit else {
                    errorPointer?.pointee = NSError(
                        domain: "League",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Ta liga jest pełna."]
                    )
                    return nil
                }
                transaction.updateData(
                    ["memberUids": FieldValue.arrayUnion([uid])],
                    forDocument: ref
                )
                transaction.setData([
                    "displayName": name,
                    "weeklyXp": 0,
                    "level": level,
                    "joinedAt": FieldValue.serverTimestamp()
                ], forDocument: memberRef)
                return nil
            })

            try await userRef.setData(["leagueId": code], merge: true)
            UserDefaults.standard.set(code, forKey: codeKey)
            await attach(code: code)
            message = "Dołączyłeś do ligi \(code)."
        } catch {
            message = Self.describe(error)
        }
    }

    // MARK: - Leave

    func leave() async {
        guard let uid = myUid, let code = leagueCode else { return }
        loading = true
        defer { loading = false }
        let ref = db.collection("leagues").document(code)
        do {
            try await ref.updateData(["memberUids": FieldValue.arrayRemove([uid])])
            try await ref.collection("members").document(uid).delete()
            try await db.collection("users").document(uid).updateData(["leagueId": FieldValue.delete()])
            detach()
            message = "Opuściłeś ligę."
        } catch {
            message = Self.describe(error)
        }
    }

    // MARK: - Attach

    func attach(code: String) async {
        leagueCode = code
        UserDefaults.standard.set(code, forKey: codeKey)
        let ref = db.collection("leagues").document(code)

        membersListener?.remove(); leagueListener?.remove()

        leagueListener = ref.addSnapshotListener { [weak self] snap, _ in
            guard let self else { return }
            guard let data = snap?.data() else {
                Task { @MainActor in self.detach() }
                return
            }
            Task { @MainActor in
                self.info = League(
                    code: code,
                    name: (data["name"] as? String) ?? "Liga znajomych",
                    memberUids: data["memberUids"] as? [String] ?? [],
                    createdAt: (data["createdAt"] as? Timestamp)?.dateValue(),
                    maxMembers: data["maxMembers"] as? Int ?? 20
                )
            }
        }

        membersListener = ref.collection("members").addSnapshotListener { [weak self] snap, _ in
            guard let self, let docs = snap?.documents else { return }
            let list = docs.compactMap { doc -> LeagueMember? in
                let d = doc.data()
                guard let name = d["displayName"] as? String else { return nil }
                return LeagueMember(
                    uid: doc.documentID,
                    displayName: name,
                    weeklyXp: d["weeklyXp"] as? Int ?? 0,
                    level: d["level"] as? Int ?? 1
                )
            }
            .sorted { $0.weeklyXp > $1.weeklyXp }
            Task { @MainActor in self.members = list }
        }
    }

    func detach() {
        membersListener?.remove(); membersListener = nil
        leagueListener?.remove(); leagueListener = nil
        leagueCode = nil
        info = nil
        members = []
        UserDefaults.standard.removeObject(forKey: codeKey)
    }

    // MARK: - XP

    func submitWeeklyXp(_ xp: Int, displayName: String, level: Int) {
        Task { await pushXP(xp, displayName: displayName, level: level) }
    }

    private func pushXP(_ xp: Int, displayName: String, level: Int) async {
        guard let uid = myUid, let code = leagueCode else { return }
        let ref = db.collection("leagues").document(code)
            .collection("members").document(uid)
        let name = displayName.isEmpty ? "Gracz" : displayName
        try? await ref.setData([
            "displayName": name,
            "weeklyXp": xp,
            "level": level
        ], merge: true)
    }

    // MARK: - Errors

    static func describe(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == FirestoreErrorDomain {
            switch ns.code {
            case FirestoreErrorCode.permissionDenied.rawValue:
                return "Brak uprawnień. Sprawdź reguły Firestore."
            case FirestoreErrorCode.unavailable.rawValue:
                return "Brak połączenia z internetem."
            default:
                return ns.localizedDescription
            }
        }
        return ns.localizedDescription
    }
}
