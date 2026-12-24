import Charts
import Combine
import SwiftUI
import UserNotifications

// MARK: Podział dużego questa na kroki
enum OneShotTasks {
    private static let key = "oneshot.ids"

    static func register(_ ids: [UUID]) {
        var all = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        for id in ids { all.insert(id.uuidString) }
        UserDefaults.standard.set(Array(all), forKey: key)
    }

    static func scheduleCleanup(vm: AppViewModel) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            cleanup(vm: vm)
        }
    }

    @MainActor
    static func cleanup(vm: AppViewModel) {
        var ids = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        guard !ids.isEmpty else { return }
        let existing = Set(vm.tasks.map { $0.id.uuidString })
        ids = ids.intersection(existing)
        let finished = vm.tasks.filter { ids.contains($0.id.uuidString) && $0.isDone }.map { $0.id.uuidString }
        if !finished.isEmpty {
            vm.tasks.removeAll { finished.contains($0.id.uuidString) }
            ids.subtract(finished)
            vm.saveToCloud()
        }
        UserDefaults.standard.set(Array(ids), forKey: key)
    }
}

enum QuestBreakdown {
    static func detectCategory(_ title: String) -> TaskCategory {
        let t = title.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { t.contains($0) } }
        if has(["kuchn", "naczy", "zmywar", "lodówk", "gotow", "obiad"]) { return .kitchen }
        if has(["łazien", "toalet", "prysznic", "wann", "umywal"]) { return .bathroom }
        if has(["sypial", "łóżk", "pościel"]) { return .bedroom }
        if has(["salon", "pokój", "pokoj", "kanap"]) { return .living }
        if has(["ćwicz", "trening", "bieg", "spacer", "siłown"]) { return .fitness }
        if has(["rachun", "budżet", "faktur", "podatk", "przelew"]) { return .finance }
        if has(["mail", "projekt", "praca", "nauk", "raport", "prezentac", "egzamin"]) { return .work }
        if has(["lekarz", "leki", "dentyst", "zdrow"]) { return .health }
        return .general
    }

    static func steps(title: String, category: TaskCategory) -> [String] {
        let t = title.lowercased()
        if t.contains("pran") || t.contains("ubran") {
            return ["Zbierz brudne ubrania", "Posortuj jasne i ciemne", "Nastaw pranie", "Rozwieś lub wrzuć do suszarki",
                    "Poskładaj czyste ubrania", "Odłóż ubrania na miejsce"]
        }
        if t.contains("zakup") || t.contains("sklep") {
            return ["Sprawdź, czego brakuje", "Napisz listę zakupów", "Weź torbę i portfel", "Zrób zakupy", "Rozpakuj zakupy"]
        }
        switch category {
        case .kitchen:
            return ["Zbierz brudne naczynia w jedno miejsce", "Załaduj zmywarkę lub nalej wodę do zlewu", "Umyj lub odstaw naczynia",
                    "Wytrzyj blaty i stół", "Przetrzyj kuchenkę i zlew", "Wynieś śmieci", "Zamieć lub przetrzyj podłogę"]
        case .bathroom:
            return ["Spryskaj toaletę i umywalkę środkiem", "Wyszoruj toaletę", "Przetrzyj umywalkę i baterię", "Wyczyść lustro",
                    "Wyszoruj prysznic lub wannę", "Wymień ręczniki", "Umyj podłogę"]
        case .bedroom:
            return ["Zbierz brudne ubrania z podłogi", "Wyrównaj lub wymień pościel", "Zetrzyj kurz z szafek",
                    "Odłóż rzeczy na swoje miejsca", "Odkurz podłogę"]
        case .living:
            return ["Zbierz kubki, talerze i śmieci", "Odłóż rzeczy na swoje miejsca", "Zetrzyj kurz z mebli",
                    "Poukładaj poduszki i koce", "Odkurz podłogę"]
        case .fitness:
            return ["Przygotuj ubranie i wodę", "Rozgrzewka przez 3 minuty", "Główna część: 10 minut", "Rozciąganie", "Wypij wodę i odhacz"]
        case .finance:
            return ["Zbierz dokumenty lub dane do logowania", "Sprawdź kwotę i termin", "Zrób przelew lub zapisz wydatek",
                    "Zapisz potwierdzenie", "Odłóż dokumenty na miejsce"]
        case .work, .focus:
            return ["Otwórz materiały i zapisz cel", "Wypisz 3 małe kroki", "Pracuj 10 minut bez rozpraszaczy", "Zrób przerwę 5 minut",
                    "Dokończ najważniejszą część", "Zapisz, co zostało na później"]
        case .health:
            return ["Przygotuj to, czego potrzebujesz (leki, dokumenty, telefon)", "Zrób pierwszy krok", "Zapisz wynik lub termin",
                    "Odhacz i nagródź się czymś małym"]
        case .selfcare:
            return ["Przygotuj rzeczy do relaksu", "Wyłącz powiadomienia na 20 minut", "Zrób coś, co sprawia Ci przyjemność",
                    "Zapisz, jak się czujesz"]
        case .social:
            return ["Zdecyduj, do kogo napisać lub zadzwonić", "Napisz pierwszą wiadomość", "Ustal termin lub odpowiedź", "Zapisz w kalendarzu"]
        case .general, .custom:
            return ["Przygotuj wszystko, czego potrzebujesz", "Zrób pierwszy najmniejszy krok (2 minuty)", "Pracuj nad tym 10 minut",
                    "Zrób krótką przerwę", "Dokończ główną część", "Odłóż rzeczy i odhacz zadanie"]
        }
    }

    static func label(_ c: TaskCategory) -> String {
        switch c {
        case .kitchen:  return "Kuchnia"
        case .bathroom: return "Łazienka"
        case .living:   return "Salon"
        case .bedroom:  return "Sypialnia"
        case .general:  return "Ogólne"
        case .health:   return "Zdrowie"
        case .fitness:  return "Fitness"
        case .focus:    return "Fokus"
        case .finance:  return "Finanse"
        case .social:   return "Społeczne"
        case .selfcare: return "Dbanie o siebie"
        case .work:     return "Praca/Nauka"
        case .custom:   return "Własne"
        }
    }
}

struct QuestBreakdownView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    struct StepItem: Identifiable {
        let id = UUID()
        var text: String
    }

    @State private var title = ""
    @State private var category: TaskCategory = .general
    @State private var difficulty: TaskDifficulty = .easy
    @State private var frequency: TaskFrequency = .weekly
    @State private var items: [StepItem] = []

    private let categories: [TaskCategory] = [.kitchen, .bathroom, .living, .bedroom, .general, .health,
                                              .fitness, .focus, .finance, .social, .selfcare, .work]

    private var cleanTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var validSteps: [String] {
        items.map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Duży quest") {
                    TextField("np. Posprzątaj kuchnię", text: $title)
                    Button {
                        category = QuestBreakdown.detectCategory(cleanTitle)
                        items = QuestBreakdown.steps(title: cleanTitle, category: category).map { StepItem(text: $0) }
                    } label: {
                        Label("Podziel na kroki", systemImage: "wand.and.stars")
                    }
                    .disabled(cleanTitle.isEmpty)
                }

                if !items.isEmpty {
                    Section {
                        ForEach($items) { $item in
                            TextField("Krok", text: $item.text)
                        }
                        .onDelete { items.remove(atOffsets: $0) }
                        .onMove { items.move(fromOffsets: $0, toOffset: $1) }
                        Button {
                            items.append(StepItem(text: ""))
                        } label: {
                            Label("Dodaj krok", systemImage: "plus.circle")
                        }
                    } header: {
                        Text("Kroki (możesz je zmienić)")
                    } footer: {
                        Text("Każdy krok to osobny mały quest. Po wykonaniu znika z listy.")
                    }

                    Section("Ustawienia kroków") {
                        Picker("Kategoria", selection: $category) {
                            ForEach(categories, id: \.self) { c in
                                Text(QuestBreakdown.label(c)).tag(c)
                            }
                        }
                        Picker("Trudność", selection: $difficulty) {
                            Label("Łatwe", systemImage: "face.smiling").tag(TaskDifficulty.easy)
                            Label("Średnie", systemImage: "flame.fill").tag(TaskDifficulty.medium)
                            Label("Trudne", systemImage: "skull.fill").tag(TaskDifficulty.hard)
                        }
                        .pickerStyle(.segmented)
                        Picker("Częstotliwość", selection: $frequency) {
                            Text("Dzienne").tag(TaskFrequency.daily)
                            Text("Tygodniowe").tag(TaskFrequency.weekly)
                            Text("Miesięczne").tag(TaskFrequency.monthly)
                        }
                        .pickerStyle(.segmented)
                    }

                    Section {
                        let xp = CleaningTask(title: "x", category: category, difficulty: difficulty, frequency: frequency).exp
                        HStack {
                            Text("\(validSteps.count) questów")
                            Spacer()
                            Label("\(xp * validSteps.count) XP razem", systemImage: "bolt.fill").foregroundColor(.blue)
                        }
                    } header: {
                        Text("Nagroda za wszystkie kroki")
                    }
                }
            }
            .navigationTitle("Podziel quest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Dodaj") { create() }
                        .bold()
                        .disabled(cleanTitle.isEmpty || validSteps.isEmpty)
                }
            }
        }
    }

    private func create() {
        let steps = validSteps
        guard !cleanTitle.isEmpty, !steps.isEmpty else { return }
        var created: [CleaningTask] = []
        for (i, step) in steps.enumerated() {
            created.append(CleaningTask(title: "\(cleanTitle) \(i + 1)/\(steps.count): \(step)",
                                        category: category, difficulty: difficulty,
                                        frequency: frequency, isCustom: true))
        }
        vm.tasks.append(contentsOf: created)
        OneShotTasks.register(created.map { $0.id })
        vm.saveToCloud()
        GameStore.shared.showToast("Dodano \(created.count) małych questów")
        dismiss()
    }
}
