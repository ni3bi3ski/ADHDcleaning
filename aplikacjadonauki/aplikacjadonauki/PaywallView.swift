import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var purchases = PurchaseManager.shared
    @State private var trial = TrialManager.shared

    @State private var workingPlan: PurchaseManager.Plan?
    @State private var showRestoreInfo = false
    @State private var showError = false

    var body: some View {
        ZStack {
            KenneyBackground(accent: .purple)

            ScrollView {
                VStack(spacing: 18) {
                    header
                    plans
                    benefitsPanel
                    actionButtons
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            if purchases.products.isEmpty {
                await purchases.loadProducts()
            }
            await purchases.refreshEntitlements()
        }
        .alert("Przywracanie zakupów", isPresented: $showRestoreInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(purchases.lastError ?? "Twoje zakupy zostały przywrócone.")
        }
        .alert("Nie udało się", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(purchases.lastError ?? "Spróbuj ponownie.")
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.purple.opacity(0.18))
                    .frame(width: 84, height: 84)
                Image(systemName: "crown.fill")
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(Color.purple)
            }

            Text("PEŁNA WERSJA")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .tracking(2)

            Text(trial.isTrialActive
                 ? trial.trialStatusText
                 : "Wybierz plan i odblokuj wszystkie funkcje Focus Master")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var plans: some View {
        VStack(spacing: 12) {
            planCard(
                .yearly,
                title: "Roczny",
                detail: "14 dni gratis na start. Odnawiany co rok, oszczędzasz 17%.",
                badge: "NAJLEPSZA CENA",
                highlighted: true
            )
            planCard(
                .monthly,
                title: "Miesięczny",
                detail: "Odnawiany co miesiąc. Anulujesz w każdej chwili.",
                badge: nil,
                highlighted: false
            )
            planCard(
                .lifetime,
                title: "Dożywotni",
                detail: "Jednorazowa płatność, bez odnawiania.",
                badge: "NA ZAWSZE",
                highlighted: false
            )
        }
    }

    private func planCard(
        _ plan: PurchaseManager.Plan,
        title: String,
        detail: String,
        badge: String?,
        highlighted: Bool
    ) -> some View {
        KenneyPanel(accent: highlighted ? .green : .purple) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.headline.weight(.black))
                    Spacer(minLength: 0)
                    if let badge {
                        KenneyStatusBadge(text: badge, color: highlighted ? .green : .purple)
                    }
                }

                Text(price(for: plan))
                    .font(.system(size: 30, weight: .black, design: .rounded))

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                KenneyPrimaryButton(
                    title: workingPlan == plan ? "Chwilkę…" : "Wybierz",
                    icon: "lock.open.fill",
                    color: highlighted ? .green : .blue
                ) {
                    Task { await buy(plan) }
                }
                .disabled(workingPlan != nil || purchases.isLoading)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var benefitsPanel: some View {
        KenneyPanel(accent: .orange) {
            VStack(alignment: .leading, spacing: 14) {
                KenneySectionHeader(title: "Co odblokujesz", icon: "sparkles", accent: .orange)
                benefitRow(icon: "bag.fill", title: "Większy Ekwipunek",
                           detail: "Plecak bez limitu i ulepszanie przedmiotów do +5")
                benefitRow(icon: "cart.fill", title: "Pełny Sklep",
                           detail: "Wszystko powyżej 149 złota bez blokady PREMIUM")
                benefitRow(icon: "shield.lefthalf.filled", title: "Misje bohatera",
                           detail: "Questy, klasy, rasy i skrzynie")
                benefitRow(icon: "bell.badge.fill", title: "Przypomnienia",
                           detail: "Powiadomienia o questach i nawykach")
                benefitRow(icon: "sparkles", title: "Motyw fantasy",
                           detail: "Dodatkowa oprawa wizualna aplikacji")
                benefitRow(icon: "chart.bar.fill", title: "Pełne statystyki",
                           detail: "Wszystkie wykresy i serie bez ograniczeń")
                benefitRow(icon: "infinity", title: "Bez limitu pokoi",
                           detail: "Dodawaj dowolną liczbę pomieszczeń")
            }
        }
    }

    private func benefitRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.orange.opacity(0.16))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.orange)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            if purchases.isPremium {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color.green)
                    Text("Pełna wersja jest odblokowana")
                        .font(.subheadline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.green.opacity(0.14), in: Capsule())
            }

            Button {
                Task { await restore() }
            } label: {
                Text("Przywróć zakupy")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .disabled(workingPlan != nil)

            Button("Nie teraz") { dismiss() }
                .font(.footnote)
                .foregroundStyle(.tertiary)

            HStack(spacing: 10) {
                Link("Regulamin", destination: URL(string: "https://jarekzurawski.pl/focusmaster-terms.html")!)
                Text("·").foregroundStyle(.secondary)
                Link("Prywatność", destination: URL(string: "https://jarekzurawski.pl/focusmaster-privacy.html")!)
                Text("·").foregroundStyle(.secondary)
                Link("EULA", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            }
            .font(.caption)
        }
    }

    private var footer: some View {
        Text("Płatność zostanie pobrana z konta Apple ID przy potwierdzeniu zakupu. Subskrypcja odnawia się automatycznie, chyba że zostanie anulowana najpóźniej 24 godziny przed końcem bieżącego okresu. Zarządzać subskrypcją możesz w Ustawieniach konta po zakupie.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
    }

    private func price(for plan: PurchaseManager.Plan) -> String {
        if let value = purchases.price(for: plan) {
            return value
        }
        switch plan {
        case .monthly: return "9,99 zł"
        case .yearly: return "99,99 zł"
        case .lifetime: return "199,99 zł"
        }
    }

    private func buy(_ plan: PurchaseManager.Plan) async {
        workingPlan = plan
        defer { workingPlan = nil }
        let success = await purchases.purchase(plan)
        if success {
            dismiss()
        } else if purchases.lastError != nil {
            showError = true
        }
    }

    private func restore() async {
        workingPlan = .lifetime
        defer { workingPlan = nil }
        await purchases.restorePurchases()
        showRestoreInfo = true
    }
}
