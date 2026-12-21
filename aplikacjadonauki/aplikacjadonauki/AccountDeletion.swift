import SwiftUI
import FirebaseAuth
import FirebaseFirestore

extension AuthManager {
    /// Trwale usuwa konto: dane w Firestore oraz konto w Firebase Auth.
    func deleteAccount(vm: AppViewModel) {
        guard let user = Auth.auth().currentUser else { return }
        busy = true
        message = nil
        Task {
            do {
                let uid = user.uid
                let db = Firestore.firestore()
                try? await db.collection("users").document(uid)
                    .collection("data").document("state").delete()
                try? await db.collection("users").document(uid).delete()
                try await user.delete()
                Self.wipeLocalData()
                vm.loadFromCloud()
                message = "Konto zostalo trwale usuniete."
            } catch {
                let ns = error as NSError
                if ns.domain == "FIRAuthErrorDomain" && ns.code == 17014 {
                    message = "Ze wzgledow bezpieczenstwa zaloguj sie ponownie, a potem usun konto."
                } else {
                    message = "Nie udalo sie usunac konta: \(ns.localizedDescription)"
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
                    Label("Usun konto", systemImage: "person.crop.circle.badge.minus")
                }
                .disabled(auth.busy)
                .confirmationDialog(
                    "Usunac konto na stale?",
                    isPresented: $showConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Usun konto", role: .destructive) {
                        auth.deleteAccount(vm: vm)
                    }
                    Button("Anuluj", role: .cancel) {}
                } message: {
                    Text("Usuniemy Twoje konto, postep i dane z chmury. Nie da sie tego cofnac.")
                }
            } header: {
                Text("Usun konto")
            } footer: {
                Text("Trwale usuwa konto i dane w chmurze. Tej operacji nie mozna cofnac.")
            }
        }
    }
}
