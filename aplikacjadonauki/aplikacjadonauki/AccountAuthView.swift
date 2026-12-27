import SwiftUI

struct AccountAuthView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var auth = AuthManager.shared
    @Environment(\.dismiss) private var dismiss

    enum Mode: String, CaseIterable {
        case signIn = "Zaloguj"
        case signUp = "Załóż konto"
    }

    @State private var mode: Mode = .signIn
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @FocusState private var focused: Field?

    private enum Field { case email, password, confirm }

    private var isEmailValid: Bool {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        return trimmed.contains("@") && trimmed.contains(".") && trimmed.count > 5
    }

    private var canSubmit: Bool {
        guard isEmailValid, !auth.busy else { return false }
        if mode == .signIn { return password.count >= 6 }
        return password.count >= 6 && password == confirmPassword
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                modePicker
                form
                submitButton
                orDivider
                AppleSignInButton(vm: vm)
                secondaryActions
                legal
            }
            .padding(22)
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(background)
        .navigationTitle("Konto")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Pomiń") { dismiss() }
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: mode) { _, _ in
            confirmPassword = ""
            auth.message = nil
        }
        .animation(.easeInOut(duration: 0.2), value: mode)
    }

    private var header: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 84, height: 84)
                Image(systemName: "icloud.and.arrow.up.fill")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.purple)
            }
            Text(mode == .signIn ? "Witaj ponownie" : "Zacznij od nowa")
                .font(.title2.bold())
            Text("Zaloguj się, aby Twoje nawyki, XP i gold były na każdym urządzeniu.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
        .padding(.top, 8)
    }

    private var modePicker: some View {
        Picker("Tryb", selection: $mode) {
            ForEach(Mode.allCases, id: \.self) { item in
                Text(item.rawValue).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    private var form: some View {
        VStack(spacing: 14) {
            field(icon: "envelope.fill") {
                TextField("E-mail", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focused, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focused = .password }
            }

            field(icon: "lock.fill") {
                HStack(spacing: 8) {
                    Group {
                        if showPassword {
                            TextField("Hasło", text: $password)
                        } else {
                            SecureField("Hasło", text: $password)
                        }
                    }
                    .textContentType(mode == .signIn ? .password : .newPassword)
                    .focused($focused, equals: .password)
                    .submitLabel(mode == .signIn ? .go : .next)
                    .onSubmit { if mode == .signUp { focused = .confirm } }

                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            if mode == .signUp {
                field(icon: "lock.rotation") {
                    SecureField("Powtórz hasło", text: $confirmPassword)
                        .textContentType(.newPassword)
                        .focused($focused, equals: .confirm)
                        .submitLabel(.done)
                }
            }

            if let error = validationMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let message = auth.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.purple.opacity(0.12), lineWidth: 1)
        )
    }

    private func field<Content: View>(icon: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(Font.system(.subheadline).weight(.semibold))
                .foregroundStyle(.purple.opacity(0.8))
                .frame(width: 22)
            content()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private var validationMessage: String? {
        guard mode == .signUp else { return nil }
        if !confirmPassword.isEmpty && password != confirmPassword {
            return "Hasła nie są takie same."
        }
        if !password.isEmpty && password.count < 6 {
            return "Hasło musi mieć co najmniej 6 znaków."
        }
        return nil
    }

    private var submitButton: some View {
        Button {
            focused = nil
            let trimmed = email.trimmingCharacters(in: .whitespaces)
            if mode == .signIn {
                auth.signIn(email: trimmed, password: password, vm: vm)
            } else {
                auth.register(email: trimmed, password: password, vm: vm)
            }
        } label: {
            HStack(spacing: 8) {
                if auth.busy {
                    ProgressView().tint(.white)
                }
                Text(mode == .signIn ? "Zaloguj się" : "Załóż konto")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(canSubmit ? Color.purple : Color.purple.opacity(0.35))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .disabled(!canSubmit)
        .animation(.easeInOut(duration: 0.15), value: canSubmit)
    }

    private var orDivider: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 1)
            Text("lub")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Rectangle()
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 1)
        }
        .padding(.vertical, 2)
    }

    private var secondaryActions: some View {
        VStack(spacing: 12) {
            if mode == .signIn {
                Button("Nie pamiętam hasła") {
                    auth.resetPassword(email: email)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.purple)
            }
            Button {
                dismiss()
            } label: {
                Text("Korzystaj bez konta")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var legal: some View {
        VStack(spacing: 6) {
            Text(mode == .signIn
                 ? "Logując się, akceptujesz regulamin i politykę prywatności."
                 : "Zakładając konto, akceptujesz regulamin i politykę prywatności.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 14) {
                Link("Regulamin", destination: URL(string: "https://jarekzurawski.pl/focusmaster-terms.html")!)
                Link("Prywatność", destination: URL(string: "https://jarekzurawski.pl/focusmaster-privacy.html")!)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.purple)
        }
        .padding(.top, 6)
    }

    private var background: some View {
        LinearGradient(
            colors: [Color.purple.opacity(0.10), Color(.systemGroupedBackground)],
            startPoint: .top,
            endPoint: .center
        )
        .ignoresSafeArea()
    }
}
