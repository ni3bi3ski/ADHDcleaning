import Foundation
import Combine
import SwiftUI
import StoreKit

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
        case "żółty", "yellow":           return .yellow
        case "zielony", "green":          return .green
        case "miętowy", "mint":           return .mint
        case "turkusowy", "teal":         return .teal
        case "indygo", "indigo":          return .indigo
        default:                          return .blue
        }
    }
}

// MARK: - Premium (StoreKit 2)

enum PremiumProduct: String, CaseIterable, Identifiable {
    case monthly  = "pl.focusmaster.premium.monthly1"
    case yearly   = "pl.focusmaster.premium.yearly1"
    case lifetime = "pl.focusmaster.premium.lifetime1"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .monthly:  return "Miesięcznie"
        case .yearly:   return "Rocznie"
        case .lifetime: return "Dożywotnio"
        }
    }

    var subtitle: String {
        switch self {
        case .monthly:  return "Elastycznie, bez zobowiązań"
        case .yearly:   return "2 miesiące gratis"
        case .lifetime: return "Jedna płatność, na zawsze"
        }
    }

    var badge: String? {
        switch self {
        case .yearly:   return "Najpopularniejszy"
        case .lifetime: return "Najlepsza wartość"
        default:        return nil
        }
    }

    var fallbackPrice: String {
        switch self {
        case .monthly:  return "9,99 zł"
        case .yearly:   return "99,99 zł"
        case .lifetime: return "199,99 zł"
        }
    }

    var isSubscription: Bool { self != .lifetime }
}

@MainActor
final class PremiumStore: ObservableObject {
    static let shared = PremiumStore()

    static let freeCustomTaskLimit = 10

    @Published private(set) var isPremium: Bool
    @Published private(set) var products: [Product] = []
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    private var updatesTask: Task<Void, Never>?
    private let cacheKey = "premium.unlocked"

    private init() {
        isPremium = UserDefaults.standard.bool(forKey: cacheKey)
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
            await refreshEntitlements()
            await loadProducts()
        }
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let ids = PremiumProduct.allCases.map(\.rawValue)
            products = try await Product.products(for: ids)
                .sorted { lhs, rhs in
                    let order = PremiumProduct.allCases.map(\.rawValue)
                    return (order.firstIndex(of: lhs.id) ?? 0) < (order.firstIndex(of: rhs.id) ?? 0)
                }
            lastError = products.isEmpty ? "Nie udało się pobrać oferty. Sprawdź połączenie z internetem." : nil
        } catch {
            lastError = "Nie udało się pobrać oferty. Spróbuj ponownie później."
        }
    }

    func product(for kind: PremiumProduct) -> Product? {
        products.first { $0.id == kind.rawValue }
    }

    func priceText(for kind: PremiumProduct) -> String {
        product(for: kind)?.displayPrice ?? kind.fallbackPrice
    }

    func purchase(_ kind: PremiumProduct) async {
        guard let product = product(for: kind) else {
            lastError = "Ten plan jest chwilowo niedostępny."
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
            if !isPremium { lastError = "Nie znaleziono aktywnego zakupu na tym koncie." }
        } catch {
            lastError = "Przywracanie zakupów nie powiodło się."
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.revocationDate == nil,
               PremiumProduct(rawValue: transaction.productID) != nil {
                active = true
            }
        }
        setPremium(active)
    }

    private func setPremium(_ value: Bool) {
        if isPremium != value { isPremium = value }
        UserDefaults.standard.set(value, forKey: cacheKey)
    }

    // MARK: Limity

    func canAddCustomTask(currentCount: Int) -> Bool {
        isPremium || currentCount < Self.freeCustomTaskLimit
    }
}

// MARK: - Ekran Premium

struct PremiumPaywallView: View {
    @ObservedObject private var store = PremiumStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var selected: PremiumProduct = .yearly

    private let benefits: [(String, String, String)] = [
        ("infinity", "Bez limitu własnych zadań", "Dodawaj tyle questów, ile potrzebujesz w swoim domu"),
        ("bell.badge.fill", "Więcej przypomnień", "Kilka godzin przypomnień dla jednego zadania"),
        ("paintpalette.fill", "Wszystkie motywy i fonty", "Także tryb fantasy i pozostałe kolory"),
        ("chart.line.uptrend.xyaxis", "Pełne statystyki", "Cała historia, wzorce i najlepsze godziny"),
        ("icloud.fill", "Kopia w iCloud", "Zadania i postęp bezpieczne na wszystkich urządzeniach"),
        ("sparkles", "Ekskluzywne przedmioty", "Dodatkowe boosty i ozdoby w Sklepie")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    benefitsList
                    plansSection
                    purchaseSection
                    legalSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(KenneyBackground(accent: .orange))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Zamknij")
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("👑")
                .font(.system(size: 44))
            Text("FocusMaster Premium")
                .font(.title2.weight(.heavy))
            Text("Więcej spokoju, mniej scrollowania. Wszystko, co pomaga utrzymać porządek w gorszy dzień.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var benefitsList: some View {
        VStack(spacing: 10) {
            ForEach(benefits, id: \.0) { item in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: item.0)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.orange)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.1)
                            .font(.subheadline.weight(.semibold))
                        Text(item.2)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.orange.opacity(0.08)))
            }
        }
    }

    private var plansSection: some View {
        VStack(spacing: 10) {
            ForEach(PremiumProduct.allCases) { plan in
                planRow(plan)
            }
        }
    }

    private func planRow(_ plan: PremiumProduct) -> some View {
        let isSelected = selected == plan
        return Button {
            withAnimation(.snappy) { selected = plan }
            HapticManager.impact(.light)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.orange : Color.secondary)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(plan.title)
                            .font(.subheadline.weight(.bold))
                        if let badge = plan.badge {
                            Text(badge)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.orange))
                        }
                    }
                    Text(plan.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(store.priceText(for: plan))
                        .font(.subheadline.weight(.heavy))
                    Text(plan.isSubscription ? "za okres" : "raz")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .fill(isSelected ? Color.orange.opacity(0.12) : FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .strokeBorder(isSelected ? Color.orange : Color.clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(plan.title), \(store.priceText(for: plan))")
    }

    private var purchaseSection: some View {
        VStack(spacing: 10) {
            Button {
                Task { await store.purchase(selected) }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                    Text(store.isLoading ? "Chwilka..." : "Kontynuuj")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: KenneyTheme.corner, style: .continuous)
                    .fill(Color.orange))
            }
            .buttonStyle(PressableStyle())
            .disabled(store.isLoading)

            if selected.isSubscription {
                Text("14 dni za darmo, potem \(store.priceText(for: selected)). Anulujesz w każdej chwili w Ustawieniach.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Przywróć zakupy") {
                Task { await store.restore() }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            if let error = store.lastError {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 4)
    }

    private var legalSection: some View {
        VStack(spacing: 6) {
            Text("Subskrypcja odnawia się automatycznie, jeśli nie wyłączysz jej najpóźniej 24 godziny przed końcem okresu. Płatność zostanie pobrana z Twojego konta App Store.")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 14) {
                Link("Regulamin", destination: URL(string: "https://focusmaster.app/terms")!)
                Link("Prywatność", destination: URL(string: "https://focusmaster.app/privacy")!)
            }
            .font(.system(size: 10, weight: .semibold))
        }
        .padding(.top, 4)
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
                Image(systemName: "crown.fill")
                    .foregroundStyle(accent)
                Text(title)
                    .font(.subheadline.weight(.bold))
                Spacer(minLength: 0)
                Text("Premium")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(accent.opacity(0.15)))
            }
            Text(message)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: action) {
                Text("Zobacz, co zyskasz")
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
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
