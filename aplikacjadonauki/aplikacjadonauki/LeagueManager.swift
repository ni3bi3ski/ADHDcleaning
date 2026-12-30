import Foundation
import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

struct League: Identifiable, Equatable {
    let id: String
    var name: String
    var memberUids: [String]
    var maxMembers: Int
    var createdAt: Date
    var code: String { id }
}

struct LeagueMember: Identifiable, Equatable {
    let id: String
    var displayName: String
    var weeklyXp: Int
    var level: Int
    var joinedAt: Date
}

struct LeagueError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class LeagueManager: ObservableObject {
    static let shared = LeagueManager()

    @Published private(set) var league: League?
    @Published private(set) var members: [LeagueMember] = []
    @Published private(set) var loading = false
    @Published var message: String?

    private var leagueListener: ListenerRegistration?
    private var membersListener: ListenerRegistration?

    private let db = Firestore.firestore()
    private let codeKey = "league.code"

    private init() {}

    var isInLeague: Bool { league != nil }
    var myUid: String? { Auth.auth().currentUser?.uid }

    var ranking: [LeagueMember] {
        members.sorted {
            if $0.weeklyXp == $1.weeklyXp { return $0.displayName < $1.displayName }
            return $0.weeklyXp > $1.weeklyXp
        }
    }

    var myRank: Int? {
        guard let uid = myUid else { return nil }
        return ranking.firstIndex(where: { $0.id == uid }).map { $0 + 1 }
    }

    func start() {
        stop()
        guard let uid = myUid else { return }
        loading = true
        Task {
            defer { loading = false }
            var code = UserDefaults.standard.string(forKey: codeKey)
            if code == nil, let snap = try? await db.collection("users").document(uid).getDocument() {
                code = snap.data()?["leagueId"] as? String
            }
            guard let resolved = code else { return }
            await attach(code: resolved)
        }
    }

    func stop() {
        leagueListener?.remove(); leagueListener = nil
        membersListener?.remove(); membersListener = nil
        league = nil
        members = []
    }

    func create(name: String, displayName: String, level: Int) async {
        guard let uid = myUid else { message = "Zaloguj się, żeby założyć ligę."; return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, trimmed.count <= 30 else {
            message = "Nazwa ligi musi mieć od 2 do 30 znaków."; return
        }
        loading = true
        defer { loading = false }
        do {
            let code = try await uniqueCode()
            let ref = db.collection("leagues").document(code)
            let batch = db.batch()
            batch.setData([
                "name": trimmed,
                "memberUids": [uid],
                "maxMembers": 20,
                "createdAt": FieldValue.serverTimestamp()
            ], forDocument: ref)
            batch.setData([
                "displayName": displayName.isEmpty ? "Gracz" : displayName,
                "weeklyXp": 0,
                "level": level,
                "joinedAt": FieldValue.serverTimestamp()
            ], forDocument: ref.collection("members").document(uid))
            batch.setData(["leagueId": code], forDocument: db.collection("users").document(uid), merge: true)
            try await batch.commit()
            UserDefaults.standard.set(code, forKey: codeKey)
            await attach(code: code)
            message = "Liga \(code) gotowa. Wyślij kod znajomym."
        } catch {
            message = Self.describe(error)
        }
    }

    func join(code raw: String, displayName: String, level: Int) async {
        guard let uid = myUid else { message = "Zaloguj się, żeby dołączyć."; return }
        let code = raw.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard code.count == 8 else { message = "Kod ma 8 znaków."; return }
        loading = true
        defer { loading = false }
        do {
            let ref = db.collection("leagues").document(code)
            let snap = try await ref.getDocument()
            guard snap.exists else { message = "Nie ma ligi o tym kodzie."; return }
            let uids = (snap.data()?["memberUids"] as? [String]) ?? []
            let limit = (snap.data()?["maxMembers"] as? Int) ?? 20
            guard !uids.contains(uid) else {
                UserDefaults.standard.set(code, forKey: codeKey)
                await attach(code: code)
                return
            }
            guard uids.count < limit else { message = "Ta liga jest pełna."; return }
            let batch = db.batch()
            batch.updateData(["memberUids": FieldValue.arrayUnion([uid])], forDocument: ref)
            batch.setData([
                "displayName": displayName.isEmpty ? "Gracz" : displayName,
                "weeklyXp": 0,
                "level": level,
                "joinedAt": FieldValue.serverTimestamp()
            ], forDocument: ref.collection("members").document(uid))
            batch.setData(["leagueId": code], forDocument: db.collection("users").document(uid), merge: true)
            try await batch.commit()
            UserDefaults.standard.set(code, forKey: codeKey)
            await attach(code: code)
            message = "Dołączyłeś do ligi \(code)."
        } catch {
            message = Self.describe(error)
        }
    }

    func leave() async {
        guard let uid = myUid, let current = league else { return }
        loading = true
        defer { loading = false }
        do {
            let ref = db.collection("leagues").document(current.code)
            let batch = db.batch()
            batch.updateData(["memberUids": FieldValue.arrayRemove([uid])], forDocument: ref)
            batch.deleteDocument(ref.collection("members").document(uid))
            batch.setData(["leagueId": FieldValue.delete()], forDocument: db.collection("users").document(uid), merge: true)
            try await batch.commit()
            UserDefaults.standard.removeObject(forKey: codeKey)
            stop()
            message = "Opuściłeś ligę."
        } catch {
            message = Self.describe(error)
        }
    }

    func submitWeeklyXp(_ xp: Int, displayName: String, level: Int) {
        guard let uid = myUid, let code = league?.code else { return }
        db.collection("leagues").document(code).collection("members").document(uid)
            .setData([
                "displayName": displayName.isEmpty ? "Gracz" : displayName,
                "weeklyXp": xp,
                "level": level
            ], merge: true)
    }

    private func attach(code: String) async {
        stop()
        let ref = db.collection("leagues").document(code)
        leagueListener = ref.addSnapshotListener { [weak self] snap, _ in
            Task { @MainActor in
                guard let self else { return }
                guard let snap, snap.exists, let data = snap.data() else {
                    self.league = nil
                    self.members = []
                    return
                }
                let uids = (data["memberUids"] as? [String]) ?? []
                guard let uid = self.myUid, uids.contains(uid) else {
                    UserDefaults.standard.removeObject(forKey: self.codeKey)
                    self.league = nil
                    self.members = []
                    return
                }
                self.league = League(
                    id: snap.documentID,
                    name: (data["name"] as? String) ?? "Liga",
                    memberUids: uids,
                    maxMembers: (data["maxMembers"] as? Int) ?? 20,
                    createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
                )
                self.listenMembers(code: code)
            }
        }
    }

    private func listenMembers(code: String) {
        membersListener?.remove()
        membersListener = db.collection("leagues").document(code).collection("members")
            .addSnapshotListener { [weak self] snap, _ in
                guard let snap else { return }
                let list: [LeagueMember] = snap.documents.map { doc in
                    let d = doc.data()
                    return LeagueMember(
                        id: doc.documentID,
                        displayName: (d["displayName"] as? String) ?? "Gracz",
                        weeklyXp: (d["weeklyXp"] as? Int) ?? 0,
                        level: (d["level"] as? Int) ?? 1,
                        joinedAt: (d["joinedAt"] as? Timestamp)?.dateValue() ?? Date()
                    )
                }
                Task { @MainActor in self?.members = list }
            }
    }

    private func uniqueCode() async throws -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        for _ in 0..<6 {
            let candidate = String((0..<8).map { _ in alphabet.randomElement()! })
            let snap = try await db.collection("leagues").document(candidate).getDocument()
            if !snap.exists { return candidate }
        }
        throw LeagueError(message: "Nie udało się wygenerować kodu. Spróbuj ponownie.")
    }

    private static func describe(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "FIRFirestoreErrorDomain" {
            switch ns.code {
            case 7: return "Brak uprawnień. Sprawdź, czy reguły ligi są opublikowane."
            case 14: return "Brak połączenia z internetem."
            default: break
            }
        }
        return ns.localizedDescription
    }
}
