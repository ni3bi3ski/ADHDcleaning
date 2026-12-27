import SwiftUI
import Combine
import FirebaseAuth

// MARK: - Ekran startowy z logowaniem
struct StartLoginView: View {
    var onSkip: () -> Void

    @ObservedObject private var auth = AuthManager.shared
    @StateObject private var apple = AppleSignInCoordinator()

    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var signUp = false
    @FocusState private var focused: Field?

    private enum Field { case email, password }


    private var emailValid: Bool {
        let t = email.trimmingCharacters(in: .whitespaces)
        return t.contains("@") && t.contains(".") && t.count > 5
    }

    private var canSubmit: Bool {
        !auth.busy && emailValid && password.count >= 6
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: FocusPalette.titleBackdrop,
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(colors: [FocusPalette.goldTitle.opacity(0.18), .clear],
                           center: .top, startRadius: 20, endRadius: 420)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    header
                    appleButton
                    orDivider
                    form
                    submitButton
                    hint
                    skipButton
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 28)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 52, weight: .bold))
                .foregroundStyle(LinearGradient(colors: [FocusPalette.goldTitle.opacity(0.95), FocusPalette.goldTitle],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: FocusPalette.goldTitle.opacity(0.4), radius: 12)

            Text("Focus Master")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [FocusPalette.goldTitleLight, FocusPalette.goldTitle],
                                                startPoint: .top, endPoint: .bottom))

            Text(signUp
                 ? "Załóż konto, żeby Twoje postępy były bezpieczne."
                 : "Zaloguj się, żeby Twoje nawyki były na każdym urządzeniu.")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.6))
                .multilineTextAlignment(.center)
        }
    }

    private var appleButton: some View {
        VStack(spacing: 8) {
            Button {
                focused = nil
                apple.start(vm: nil)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "apple.logo")
                        .font(Font.system(.body).weight(.medium))
                    Text("Kontynuuj z Apple")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.white)
                .foregroundStyle(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(auth.busy)

            if let error = apple.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var orDivider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1)
            Text("albo e-mailem").font(.footnote).foregroundStyle(Color.white.opacity(0.45))
            Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1)
        }
    }

    private var form: some View {
        VStack(spacing: 14) {
            field(icon: "envelope.fill") {
                TextField("E-mail", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(.white)
                    .focused($focused, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focused = .password }
            }

            field(icon: "lock.fill") {
                HStack(spacing: 8) {
                    Group {
                        if showPassword {
                            TextField("Hasło (min. 6 znaków)", text: $password)
                        } else {
                            SecureField("Hasło (min. 6 znaków)", text: $password)
                        }
                    }
                    .textContentType(signUp ? .newPassword : .password)
                    .foregroundStyle(.white)
                    .focused($focused, equals: .password)
                    .submitLabel(.go)

                    Button { showPassword.toggle() } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
            }

            if let message = auth.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Color.white.opacity(0.6))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func field<Content: View>(icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(Font.system(.subheadline).weight(.semibold))
                .foregroundStyle(FocusPalette.goldTitle.opacity(0.85))
                .frame(width: 22)
            content()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
            .strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
    }

    private var submitButton: some View {
        Button {
            focused = nil
            let address = email.trimmingCharacters(in: .whitespaces)
            if signUp {
                auth.quickRegister(email: address, password: password)
            } else {
                auth.quickSignIn(email: address, password: password)
            }
        } label: {
            HStack(spacing: 8) {
                if auth.busy { ProgressView().tint(.white) }
                Text(signUp ? "Załóż konto" : "Zaloguj się")
                    .font(.headline.weight(.heavy))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(canSubmit ? FocusPalette.goldTitle : FocusPalette.goldTitle.opacity(0.3))
            .foregroundStyle(Color.black.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .disabled(!canSubmit)
    }

    private var hint: some View {
        HStack(spacing: 16) {
            Button(signUp ? "Mam już konto" : "Załóż nowe konto") {
                signUp.toggle()
                auth.message = nil
            }
            if !signUp {
                Button("Nie pamiętam hasła") {
                    auth.resetPassword(email: email)
                }
            }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(FocusPalette.goldTitle.opacity(0.9))
    }

    private var skipButton: some View {
        VStack(spacing: 8) {
            Button {
                HapticManager.impact(.light)
                onSkip()
            } label: {
                Text("Pomiń — korzystaj bez konta")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(.plain)

            Text("Bez konta postęp zostaje tylko na tym urządzeniu.")
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.45))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }
}

// MARK: - Logowanie bez AppViewModel (ekran startowy)
extension AuthManager {
    func quickSignIn(email: String, password: String) {
        busy = true
        message = nil
        Task {
            do {
                _ = try await Auth.auth().signIn(withEmail: email, password: password)
                CloudSyncManager.resetStamp()
                message = "Zalogowano. Pobieram postęp…"
            } catch {
                message = Self.quickMessage(error)
            }
            busy = false
        }
    }

    func quickRegister(email: String, password: String) {
        busy = true
        message = nil
        Task {
            do {
                _ = try await Auth.auth().createUser(withEmail: email, password: password)
                CloudSyncManager.resetStamp()
                message = "Konto założone."
            } catch {
                message = Self.quickMessage(error)
            }
            busy = false
        }
    }

    fileprivate static func quickMessage(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "FIRAuthErrorDomain" {
            switch ns.code {
            case 17008: return "Niepoprawny adres e-mail."
            case 17007: return "Ten e-mail ma już konto. Użyj „Zaloguj się”."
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
