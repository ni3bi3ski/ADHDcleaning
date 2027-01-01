import SwiftUI
import FirebaseAuth
import FirebaseFirestore

extension AuthManager {
    /// Trwale usuwa konto: wiadomości w drużynach, dane w Firestore oraz konto w Firebase Auth.
    func deleteAccount(vm: AppViewModel) {
        guard let user = Auth.auth().currentUser else { return }
        busy = true
        message = nil
        Task {
            do {
                let uid = user.uid
                let db = Firestore.firestore()

                // Nie usuwaj danych, dopóki logowanie nie jest świeże: inaczej user.delete() może się nie udać po skasowaniu danych.
                if let last = user.metadata.lastSignInDate,
                   Date().timeIntervalSince(last) > 5 * 60 {
                    message = "Ze względów bezpieczeństwa zaloguj się ponownie, a potem usuń konto."
                    busy = false
                    return
                }

                // Drużyny: usuń własne wiadomości i wypisz się z listy członków.
                // Każdy błąd przerywa całość, zanim usuniemy konto Auth.
                let teams = try await db.collection("teams").whereField("members", arrayContains: uid).getDocuments()
                for team in teams.documents {
                    let msgs = try await team.reference.collection("messages").whereField("uid", isEqualTo: uid).getDocuments()
                    for m in msgs.documents {
                        try await m.reference.delete()
                    }
                    try await team.reference.updateData([
                        "members": FieldValue.arrayRemove([uid]),
                        "names.\(uid)": FieldValue.delete()
                    ])
                }

                // Ligi: usuń członkostwo i dokument członka
                let leagues = try await db.collection("leagues")
                    .whereField("memberUids", arrayContains: uid)
                    .getDocuments()
                for league in leagues.documents {
                    let batch = db.batch()
                    batch.updateData(["memberUids": FieldValue.arrayRemove([uid])], forDocument: league.reference)
                    batch.deleteDocument(league.reference.collection("members").document(uid))
                    try await batch.commit()
                }

                try await db.collection("users").document(uid)
                    .collection("data").document("state").delete()
                try await db.collection("users").document(uid).delete()
                try await user.delete()

                TeamBoss.shared.leave()
                TeamChatStore.shared.stop()
                Self.wipeLocalData()
                vm.loadFromCloud()
                message = "Konto zostało trwale usunięte."
            } catch {
                let ns = error as NSError
                if ns.domain == "FIRAuthErrorDomain" && ns.code == 17014 {
                    message = "Ze względów bezpieczeństwa zaloguj się ponownie, a potem usuń konto."
                } else {
                    message = "Nie udało się posprzątać danych w chmurze. Konto NIE zostało usunięte. Spróbuj ponownie: \(ns.localizedDescription)"
                }
            }
            busy = false
        }
    }

    static func wipeLocalData() {
        let d = UserDefaults.standard
        for key in Array(d.dictionaryRepresentation().keys) {
            d.removeObject(forKey: key)
        }
    }
}

struct DeleteAccountSection: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var auth = AuthManager.shared
    @State private var showConfirm = false

    var body: some View {
        if auth.email != nil {
            Section {
                Button(role: .destructive) {
                    showConfirm = true
                } label: {
                    Label("Usuń konto", systemImage: "person.crop.circle.badge.minus")
                }
                .disabled(auth.busy)
                .confirmationDialog(
                    "Usunąć konto na stałe?",
                    isPresented: $showConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Usuń konto", role: .destructive) {
                        auth.deleteAccount(vm: vm)
                    }
                    Button("Anuluj", role: .cancel) {}
                } message: {
                    Text("Usuniemy Twoje konto, postęp, wiadomości w drużynach i dane z chmury. Nie da się tego cofnąć.")
                }
            } header: {
                Text("Usuń konto")
            } footer: {
                Text("Trwale usuwa konto i dane w chmurze. Tej operacji nie można cofnąć.")
            }
        }
    }
}
