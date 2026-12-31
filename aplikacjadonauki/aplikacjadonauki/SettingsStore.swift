import Foundation
import Combine
import SwiftUI
import StoreKit
import Security

class SettingsStore: ObservableObject {
    @Published var accentColorName: String {
        didSet { UserDefaults.standard.set(accentColorName, forKey: "accentColorName") }
    }
    private var cancellables = Set<AnyCancellable>()

    init() {
        accentColorName = UserDefaults.standard.string(forKey: "accentColorName") ?? "Niebieski"
        GameStore.shared.$theme
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    func colorFor(_ name: String) -> Color {
        if GameStore.shared.theme == .fantasy { return FantasyPalette.gold }
        switch name.lowercased() {
        case "niebieski", "blue":         return .blue
        case "fioletowy", "purple":       return .purple
        case "różowy", "pink":            return .pink
        case "czerwony", "red":           return .red
        case "pomarańczowy", "orange":    return .orange
        case "żółty", "yellow":          return .yellow
        case "zielony", "green":          return .green
        case "miętowy", "mint":           return .mint
        case "turkusowy", "teal":         return .teal
        case "indygo", "indigo":          return .indigo
        default:                          return .blue
        }
    }
}

// MARK: - Premium (StoreKit 2 — jednorazowy zakup + trial 7 dni)

@MainActor
final class PremiumStore: ObservableObject {
    static let shared = PremiumStore()
    static let freeCustomTaskLimit = 10
    static let productID = "pl.jarekzurawski.focusmaster.premium.lifetime"
    static let trialDays = 7
    /// Triale rozpoczęte przed tą datą startują od nowa (jednorazowo, wersja 1.4).
    static let trialResetCutoff = ISO8601DateFormatter()
        .date(from: "2026-12-29T00:00:00+01:00") ?? .distantPast

    /// Czy użytkownik kupił Premium (bez triala).
    @Published private(set) var isPurchased: Bool = false
    /// Czy trwa darmowy trial.
    @Published private(set) var isTrialing: Bool = false
    /// Czy pierwsze sprawdzenie uprawnień StoreKit już się zakończyło.
    @Published private(set) var isReady: Bool = false
    @Published private(set) var product: Product?
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    /// Pełny dostęp: zakupione LUB aktywny trial.
    var isPremium: Bool { isPurchased || isTrialing }

    private var updatesTask: Task<Void, Never>?
    private let purchasedKey = "premium.purchased"

    private init() {
        let purchased = UserDefaults.standard.bool(forKey: purchasedKey)
        if let start = PremiumStore.trialStart() {
            if start < PremiumStore.trialResetCutoff {
                PremiumStore.writeTrialStart(Date())
            }
        } else {
            PremiumStore.writeTrialStart(Date())
        }
        isPurchased = purchased
        isTrialing = PremiumStore.trialActive()
    }

    static func trialStart() -> Date? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "fm.trialStart",
            kSecReturnData as String: true
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(Date.self, from: data)
    }

    static func writeTrialStart(_ date: Date) {
        guard let data = try? JSONEncoder().encode(date) else { return }
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "fm.trialStart",
            kSecValueData as String: data
        ]
        SecItemDelete(q as CFDictionary)
        SecItemAdd(q as CFDictionary, nil)
    }

    static func trialActive() -> Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "debug.trialExpired") { return false }
        #endif
        guard trialDays > 0 else { return false }
        guard let start = trialStart() else { return false }
        let end = Calendar.current.date(byAdding: .day, value: trialDays, to: start) ?? start
        return end.timeIntervalSinceNow > 0
    }

    var trialDaysLeft: Int {
        guard let start = PremiumStore.trialStart() else { return 0 }
        let end = Calendar.current.date(byAdding: .day, value: PremiumStore.trialDays, to: start) ?? start
        return max(0, Int(ceil(end.timeIntervalSinceNow / 86400)))
    }

    func refreshAccess() {
        let purchased = UserDefaults.standard.bool(forKey: purchasedKey)
        isPurchased = purchased
        isTrialing = PremiumStore.trialActive()
    }

    func start() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
        Task {
            try? await Task.sleep(for: .seconds(4))
            isReady = true
        }
        Task {
            await refreshEntitlements()
            await loadProduct()
        }
    }

    func loadProduct() async {
        isLoading = true
        defer { isLoading = false }
        do {
            product = try await Product.products(for: [Self.productID]).first
            lastError = product == nil ? "Produkt chwilowo niedostępny." : nil
        } catch {
            lastError = "Nie udało się pobrać oferty. Spróbuj ponownie później."
        }
    }

    var purchaseButtonTitle: String {
        if isLoading { return L10n.name("Chwilka...") }
        if let product { return "\(L10n.name("Kup Premium")) — \(product.displayPrice)" }
        return L10n.name("Oferta niedostępna — dotknij, aby ponowić")
    }

    func buyOrRetry() async {
        if product == nil { await loadProduct() } else { await purchase() }
    }

    func purchase() async {
        guard let product else {
            lastError = "Produkt chwilowo niedostępny."
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    UserDefaults.standard.set(true, forKey: purchasedKey)
                    await refreshEntitlements()
                    HapticManager.notification(true)
                    SoundManager.shared.playMagic()
                } else {
                    lastError = "Nie udało się zweryfikować zakupu."
                }
            case .userCancelled:
                break
            case .pending:
                lastError = "Zakup czeka na zatwierdzenie."
            @unknown default:
                break
            }
        } catch {
            lastError = "Zakup nie doszedł do skutku. Spróbuj ponownie."
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPurchased { lastError = "Nie znaleziono aktywnego zakupu na tym koncie." }
        } catch {
            lastError = "Przywracanie zakupów nie powiodło się."
        }
    }

    func refreshEntitlements() async {
        var purchased = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.revocationDate == nil,
               transaction.productID == Self.productID {
                purchased = true
            }
        }
        if purchased {
            UserDefaults.standard.set(true, forKey: purchasedKey)
        } else if case .verified(let latest)? = await Transaction.latest(for: Self.productID),
                  latest.revocationDate != nil {
            UserDefaults.standard.set(false, forKey: purchasedKey)
        }
        refreshAccess()
        isReady = true
    }

    func canAddCustomTask(currentCount: Int) -> Bool {
        isPremium || currentCount < Self.freeCustomTaskLimit
    }
}

// MARK: - Ekran Premium

struct PremiumPaywallView: View {
    @ObservedObject private var store = PremiumStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    benefitsList
                    if store.isPurchased {
                        Label("Premium aktywne", systemImage: "checkmark.seal.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                            .padding(.top, 8)
                    } else {
                        purchaseSection
                    }
                }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
            }
            .background(KenneyBackground(accent: .orange))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3).foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Zamknij")
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("👑").font(.system(size: 44))
            Text("FocusMaster Premium").font(.title2.weight(.heavy))
            Text("Kup raz, korzystaj bez limitu — na zawsze.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
    }

    private var benefitsList: some View {
        VStack(spacing: 10) {
            benefit("infinity", "Bez limitu własnych zadań", "Dodawaj tyle questów, ile potrzebujesz")
            benefit("paintpalette.fill", "Wszystkie motywy i fonty", "Także tryb fantasy i pozostałe kolory")
            benefit("chart.line.uptrend.xyaxis", "Pełne statystyki", "Cała historia, wzorce i najlepsze godziny")
            benefit("icloud.fill", "Kopia w iCloud", "Postęp bezpieczny na wszystkich urządzeniach")
        }
    }

    private func benefit(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.subheadline.weight(.bold))
                .foregroundStyle(.orange).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.name(title)).font(.subheadline.weight(.semibold))
                Text(L10n.name(subtitle)).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.orange.opacity(0.08)))
    }

    private var purchaseSection: some View {
        VStack(spacing: 10) {
            if store.isTrialing {
                Text(L10n.isEnglish ? "Trial: \(store.trialDaysLeft) days left" : "Trial: pozostało \(store.trialDaysLeft) dni")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
                Text("Po zakończeniu triala dalsze korzystanie z aplikacji wymaga zakupu Premium.")
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task { await store.buyOrRetry() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                    Text(store.purchaseButtonTitle)
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .fill(Color.orange))
            }
            .buttonStyle(PressableStyle())
            .disabled(store.isLoading)

            Text(store.product.map { L10n.isEnglish ? "One-time payment \($0.displayPrice). No renewal." : "Jednorazowa płatność \($0.displayPrice). Bez odnawiania." } ?? L10n.name("Jednorazowa płatność, bez odnawiania."))
                .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)

            Button("Przywróć zakup") { Task { await store.restore() } }
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)

            PremiumLegalLinks()

            if let error = store.lastError {
                Text(L10n.name(error)).font(.caption2).foregroundStyle(.red).multilineTextAlignment(.center)
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Linki prawne

struct PremiumLegalLinks: View {
    var body: some View {
        HStack(spacing: 14) {
            Link("Regulamin", destination: URL(string: "https://jarekzurawski.pl/focusmaster-terms.html")!)
            Link("Polityka prywatności", destination: URL(string: "https://jarekzurawski.pl/focusmaster-privacy.html")!)
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.secondary)
    }
}

// MARK: - Karta zachęty

struct PremiumUpsellCard: View {
    var title: String
    var message: String
    var accent: Color = .orange
    var action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill").foregroundStyle(accent)
                Text(L10n.name(title)).font(.subheadline.weight(.bold))
                Spacer(minLength: 0)
                Text("Premium")
                    .font(.system(size: 9, weight: .bold)).foregroundStyle(accent)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(accent.opacity(0.15)))
            }
            Text(L10n.name(message)).font(.caption2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: action) {
                Text("Zobacz, co zyskasz").font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(accent.opacity(0.15)))
                    .foregroundStyle(accent)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
            .fill(FocusPalette.surface))
        .overlay(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
            .strokeBorder(accent.opacity(0.3), lineWidth: 1))
    }
}


// MARK: - Blokada po trialu

struct PremiumLockView: View {
    @ObservedObject private var store = PremiumStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 8) {
                        Text("👑").font(.system(size: 52))
                        Text("Twój trial się skończył")
                            .font(.title2.weight(.heavy))
                            .multilineTextAlignment(.center)
                        Text("Kup Premium, aby dalej korzystać z FocusMaster. Jednorazowa płatność, bez odnawiania.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    VStack(spacing: 10) {
                        benefit("infinity", "Bez limitu własnych zadań")
                        benefit("paintpalette.fill", "Wszystkie motywy i fonty")
                        benefit("chart.line.uptrend.xyaxis", "Pełne statystyki i historia")
                        benefit("icloud.fill", "Kopia w iCloud")
                        benefit("backpack.fill", "Wszystkie sloty ekwipunku i pokoje")
                    }

                    VStack(spacing: 10) {
                        Button {
                            Task { await store.buyOrRetry() }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "crown.fill")
                                Text(store.purchaseButtonTitle)
                                    .font(.headline)
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                                .fill(Color.orange))
                        }
                        .buttonStyle(PressableStyle())
                        .disabled(store.isLoading)

                        Button("Przywróć zakup") { Task { await store.restore() } }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        PremiumLegalLinks()

                        if let error = store.lastError {
                            Text(L10n.name(error))
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(KenneyBackground(accent: .orange))
            .interactiveDismissDisabled()
        }
    }

    private func benefit(_ icon: String, _ title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .frame(width: 24)
            Text(L10n.name(title)).font(.subheadline.weight(.semibold))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.orange.opacity(0.08)))
    }
}
