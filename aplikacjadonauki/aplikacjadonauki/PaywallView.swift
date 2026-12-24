import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var purchases = PurchaseManager.shared
    @State private var trial = TrialManager.shared

    @State private var isWorking = false
    @State private var showRestoreInfo = false
    @State private var showError = false

    var body: some View {
        ZStack {
            KenneyBackground(accent: .purple)

            ScrollView {
                VStack(spacing: 18) {
                    header
                    pricePanel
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
            if purchases.fullUnlockProduct == nil {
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
                 : "Odblokuj wszystko na zawsze — także przedmioty powyżej 149 złota")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var pricePanel: some View {
        KenneyPanel(accent: .purple) {
            VStack(spacing: 8) {
                if let product = purchases.fullUnlockProduct {
                    Text(product.displayPrice)
                        .font(.system(size: 40, weight: .black, design: .rounded))
                    Text("jednorazowo, bez subskrypcji")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                } else if purchases.isLoading {
                    ProgressView()
                        .padding(.vertical, 12)
                } else {
                    Text("9,99 zł")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                    Text("cena może się różnić w Twoim regionie")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 6) {
                    KenneyStatusBadge(text: "BEZ SUBSKRYPCJI", color: .green)
                    KenneyStatusBadge(text: "NA ZAWSZE", color: .blue)
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var benefitsPanel: some View {
        KenneyPanel(accent: .orange) {
            VStack(alignment: .leading, spacing: 14) {
                KenneySectionHeader(title: "Co odblokujesz", icon: "sparkles", accent: .orange)
                benefitRow(icon: "bag.fill", title: "Większy Ekwipunek",
                           detail: "Plecak bez limitu i ulepszanie przedmiotów do +5")
                benefitRow(icon: "cart.fill", title: "Pełny Sklep",
                           detail: "Wszystko powyżej 149 złota kupisz bez blokady PREMIUM")
                benefitRow(icon: "shield.lefthalf.filled", title: "Misje bohatera",
                           detail: "Cała zakładka: questy, klasy, rasy i skrzynie")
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
            if purchases.isFullUnlocked {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color.green)
                    Text("Pełna wersja jest odblokowana")
                        .font(.subheadline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.green.opacity(0.14), in: Capsule())
            } else {
                KenneyPrimaryButton(
                    title: isWorking ? "Chwilkę…" : "Odblokuj wszystko za \(priceText)",
                    icon: "lock.open.fill",
                    color: .green
                ) {
                    Task { await buy() }
                }
                .disabled(isWorking || purchases.isLoading)
            }

            Button {
                Task { await restore() }
            } label: {
                Text("Przywróć zakupy")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .disabled(isWorking)

            Button("Nie teraz") { dismiss() }
                .font(.footnote)
                .foregroundStyle(.tertiary)

            HStack(spacing: 10) {
                Link("Regulamin", destination: URL(string: "https://jarekzurawski.pl/focusmaster-terms.html")!)
                Text("·").foregroundStyle(.secondary)
                Link("Prywatność", destination: URL(string: "https://jarekzurawski.pl/focusmaster-privacy.html")!)
            }
            .font(.caption)
        }
    }

    private var footer: some View {
        Text("Płatność jednorazowa. Po zakupie funkcje pozostają odblokowane na zawsze, także po zmianie urządzenia.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
    }

    private var priceText: String {
        purchases.fullUnlockProduct?.displayPrice ?? "9,99 zł"
    }

    private func buy() async {
        isWorking = true
        defer { isWorking = false }
        let success = await purchases.purchaseFullUnlock()
        if success {
            dismiss()
        } else if purchases.lastError != nil {
            showError = true
        }
    }

    private func restore() async {
        isWorking = true
        defer { isWorking = false }
        await purchases.restorePurchases()
        showRestoreInfo = true
    }
}
