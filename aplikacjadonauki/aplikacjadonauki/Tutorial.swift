import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: - Samouczek z maskotką
struct TutorialStep: Identifiable {
    let id = UUID()
    let title: String
    let text: String
}

struct TutorialOverlay: View {
    var onFinish: () -> Void
    var onSkip: () -> Void
    @State private var index = 0

    private let steps: [TutorialStep] = [
        TutorialStep(title: "Cześć, jestem Miotek! 🧹",
                     text: "Zamienimy sprzątanie i ogarnianie życia w grę. Każde zrobione zadanie to punkty, złoto i rozwój Twojej postaci."),
        TutorialStep(title: "Questy to Twoje zadania",
                     text: "W zakładce Questy odhaczasz zadania. Im trudniejsze, tym rzadsze: Zwykłe, Rzadkie albo Epickie. Więcej XP i złota! Przyciskiem + u góry dodasz własne zadanie."),
        TutorialStep(title: "Pasek na górze",
                     text: "Widzisz tam poziom, życie ❤️ i XP. Pomijanie zadań odbiera HP, a robienie ich daje XP i złoto 🪙. Awans to nowy poziom i skrzynia."),
        TutorialStep(title: "Twój bohater ⚔️",
                     text: "Rasa i klasa, które wybrałeś na starcie, dają bonusy i decydują o dziennych misjach. Klasę zmienisz w zakładce Statystyki, a tam też rozdasz punkty za awans."),
        TutorialStep(title: "Misje bohatera 📜",
                     text: "Na ekranie głównym czekają dwie dzienne misje dopasowane do Twojej klasy i rasy. Zrób obie, a dostaniesz drewnianą skrzynię."),
        TutorialStep(title: "Pomodoro i małe kroki ⏱️",
                     text: "W karcie Narzędzia włączysz Pomodoro (25/5, 50/10 albo 15/3). Sesja daje XP i złoto, a do tego rani bossa. Duże zadanie podzielisz na 4-7 małych kroków, które staną się osobnymi questami."),
        TutorialStep(title: "Przypomnienia 🔔",
                     text: "Do każdego questa ustawisz własne przypomnienie. Są też ogólne, np. o nagrodzie dnia i ochronie serii. Znajdziesz je w Narzędziach."),
        TutorialStep(title: "Ekwipunek 🎒",
                     text: "Z questów, skrzyń, bossa, Pomodoro i misji wypadają przedmioty. Załóż broń, pancerz i amulet, a rzadsze dają większe bonusy. Nadmiar sprzedasz za złoto. Ekwipunek jest w Narzędziach."),
        TutorialStep(title: "Statystyki w czasie 📈",
                     text: "W zakładce Statystyki zobaczysz wykresy XP i ukończonych questów z ostatnich 7, 14 albo 30 dni. Dobrze widać, kiedy idzie Ci najlepiej."),
        TutorialStep(title: "Awatar i sklep",
                     text: "Wydawaj złoto na ubrania, fryzury i pety. Twoja postać cieszy się, gdy kończysz questa, a smuci, gdy HP spada."),
        TutorialStep(title: "Nagrody i skrzynie",
                     text: "Codziennie czeka nagroda, a skrzynie dają losowy łup: złoto, XP, eliksiry, a nawet nowe ubrania."),
        TutorialStep(title: "Do dzieła!",
                     text: "Zacznij od jednego małego questa. Na start dostajesz w prezencie drewnianą skrzynię 🎁"),
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()

            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    Button("Pomiń") { onSkip() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)

                Spacer()

                PixelMascotView(size: 128)

                VStack(alignment: .leading, spacing: 12) {
                    Text(steps[index].title)
                        .font(.title3.weight(.heavy))
                    Text(steps[index].text)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        ForEach(0..<steps.count, id: \.self) { i in
                            Capsule()
                                .fill(i == index ? Color.accentColor : Color.gray.opacity(0.3))
                                .frame(width: i == index ? 22 : 8, height: 8)
                        }
                    }

                    HStack {
                        if index > 0 {
                            Button("Wstecz") { index -= 1 }
                                .font(.subheadline.weight(.semibold))
                        }
                        Spacer()
                        Button {
                            if index < steps.count - 1 {
                                GameAudio.shared.play(.tap)
                                index += 1
                            } else {
                                onFinish()
                            }
                        } label: {
                            Text(index < steps.count - 1 ? "Dalej" : "Zaczynam!")
                                .font(.subheadline.weight(.heavy))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 26)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.accentColor))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(20)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color(.systemBackground))
                        Image("fantasyPanel")
                            .resizable(capInsets: KenneyTheme.frameCap, resizingMode: .stretch)
                            .opacity(0.45)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(KenneyTheme.gold.opacity(0.28), lineWidth: 1)
                )
                .padding(.horizontal, 20)
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))

                Spacer().frame(height: 36)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: index)
    }
}
