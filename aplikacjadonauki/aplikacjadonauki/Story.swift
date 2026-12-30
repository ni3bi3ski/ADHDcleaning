import SwiftUI
import Combine

// MARK: - Rozdział fabuły
struct StoryChapter: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let paragraphs: [String]
    let requirement: String
    let xpReward: Int

    /// Czy rozdział jest odblokowany na podstawie poziomu i ukończonych zadań w kategoriach.
    func isUnlocked(level: Int, completions: (TaskCategory) -> Int) -> Bool {
        switch id {
        case 1: return true
        case 2: return level >= 2
        case 3: return completions(.kitchen) >= 5
        case 4: return completions(.bathroom) >= 5
        case 5: return level >= 5
        case 6: return completions(.living) + completions(.bedroom) >= 12
        case 7: return level >= 30
        default: return false
        }
    }
}

enum StoryArc {
    static let title = "Dom pod Siedmioma Kurzami"

    static let chapters: [StoryChapter] = [
        StoryChapter(
            id: 1,
            title: "Kurz, który patrzy",
            subtitle: "Prolog",
            paragraphs: [
                "Dom był czysty, kiedy się wprowadziłeś. Potem coś zaczęło odkładać się na parapetach grubszą warstwą niż zwykle.",
                "Nie był to zwykły kurz. Układał się w kształty: najpierw w palce, potem w dłoń, wreszcie w twarz, która zawsze patrzyła w tę samą stronę — na drzwi.",
                "Nazwano to Siedmioma Kurzami. Każdy z nich osiadł w innym kącie domu i każdego dnia odrastał, choćbyś wytarł wszystko do czysta.",
                "Ktoś musiał w końcu odpowiedzieć. Okazało się, że tym kimś jesteś ty."
            ],
            requirement: "Zawsze dostępny",
            xpReward: 10
        ),
        StoryChapter(
            id: 2,
            title: "Pierwszy oddech",
            subtitle: "Rozdział I",
            paragraphs: [
                "Pierwsze sprzątanie nie zmieniło domu. Zmieniło ciebie — zauważyłeś, że kurz cofa się o krok, gdy tylko odhaczysz zadanie.",
                "To nie była magia domu. To była magia nawyku. Każdy mały ruch odbierał Kurzowi kawałek podłogi.",
                "Wtedy po raz pierwszy usłyszałeś jego głos. Nie groźbę — raczej zdziwienie. Nikt wcześniej nie próbował tak wytrwale."
            ],
            requirement: "Osiągnij poziom 2",
            xpReward: 20
        ),
        StoryChapter(
            id: 3,
            title: "Kuchnia, która pamięta",
            subtitle: "Rozdział II",
            paragraphs: [
                "W Kuchni kurz pachniał spalonym cukrem i czymś starszym. Znalazłeś tam ślady po kimś, kto sprzątał tu przed tobą — i przestał.",
                "Na odwrocie szafki ktoś wydrapał słowa: „nie odkładaj tego na jutro”. To nie była rada. To było ostrzeżenie.",
                "Zmywanie naczyń stało się rytuałem. Za każdym razem, gdy odłożyłeś ostatni talerz, Kurz tracił imię. Jedno z siedmiu."
            ],
            requirement: "Ukończ 5 zadań w Kuchni",
            xpReward: 30
        ),
        StoryChapter(
            id: 4,
            title: "Lustro i para",
            subtitle: "Rozdział III",
            paragraphs: [
                "Łazienka była miejscem, gdzie kurz bał się wody. Para na lustrze pisała zdania, których nie wypowiadałeś na głos.",
                "„Jutro” — pisała para. „Później” — odpowiadał kurz. Ty starłeś jedno i drugie jednym ruchem szmatki.",
                "Po raz pierwszy zobaczyłeś, że ten spór nie toczy się w domu. Toczy się w tobie. Dom tylko go pokazuje."
            ],
            requirement: "Ukończ 5 zadań w Łazience",
            xpReward: 40
        ),
        StoryChapter(
            id: 5,
            title: "Ten, który nie sprząta",
            subtitle: "Rozdział IV",
            paragraphs: [
                "Na piątym poziomie Kurz przestał się chować. Stanął w progu salonu i przybrał kształt człowieka, który nigdy nie miał czasu.",
                "— Zostaw mnie — powiedział. — Jestem wygodny. Jestem znajomy. Jestem twoim odpoczynkiem.",
                "— Jesteś odkładaniem — odpowiedziałeś. — A ja mam już dość odkładania.",
                "Nie walczyliście. Po prostu zacząłeś sprzątać, a on nie potrafił tego powstrzymać."
            ],
            requirement: "Osiągnij poziom 5",
            xpReward: 50
        ),
        StoryChapter(
            id: 6,
            title: "Dom oddycha",
            subtitle: "Rozdział V",
            paragraphs: [
                "Salon i sypialnia oddały kurzowi najwięcej. Zaległy tam rzeczy, których nie ruszałeś latami: papiery, ubrania, wspomnienia.",
                "Gdy odgruzowałeś pierwszy kąt, poczułeś coś, czego nie dało się zmierzyć w XP. Dom dosłownie odetchnął.",
                "Kurz cofnął się do jednego pokoju. Nie zniknął — ale przestał być wszędzie."
            ],
            requirement: "Ukończ 12 zadań w Salonie i Sypialni",
            xpReward: 60
        ),
        StoryChapter(
            id: 7,
            title: "Mistrz Czystości",
            subtitle: "Epilog",
            paragraphs: [
                "Ostatni Kurz nie zniknął. Usiadł na parapecie i patrzył, jak wracasz do domu z zakupami.",
                "— Wrócę — powiedział. — Zawsze wracam.",
                "— Wiem — odparłeś. — Ale ja też.",
                "Dom pod Siedmioma Kurzami nie stał się domem bez kurzu. Stał się domem, w którym kurz nie ma ostatniego słowa."
            ],
            requirement: "Osiągnij poziom MAX",
            xpReward: 100
        )
    ]
}

// MARK: - Postęp lektury i nagrody
@MainActor
final class StoryStore: ObservableObject {
    static let shared = StoryStore()
    private let readKey = "story.read.v1"

    @Published private(set) var readChapters: Set<Int> = []

    init() {
        let raw = UserDefaults.standard.array(forKey: readKey) as? [Int] ?? []
        readChapters = Set(raw)
    }

    func markRead(_ chapter: StoryChapter) {
        guard !readChapters.contains(chapter.id) else { return }
        readChapters.insert(chapter.id)
        UserDefaults.standard.set(Array(readChapters), forKey: readKey)
    }

    var readCount: Int { readChapters.count }
}

// MARK: - Widok kroniki
struct StoryView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var store = StoryStore.shared
    @ObservedObject private var progress = RPGProgress.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    ForEach(StoryArc.chapters) { chapter in
                        chapterCard(chapter)
                    }
                    Text("Kolejne rozdziały odblokowują się wraz z postępem. Wróć tu po każdym awansie.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(FocusPalette.canvas)
            .navigationTitle("Kronika")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text(L10n.name(StoryArc.title))
                .font(FocusType.display)
                .foregroundStyle(FocusPalette.text)
                .multilineTextAlignment(.center)
            Text("Przeczytane rozdziały: \(store.readCount) z \(StoryArc.chapters.count)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    private func chapterCard(_ chapter: StoryChapter) -> some View {
        let unlocked = chapter.isUnlocked(level: vm.level) { progress.count(for: $0) }
        let read = store.readChapters.contains(chapter.id)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: unlocked ? (read ? "book.closed.fill" : "book.fill") : "lock.fill")
                    .foregroundStyle(unlocked ? FocusPalette.gold : Color.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(chapter.subtitle.uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(L10n.name(chapter.title))
                        .font(FocusType.section)
                        .foregroundStyle(FocusPalette.text)
                }
                Spacer()
            }

            if unlocked {
                ForEach(Array(chapter.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(.subheadline)
                        .foregroundStyle(FocusPalette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !read {
                    Button {
                        saveChapter(chapter)
                    } label: {
                        Label("Zapisz w kronice (+\(chapter.xpReward) XP)", systemImage: "checkmark.seal")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(FocusPrimaryButtonStyle())
                } else {
                    Label("Zapisane w kronice", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            } else {
                Text(chapter.requirement)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(FocusSpace.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .fill(FocusPalette.surface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                .strokeBorder(FocusPalette.border, lineWidth: 1)
        }
        .opacity(unlocked ? 1 : 0.7)
    }

    private func saveChapter(_ chapter: StoryChapter) {
        HapticManager.impact(.light)
        store.markRead(chapter)
        vm.experience += chapter.xpReward
        vm.saveToCloud()
        GameStore.shared.showToast("📖 \(L10n.name(chapter.title)) — zapisane")
    }
}

// MARK: - Wejście do fabuły z ekranu głównego
struct StoryEntryCard: View {
    @ObservedObject var vm: AppViewModel
    var plain = false
    @ObservedObject private var store = StoryStore.shared
    @ObservedObject private var progress = RPGProgress.shared
    @State private var showStory = false

    private var nextChapter: StoryChapter? {
        StoryArc.chapters.first { chapter in
            chapter.isUnlocked(level: vm.level) { progress.count(for: $0) }
                && !store.readChapters.contains(chapter.id)
        }
    }

    private var lockedNext: StoryChapter? {
        guard nextChapter == nil else { return nil }
        return StoryArc.chapters.first { chapter in
            !chapter.isUnlocked(level: vm.level) { progress.count(for: $0) }
        }
    }

    private var chapterTitle: String {
        if let chapter = nextChapter { return chapter.title }
        if lockedNext != nil { return "Następny rozdział zamknięty" }
        return "Wszystkie rozdziały przeczytane"
    }

    private var chapterSubtitle: String {
        if nextChapter != nil {
            return "Nowy rozdział czeka · \(store.readCount)/\(StoryArc.chapters.count)"
        }
        if let locked = lockedNext { return locked.requirement }
        return "Dom jest czysty. Kurz wróci."
    }

    private var plainBody: some View {
        Button {
            HapticManager.impact(.light)
            showStory = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "book.fill")
                    .font(.title3)
                    .foregroundStyle(Dopamine.lemon)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text("KRONIKA DOMU")
                        .font(FocusType.metaStrong)
                        .tracking(1.4)
                        .foregroundStyle(Color.white.opacity(0.85))
                    Text(chapterTitle)
                        .font(FocusType.bodyStrong)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(chapterSubtitle)
                        .font(FocusType.meta)
                        .foregroundStyle(nextChapter != nil ? Dopamine.lemon : Color.white.opacity(0.85))
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            .shadow(color: Color.black.opacity(0.45), radius: 3, x: 0, y: 1)
            .frame(maxWidth: .infinity, minHeight: FocusSpace.touch, alignment: .leading)
            .padding(.top, FocusSpace.s)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color.white.opacity(0.25))
                    .frame(height: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Kronika domu: \(chapterTitle)")
        .sheet(isPresented: $showStory) { StoryView(vm: vm) }
    }

    var body: some View {
        if plain { plainBody } else { cardBody }
    }

    private var cardBody: some View {
        Button {
            HapticManager.impact(.light)
            showStory = true
        } label: {
            HStack(spacing: FocusSpace.m) {
                ZStack {
                    Circle()
                        .fill(FocusPalette.gold.opacity(0.18))
                        .frame(width: 46, height: 46)
                    Image(systemName: "book.fill")
                        .font(.title3)
                        .foregroundStyle(FocusPalette.gold)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("KRONIKA DOMU")
                        .font(FocusType.meta)
                        .tracking(1.4)
                        .foregroundStyle(.secondary)

                    if let chapter = nextChapter {
                        Text(L10n.name(chapter.title))
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                            .lineLimit(1)
                        Text("Nowy rozdział czeka · \(store.readCount)/\(StoryArc.chapters.count)")
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.gold)
                    } else if let locked = lockedNext {
                        Text("Następny rozdział zamknięty")
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                        Text(locked.requirement)
                            .font(FocusType.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text("Wszystkie rozdziały przeczytane")
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                        Text("Dom jest czysty. Kurz wróci.")
                            .font(FocusType.meta)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(FocusSpace.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .fill(FocusPalette.surface)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.card, style: .continuous)
                    .strokeBorder(FocusPalette.gold.opacity(0.35), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showStory) { StoryView(vm: vm) }
    }
}
