import SwiftUI
import Combine

// MARK: - Tłumaczenia fabuły
private let storyEN: [String: String] = [
    "Dom pod Siedmioma Kurzami": "The House Under Seven Dusts",
    "Kurz, który patrzy": "The Dust That Watches",
    "Pierwszy oddech": "First Breath",
    "Kuchnia, która pamięta": "The Kitchen That Remembers",
    "Lustro i para": "Mirror and Steam",
    "Ten, który nie sprząta": "The One Who Doesn't Clean",
    "Dom oddycha": "The House Breathes",
    "Mistrz Czystości": "Master of Cleanliness",
    "Prolog": "Prologue",
    "Rozdział I": "Chapter I",
    "Rozdział II": "Chapter II",
    "Rozdział III": "Chapter III",
    "Rozdział IV": "Chapter IV",
    "Rozdział V": "Chapter V",
    "Epilog": "Epilogue",
    "Zawsze dostępny": "Always available",
    "Osiągnij poziom 2": "Reach level 2",
    "Osiągnij poziom 5": "Reach level 5",
    "Osiągnij poziom MAX": "Reach MAX level",
    "Ukończ 5 zadań w Kuchni": "Complete 5 Kitchen tasks",
    "Ukończ 5 zadań w Łazience": "Complete 5 Bathroom tasks",
    "Ukończ 12 zadań w Salonie i Sypialni": "Complete 12 Living Room and Bedroom tasks",
    "Dom był czysty, kiedy się wprowadziłeś. Potem coś zaczęło odkładać się na parapetach grubszą warstwą niż zwykle.": "The house was clean when you moved in. Then something began settling on the windowsills in a layer thicker than usual.",
    "Nie był to zwykły kurz. Układał się w kształty: najpierw w palce, potem w dłoń, wreszcie w twarz, która zawsze patrzyła w tę samą stronę — na drzwi.": "It wasn't ordinary dust. It arranged itself into shapes: first fingers, then a hand, and finally a face that always looked the same way — at the door.",
    "Nazwano to Siedmioma Kurzami. Każdy z nich osiadł w innym kącie domu i każdego dnia odrastał, choćbyś wytarł wszystko do czysta.": "They called it the Seven Dusts. Each settled in a different corner of the house and grew back every day, even if you wiped everything spotless.",
    "Ktoś musiał w końcu odpowiedzieć. Okazało się, że tym kimś jesteś ty.": "Someone had to answer eventually. It turned out that someone was you.",
    "Pierwsze sprzątanie nie zmieniło domu. Zmieniło ciebie — zauważyłeś, że kurz cofa się o krok, gdy tylko odhaczysz zadanie.": "The first cleaning didn't change the house. It changed you — you noticed the dust retreating a step whenever you checked off a task.",
    "To nie była magia domu. To była magia nawyku. Każdy mały ruch odbierał Kurzowi kawałek podłogi.": "It wasn't the magic of the house. It was the magic of habit. Every small move took a piece of floor back from the Dust.",
    "Wtedy po raz pierwszy usłyszałeś jego głos. Nie groźbę — raczej zdziwienie. Nikt wcześniej nie próbował tak wytrwale.": "That was when you first heard its voice. Not a threat — rather surprise. No one had ever tried so persistently.",
    "W Kuchni kurz pachniał spalonym cukrem i czymś starszym. Znalazłeś tam ślady po kimś, kto sprzątał tu przed tobą — i przestał.": "In the Kitchen the dust smelled of burnt sugar and something older. You found traces of someone who had cleaned here before you — and stopped.",
    "Na odwrocie szafki ktoś wydrapał słowa: „nie odkładaj tego na jutro”. To nie była rada. To było ostrzeżenie.": "On the back of a cabinet someone had scratched the words: don't put this off until tomorrow. It wasn't advice. It was a warning.",
    "Zmywanie naczyń stało się rytuałem. Za każdym razem, gdy odłożyłeś ostatni talerz, Kurz tracił imię. Jedno z siedmiu.": "Washing the dishes became a ritual. Each time you put away the last plate, the Dust lost a name. One of seven.",
    "Łazienka była miejscem, gdzie kurz bał się wody. Para na lustrze pisała zdania, których nie wypowiadałeś na głos.": "The bathroom was where dust feared water. Steam on the mirror wrote sentences you never said out loud.",
    "„Jutro” — pisała para. „Później” — odpowiadał kurz. Ty starłeś jedno i drugie jednym ruchem szmatki.": "Tomorrow, wrote the steam. Later, answered the dust. You wiped away both with one stroke of the cloth.",
    "Po raz pierwszy zobaczyłeś, że ten spór nie toczy się w domu. Toczy się w tobie. Dom tylko go pokazuje.": "For the first time you saw that this argument wasn't happening in the house. It was happening in you. The house merely showed it.",
    "Na piątym poziomie Kurz przestał się chować. Stanął w progu salonu i przybrał kształt człowieka, który nigdy nie miał czasu.": "At level five the Dust stopped hiding. It stood in the living room doorway and took the shape of a person who never had time.",
    "— Zostaw mnie — powiedział. — Jestem wygodny. Jestem znajomy. Jestem twoim odpoczynkiem.": "Leave me, it said. I'm comfortable. I'm familiar. I'm your rest.",
    "— Jesteś odkładaniem — odpowiedziałeś. — A ja mam już dość odkładania.": "You're procrastination, you answered. And I've had enough of putting things off.",
    "Nie walczyliście. Po prostu zacząłeś sprzątać, a on nie potrafił tego powstrzymać.": "You didn't fight. You simply started cleaning, and it couldn't stop you.",
    "Salon i sypialnia oddały kurzowi najwięcej. Zaległy tam rzeczy, których nie ruszałeś latami: papiery, ubrania, wspomnienia.": "The living room and bedroom gave the dust the most. Things had piled up that you hadn't touched in years: papers, clothes, memories.",
    "Gdy odgruzowałeś pierwszy kąt, poczułeś coś, czego nie dało się zmierzyć w XP. Dom dosłownie odetchnął.": "When you cleared the first corner, you felt something that couldn't be measured in XP. The house literally breathed.",
    "Kurz cofnął się do jednego pokoju. Nie zniknął — ale przestał być wszędzie.": "The dust retreated to a single room. It didn't vanish — but it stopped being everywhere.",
    "Ostatni Kurz nie zniknął. Usiadł na parapecie i patrzył, jak wracasz do domu z zakupami.": "The last Dust didn't vanish. It sat on the windowsill and watched you come home with groceries.",
    "— Wrócę — powiedział. — Zawsze wracam.": "I'll be back, it said. I always come back.",
    "— Wiem — odparłeś. — Ale ja też.": "I know, you replied. So will I.",
    "Dom pod Siedmioma Kurzami nie stał się domem bez kurzu. Stał się domem, w którym kurz nie ma ostatniego słowa.": "The House Under Seven Dusts didn't become a house without dust. It became a house where dust doesn't get the last word."
]

func st(_ s: String) -> String {
    L10n.isEnglish ? (storyEN[s] ?? s) : s
}

// MARK: - Rozdział fabuły
struct StoryChapter: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let paragraphs: [String]
    let requirement: String
    let xpReward: Int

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
                    Text(L10n.isEnglish ? "More chapters unlock as you progress. Come back after every level up." : "Kolejne rozdziały odblokowują się wraz z postępem. Wróć tu po każdym awansie.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .background(FocusPalette.canvas)
            .navigationTitle(L10n.isEnglish ? "Chronicle" : "Kronika")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.isEnglish ? "Close" : "Zamknij") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text(st(StoryArc.title))
                .font(FocusType.display)
                .foregroundStyle(FocusPalette.text)
                .multilineTextAlignment(.center)
            Text(L10n.isEnglish ? "Chapters read: \(store.readCount) of \(StoryArc.chapters.count)" : "Przeczytane rozdziały: \(store.readCount) z \(StoryArc.chapters.count)")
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
                    Text(st(chapter.subtitle).uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(st(chapter.title))
                        .font(FocusType.section)
                        .foregroundStyle(FocusPalette.text)
                }
                Spacer()
            }

            if unlocked {
                ForEach(Array(chapter.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(st(paragraph))
                        .font(.subheadline)
                        .foregroundStyle(FocusPalette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !read {
                    Button {
                        saveChapter(chapter)
                    } label: {
                        Label(L10n.isEnglish ? "Save to chronicle (+\(chapter.xpReward) XP)" : "Zapisz w kronice (+\(chapter.xpReward) XP)", systemImage: "checkmark.seal")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(FocusPrimaryButtonStyle())
                } else {
                    Label(L10n.isEnglish ? "Saved to chronicle" : "Zapisane w kronice", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            } else {
                Text(st(chapter.requirement))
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
        GameStore.shared.showToast(L10n.isEnglish ? "📖 \(st(chapter.title)) — saved" : "📖 \(st(chapter.title)) — zapisane")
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
        if let chapter = nextChapter { return st(chapter.title) }
        if lockedNext != nil { return L10n.isEnglish ? "Next chapter locked" : "Następny rozdział zamknięty" }
        return L10n.isEnglish ? "All chapters read" : "Wszystkie rozdziały przeczytane"
    }

    private var chapterSubtitle: String {
        if nextChapter != nil {
            return L10n.isEnglish ? "A new chapter awaits · \(store.readCount)/\(StoryArc.chapters.count)" : "Nowy rozdział czeka · \(store.readCount)/\(StoryArc.chapters.count)"
        }
        if let locked = lockedNext { return st(locked.requirement) }
        return L10n.isEnglish ? "The house is clean. The dust will return." : "Dom jest czysty. Kurz wróci."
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
                    Text(L10n.isEnglish ? "HOUSE CHRONICLE" : "KRONIKA DOMU")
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
        .accessibilityLabel("\(L10n.isEnglish ? "House chronicle" : "Kronika domu"): \(chapterTitle)")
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
                    Text(L10n.isEnglish ? "HOUSE CHRONICLE" : "KRONIKA DOMU")
                        .font(FocusType.meta)
                        .tracking(1.4)
                        .foregroundStyle(.secondary)

                    if let chapter = nextChapter {
                        Text(st(chapter.title))
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                            .lineLimit(1)
                        Text(L10n.isEnglish ? "A new chapter awaits · \(store.readCount)/\(StoryArc.chapters.count)" : "Nowy rozdział czeka · \(store.readCount)/\(StoryArc.chapters.count)")
                            .font(FocusType.meta)
                            .foregroundStyle(FocusPalette.gold)
                    } else if let locked = lockedNext {
                        Text(L10n.isEnglish ? "Next chapter locked" : "Następny rozdział zamknięty")
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                        Text(st(locked.requirement))
                            .font(FocusType.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(L10n.isEnglish ? "All chapters read" : "Wszystkie rozdziały przeczytane")
                            .font(FocusType.section)
                            .foregroundStyle(FocusPalette.text)
                        Text(L10n.isEnglish ? "The house is clean. The dust will return." : "Dom jest czysty. Kurz wróci.")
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