import SwiftUI
import Combine
import AuthenticationServices
import CryptoKit
import FirebaseAuth
import UIKit

// MARK: - Nonce
enum AppleNonce {
    static func random(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms)
            if status != errSecSuccess { continue }
            for byte in randoms where remaining > 0 {
                if Int(byte) < charset.count {
                    result.append(charset[Int(byte)])
                    remaining -= 1
                }
            }
        }
        return result
    }

    static func sha256(_ input: String) -> String {
        let hashed = SHA256.hash(data: Data(input.utf8))
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Koordynator logowania Apple
@MainActor
final class AppleSignInCoordinator: NSObject, ObservableObject {
    @Published var errorMessage: String?

    private var currentNonce: String?
    private weak var vm: AppViewModel?

    func start(vm: AppViewModel?) {
        self.vm = vm
        errorMessage = nil
        let nonce = AppleNonce.random()
        currentNonce = nonce

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = AppleNonce.sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8),
              let nonce = currentNonce else {
            errorMessage = "Apple nie zwrócił tokenu. Spróbuj ponownie."
            return
        }

        let firebaseCredential = OAuthProvider.appleCredential(
            withIDToken: idToken,
            rawNonce: nonce,
            fullName: credential.fullName
        )

        AuthManager.shared.signInWithApple(credential: firebaseCredential, vm: vm)
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        if let authError = error as? ASAuthorizationError, authError.code == .canceled {
            return
        }
        errorMessage = error.localizedDescription
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        if let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first {
            return window
        }
        if let scene {
            return UIWindow(windowScene: scene)
        }
        preconditionFailure("Brak UIWindowScene dla logowania przez Apple")
    }
}

// MARK: - AuthManager + Apple
extension AuthManager {
    func signInWithApple(credential: AuthCredential, vm: AppViewModel?) {
        busy = true
        message = nil
        Task {
            do {
                let result = try await Auth.auth().signIn(with: credential)
                CloudSyncManager.resetStamp()
                if let vm {
                    vm.loadFromCloud()
                }
                if result.user.email == nil {
                    message = "Zalogowano przez Apple. Adres e-mail jest ukryty."
                } else {
                    message = "Zalogowano przez Apple. Pobieram postęp…"
                }
            } catch {
                message = Self.appleMessage(for: error)
            }
            busy = false
        }
    }

    fileprivate static func appleMessage(for error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "FIRAuthErrorDomain" {
            switch ns.code {
            case 17020: return "Brak połączenia z internetem."
            case 17010: return "Za dużo prób. Spróbuj za chwilę."
            case 17094: return "To konto Apple jest już powiązane z innym użytkownikiem."
            default: break
            }
        }
        return ns.localizedDescription
    }
}

// MARK: - Przycisk (Ustawienia)
struct AppleSignInButton: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var auth = AuthManager.shared
    @StateObject private var coordinator = AppleSignInCoordinator()

    var body: some View {
        VStack(spacing: 8) {
            Button {
                coordinator.start(vm: vm)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "apple.logo")
                        .font(Font.system(.body).weight(.medium))
                    Text("Kontynuuj z Apple")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.primary)
                .foregroundStyle(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(auth.busy)

            if let error = coordinator.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
