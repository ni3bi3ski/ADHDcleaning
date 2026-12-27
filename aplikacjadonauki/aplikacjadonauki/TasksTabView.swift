import SwiftUI
import Combine

struct TasksTabView: View {
    @ObservedObject var vm: AppViewModel
    @State private var showAddTask     = false
    @State private var showRandomQuest = false
    @State private var showBreakdown = false
    @State private var selectedFilter: TaskFrequency? = nil
    @State private var badDayActive = BadDay.isActiveToday
    @State private var undoTask: CleaningTask? = nil
    @State private var undoWork: DispatchWorkItem? = nil

    var filteredTasks: [CleaningTask] {
        let base = selectedFilter == nil
            ? vm.tasks
            : vm.tasks.filter { $0.frequency == selectedFilter }
        guard badDayActive else { return base.filter { !$0.isDone } + base.filter { $0.isDone } }
        func rank(_ d: TaskDifficulty) -> Int { d == .easy ? 0 : (d == .medium ? 1 : 2) }
        let daily = base.filter { $0.frequency == .daily }
        return Array(daily.sorted { rank($0.difficulty) < rank($1.difficulty) }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    questsHeader
                    progressHeader
                    nextQuestSection
                    bannersSection
                    badDayBanner
                    seasonSection
                    activeBoostsRow
                    filterSection
                    taskListSection
                }
                .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64)
                .padding(.bottom, 100)
            }
            .background(
                LinearGradient(colors: [Color(red: 0.31, green: 0.50, blue: 0.85),
                                        Color(red: 0.42, green: 0.65, blue: 0.89)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
                    .padding(.top, 140)
            }
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .bottom) { undoBar }
            .sheet(isPresented: $showAddTask) {
                AddTaskView(vm: vm)
            }
            .sheet(isPresented: $showRandomQuest) {
                RandomQuestView(vm: vm)
            }
            .sheet(isPresented: $showBreakdown) {
                QuestBreakdownView(vm: vm)
            }
            .onAppear {
                vm.checkDailyReset()
                badDayActive = BadDay.isActiveToday
            }
            .onChange(of: vm.todayTasksCompleted) { _, n in
                if n > 0 { SeasonalEvents.claimDailyBonus(vm: vm) }
            }
        }
    }

    // MARK: - Pasek akcji: menu ⋯ i dodawanie
    private var questsHeader: some View {
        HStack(spacing: 12) {
            Text("Questy")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            if vm.chaosModeActive {
                Label("Chaos", systemImage: "flame.fill")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(FocusPalette.danger))
            }
            Spacer()
            Menu {
                Button { showRandomQuest = true } label: {
                    Label("Losuj quest", systemImage: "dice")
                }
                Button { showBreakdown = true } label: {
                    Label("Podziel quest", systemImage: "wand.and.stars")
                }
                Divider()
                Button {
                    HapticManager.impact(vm.chaosModeActive ? .soft : .heavy)
                    vm.toggleChaosMode()
                } label: {
                    Label(vm.chaosModeActive ? "Wyłącz Chaos Mode" : "Chaos Mode",
                          systemImage: vm.chaosModeActive ? "xmark.circle" : "bolt.fill")
                }
                if !badDayActive && BadDay.isAvailable {
                    Button {
                        if BadDay.activate() {
                            withAnimation { badDayActive = true }
                            HapticManager.impact(.soft)
                        }
                    } label: {
                        Label("Zły dzień (raz w tygodniu)", systemImage: "bed.double.fill")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Więcej")
            Button {
                showAddTask = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 15, weight: .heavy))
                    Text("Dodaj").font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Dopamine.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(Capsule().fill(Dopamine.lemon))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Dodaj zadanie")
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Zacznij od tego
    @ViewBuilder
    private var nextQuestSection: some View {
        if !badDayActive, selectedFilter == nil,
           let next = vm.tasks.first(where: { !$0.isDone && $0.frequency == .daily && $0.difficulty == .easy })
                    ?? vm.tasks.first(where: { !$0.isDone && $0.frequency == .daily }) {
            VStack(alignment: .leading, spacing: 0) {
                Text("ZACZNIJ OD TEGO")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(Dopamine.lemon)
                    .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
                PlainQuestRow(
                    title: next.title,
                    exp: next.exp,
                    isDone: next.isDone,
                    category: next.category,
                    difficulty: next.difficulty,
                    onToggle: { toggleWithUndo(next) }
                )
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Wydarzenie sezonowe
    @ViewBuilder
    private var seasonSection: some View {
        if let event = SeasonalEvents.current() {
            HStack(spacing: 10) {
                Text(event.emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.name)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Pierwszy quest dnia: +25 złota, +25 XP i szansa na przedmiot · jeszcze \(SeasonalEvents.daysLeft(event)) dni")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Zły dzień (baner, gdy aktywny)
    @ViewBuilder
    private var badDayBanner: some View {
        if badDayActive {
            HStack(spacing: 10) {
                Image(systemName: "bed.double.fill")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Zły dzień: tryb minimum")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Text("Widzisz tylko 3 najłatwiejsze zadania. Dziś nie ma kar, a seria jest bezpieczna.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Button("Cofnij") {
                    BadDay.cancel()
                    withAnimation { badDayActive = false }
                    HapticManager.impact(.soft)
                }
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Dopamine.lemon)
                .frame(minWidth: 56, minHeight: 44)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            .padding(.horizontal, 20)
        }
    }

    // MARK: - Postęp dnia
    private var progressHeader: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done  = daily.filter { $0.isDone }.count
        let p     = daily.isEmpty ? 0.0 : Double(done) / Double(daily.count)
        let message: String = {
            if daily.isEmpty { return "Dodaj pierwsze zadanie" }
            if p >= 1 { return "Wszystko zrobione!" }
            if done == 0 { return "Zacznij od najmniejszego zadania" }
            if p >= 0.5 { return "Ponad połowa, jedziesz!" }
            return "Dobrze Ci idzie, tak trzymaj"
        }()
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Misje dnia")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                Spacer()
                Text("\(done)/\(daily.count)")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .contentTransition(.numericText())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25))
                    Capsule().fill(Dopamine.lemon)
                        .frame(width: max(10, geo.size.width * p))
                        .opacity(p > 0 ? 1 : 0)
                }
            }
            .frame(height: 10)
            Text(message)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .padding(.horizontal, 20)
        .animation(.snappy, value: done)
    }

    // MARK: - Bannery
    @ViewBuilder
    private var bannersSection: some View {
        if vm.showDailyPenaltyBanner {
            PenaltyBannerView(hpLost: vm.dailyPenaltyAmount)
                .padding(.horizontal, 16).padding(.top, 8)
                .transition(AnyTransition.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut, value: vm.showDailyPenaltyBanner)
        }
        if vm.showWeeklyResetBanner {
            WeeklyResetBannerView()
                .padding(.horizontal, 16).padding(.top, 8)
                .transition(AnyTransition.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut, value: vm.showWeeklyResetBanner)
        }
        // Level-up, osiągnięcia i wyzwania pokazuje ContentView
    }

    // MARK: - Aktywne Boosty
    @ViewBuilder
    private var activeBoostsRow: some View {
        let boosts = vm.profile.activeBoosts.filter { Date() < $0.value }
        if !boosts.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(boosts.keys), id: \.self) { key in
                        BoostBadgeView(key: key, expiry: boosts[key]!)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: - Filtry
    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 22) {
                filterTab("Wszystkie", nil)
                filterTab("Dzienne", .daily)
                filterTab("Tygodniowe", .weekly)
                filterTab("Miesięczne", .monthly)
            }
            .padding(.horizontal, 20)
        }
    }

    private func filterTab(_ label: String, _ f: TaskFrequency?) -> some View {
        let on = selectedFilter == f
        return Button {
            withAnimation(.snappy) { selectedFilter = f }
        } label: {
            VStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(on ? 1 : 0.65))
                Capsule().fill(Dopamine.lemon)
                    .frame(height: 3)
                    .opacity(on ? 1 : 0)
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Lista zadań
    private var taskListSection: some View {
        LazyVStack(spacing: 0) {
            if filteredTasks.isEmpty {
                emptyTasksState
            } else {
                ForEach([TaskFrequency.daily, .weekly, .monthly], id: \.self) { freq in
                    let items = filteredTasks.filter { $0.frequency == freq }
                    if !items.isEmpty {
                        sectionHeader(frequency: freq,
                                      done: items.filter { $0.isDone }.count,
                                      total: items.count)
                        ForEach(items) { task in
                            taskRow(task)
                        }
                    }
                }
            }
        }
        .padding(.bottom, 24)
    }

    private func taskRow(_ task: CleaningTask) -> some View {
        PlainQuestRow(
            title: task.title,
            exp: task.exp,
            isDone: task.isDone,
            category: task.category,
            difficulty: task.difficulty,
            onToggle: { toggleWithUndo(task) }
        )
        .padding(.horizontal, 20)
        .contextMenu {
            if task.isCustom {
                Button(role: .destructive) {
                    vm.deleteTask(at: IndexSet(integer: 0), in: [task])
                } label: {
                    Label("Usuń zadanie", systemImage: "trash")
                }
            }
        }
    }

    private var emptyTasksState: some View {
        VStack(spacing: 12) {
            Image(systemName: selectedFilter == nil ? "checkmark.seal.fill" : "line.3.horizontal.decrease.circle")
                .font(.system(size: 44))
                .foregroundStyle(selectedFilter == nil ? Dopamine.lemon : Color.white.opacity(0.8))

            Text(selectedFilter == nil ? "Wszystko zrobione" : "Brak zadań w tym filtrze")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(selectedFilter == nil
                 ? "Odpocznij albo dodaj coś małego na później."
                 : "Zmień filtr albo dodaj nowe zadanie.")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.85))
                .multilineTextAlignment(.center)

            Button {
                showAddTask = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus").font(.system(size: 15, weight: .heavy))
                    Text("Dodaj zadanie").font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Dopamine.ink)
                .padding(.horizontal, 20)
                .frame(minHeight: 48)
                .background(Capsule().fill(Dopamine.lemon))
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 4)
        }
        .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    // MARK: - Cofnięcie odhaczenia

    private func toggleWithUndo(_ task: CleaningTask) {
        let wasDone = task.isDone
        vm.toggle(task: task)

        guard !wasDone else { return }

        HapticManager.notification(true)
        undoWork?.cancel()

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            undoTask = task
        }

        let work = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 0.2)) { undoTask = nil }
        }
        undoWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: work)
    }

    private func undoCheck() {
        guard let task = undoTask else { return }
        undoWork?.cancel()
        vm.toggle(task: task)
        HapticManager.impact(.medium)
        withAnimation(.easeInOut(duration: 0.2)) { undoTask = nil }
    }

    @ViewBuilder
    private var undoBar: some View {
        if let task = undoTask {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(FocusPalette.success)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Zrobione")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Text(task.title)
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)
                }

                Spacer(minLength: FocusSpace.s)

                Button("Cofnij") { undoCheck() }
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.action)
                    .frame(minWidth: 64, minHeight: 44)
            }
            .padding(.horizontal, FocusSpace.m)
            .padding(.vertical, FocusSpace.xs)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(.regularMaterial)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(FocusPalette.border, lineWidth: 1)
            }
            .padding(.horizontal, FocusSpace.l)
            .padding(.bottom, 96)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Odhaczono \(task.title). Cofnij, jeśli to pomyłka")
        }
    }

    // MARK: - Cofnięcie odhaczenia

    private func toggleWithUndo(_ task: CleaningTask) {
        let wasDone = task.isDone
        vm.toggle(task: task)

        guard !wasDone else { return }

        HapticManager.notification(true)
        undoWork?.cancel()

        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            undoTask = task
        }

        let work = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 0.2)) { undoTask = nil }
        }
        undoWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: work)
    }

    private func undoCheck() {
        guard let task = undoTask else { return }
        undoWork?.cancel()
        vm.toggle(task: task)
        HapticManager.impact(.medium)
        withAnimation(.easeInOut(duration: 0.2)) { undoTask = nil }
    }

    @ViewBuilder
    private var undoBar: some View {
        if let task = undoTask {
            HStack(spacing: FocusSpace.m) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(FocusPalette.success)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Zrobione")
                        .font(FocusType.meta)
                        .foregroundStyle(FocusPalette.textSecondary)
                    Text(task.title)
                        .font(FocusType.metaStrong)
                        .foregroundStyle(FocusPalette.text)
                        .lineLimit(1)
                }

                Spacer(minLength: FocusSpace.s)

                Button("Cofnij") { undoCheck() }
                    .font(FocusType.metaStrong)
                    .foregroundStyle(FocusPalette.action)
                    .frame(minWidth: 64, minHeight: 44)
            }
            .padding(.horizontal, FocusSpace.m)
            .padding(.vertical, FocusSpace.xs)
            .background {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .fill(.regularMaterial)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FocusRadius.control, style: .continuous)
                    .strokeBorder(FocusPalette.border, lineWidth: 1)
            }
            .padding(.horizontal, FocusSpace.l)
            .padding(.bottom, 96)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Odhaczono \(task.title). Cofnij, jeśli to pomyłka")
        }
    }

    private func sectionHeader(frequency: TaskFrequency, done: Int, total: Int) -> some View {
        let title: String = {
            switch frequency {
            case .daily:   return "Dzienne"
            case .weekly:  return "Tygodniowe"
            case .monthly: return "Miesięczne"
            }
        }()

        return HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(1.5)
            Spacer()
            Text("\(done)/\(total)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
        }
        .foregroundStyle(Color.white.opacity(0.8))
        .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(done) z \(total) zrobione")
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: - Wheel Reward Banner
    struct WheelRewardBannerView: View {
        let reward: WheelReward
        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: reward.icon)
                    .font(.title2).foregroundStyle(.purple)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nagroda z koła!").font(.subheadline).bold()
                    Text(reward.rawValue).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.purple.opacity(0.1)))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.purple.opacity(0.25), lineWidth: 1))
        }
    }

    // MARK: - Add Task View
    struct AddTaskView: View {
        @ObservedObject var vm: AppViewModel
        @Environment(\.dismiss) private var dismiss

        @State private var title      = ""
        @State private var category   = TaskCategory.general
        @State private var difficulty = TaskDifficulty.easy
        @State private var frequency  = TaskFrequency.daily

        var body: some View {
            NavigationStack {
                Form {
                    Section("Nazwa zadania") {
                        TextField("np. Wytrzyj blaty", text: $title)
                    }

                    Section("Kategoria") {
                        Picker("Kategoria", selection: $category) {
                            Text("Kuchnia").tag(TaskCategory.kitchen)
                            Text("Łazienka").tag(TaskCategory.bathroom)
                            Text("Salon").tag(TaskCategory.living)
                            Text("Sypialnia").tag(TaskCategory.bedroom)
                            Text("Ogólne").tag(TaskCategory.general)
                            Label("Zdrowie", systemImage: "heart.fill").tag(TaskCategory.health)
                            Text("Fitness").tag(TaskCategory.fitness)
                            Text("Fokus").tag(TaskCategory.focus)
                            Text("Finanse").tag(TaskCategory.finance)
                            Text("Społeczne").tag(TaskCategory.social)
                            Text("Dbanie o siebie").tag(TaskCategory.selfcare)
                            Text("Praca/Nauka").tag(TaskCategory.work)
                            Text("Własne").tag(TaskCategory.custom)
                        }
                    }

                    Section("Trudność") {
                        Picker("Trudność", selection: $difficulty) {
                            Text("Łatwe").tag(TaskDifficulty.easy)
                            Text("Średnie").tag(TaskDifficulty.medium)
                            Text("Trudne").tag(TaskDifficulty.hard)
                        }
                        .pickerStyle(.segmented)
                    }

                    Section("Częstotliwość") {
                        Picker("Częstotliwość", selection: $frequency) {
                            Text("Dzienne").tag(TaskFrequency.daily)
                            Text("Tygodniowe").tag(TaskFrequency.weekly)
                            Text("Miesięczne").tag(TaskFrequency.monthly)
                        }
                        .pickerStyle(.segmented)
                    }

                    Section {
                        let xp  = CleaningTask(title: title, category: category,
                                               difficulty: difficulty, frequency: frequency).exp
                        let gld = xp / 3
                        HStack {
                            Label("\(xp) XP", systemImage: "bolt.fill").foregroundStyle(.blue)
                            Spacer()
                            Label("\(gld) Gold", systemImage: "dollarsign.circle.fill").foregroundStyle(.yellow)
                        }
                    } header: {
                        Text("Nagroda za wykonanie")
                    }
                }
                .navigationTitle("Nowe zadanie")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Anuluj") { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Dodaj") {
                            guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            vm.addCustomTask(title: title, category: category,
                                             difficulty: difficulty, frequency: frequency)
                            dismiss()
                        }
                        .bold()
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
        }
    }
}


// MARK: - Losuj quest
struct RandomQuestView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var pickedID: UUID? = nil
    @State private var onlyFive = false
    @State private var rolling = false
    @State private var timerLeft = 0
    @State private var timerRunning = false
    @State private var fiveDone = false

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var current: CleaningTask? { vm.tasks.first { $0.id == pickedID } }

    private var pool: [CleaningTask] {
        let open = vm.tasks.filter { !$0.isDone }
        if onlyFive {
            let easy = open.filter { $0.difficulty == .easy }
            if !easy.isEmpty { return easy }
        }
        return open
    }

    private var timeText: String { String(format: "%d:%02d", timerLeft / 60, timerLeft % 60) }

    private func resetTimer() {
        timerRunning = false
        timerLeft = 0
        fiveDone = false
    }

    private func roll() {
        guard !rolling, !pool.isEmpty else { return }
        resetTimer()
        rolling = true
        let candidates = pool
        Task { @MainActor in
            for _ in 0..<8 {
                pickedID = candidates.randomElement()?.id
                HapticManager.selection()
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
            pickedID = candidates.randomElement()?.id
            HapticManager.impact(.medium)
            rolling = false
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Losuj quest")
                .font(.title2.weight(.heavy))
                .padding(.top, 20)

            Toggle("Tylko 5 minut (łatwe zadania)", isOn: $onlyFive)
                .padding(.horizontal, 24)

            if let task = current {
                VStack(spacing: 6) {
                    Text(task.title)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    Text("+\(task.exp) XP · +\(task.gold) złota")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(.secondarySystemBackground)))
                .padding(.horizontal, 24)

                if timerRunning {
                    Text(timeText)
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                } else if fiveDone {
                    Text("Pięć minut minęło! Kończysz czy jedziesz dalej?")
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                } else if onlyFive {
                    Button {
                        timerLeft = 300
                        timerRunning = true
                        HapticManager.impact(.light)
                    } label: {
                        Label("Start: 5 minut", systemImage: "timer")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color.orange.opacity(0.2)))
                    }
                }

                Button {
                    vm.toggle(task: task)
                    HapticManager.notification(true)
                    dismiss()
                } label: {
                    Text("Zrobione ")
                        .font(.headline)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Capsule().fill(Color.green))
                }
                .padding(.horizontal, 24)

                Button("Losuj jeszcze raz") { roll() }
                    .font(.subheadline.weight(.semibold))
                    .disabled(rolling)
            } else if pool.isEmpty {
                Text("Wszystko zrobione!")
                    .font(.headline)
                    .padding(.vertical, 30)
            } else {
                Button { roll() } label: {
                    Text("Losuj!")
                        .font(.headline)
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.accentColor))
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
            }
            Spacer()
        }
        .onReceive(tick) { _ in
            guard timerRunning else { return }
            if timerLeft > 0 { timerLeft -= 1 }
            if timerLeft == 0 {
                timerRunning = false
                fiveDone = true
                HapticManager.notification(true)
            }
        }
        .presentationDetents([.medium, .large])
    }
}


// MARK: - Tygodniowe podsumowanie
enum WeeklyReport {
    private static let pomoKey = "report.pomoLog"
    private static let bossKey = "report.bossLog"

    struct Summary {
        var tasks = 0
        var xp = 0
        var gold = 0
        var hpLost = 0
        var pomodoro = 0
        var bosses: [String] = []
        var bestDay: String? = nil
        var perDay: [(label: String, count: Int)] = []
    }

    static func logPomodoro() {
        var log = UserDefaults.standard.dictionary(forKey: pomoKey) as? [String: Int] ?? [:]
        log[BadDay.dayString(Date()), default: 0] += 1
        UserDefaults.standard.set(log, forKey: pomoKey)
    }

    static func logBoss(_ name: String) {
        var list = UserDefaults.standard.stringArray(forKey: bossKey) ?? []
        list.append("\(BadDay.dayString(Date()))|\(name)")
        UserDefaults.standard.set(Array(list.suffix(60)), forKey: bossKey)
    }

    static func summary(weekOffset: Int, vm: AppViewModel) -> Summary {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: -7 * weekOffset, to: today) ?? today
        let start = cal.date(byAdding: .day, value: -6, to: end) ?? end

        let short = DateFormatter()
        short.locale = Locale(identifier: "pl_PL")
        short.dateFormat = "EEE"
        let long = DateFormatter()
        long.locale = Locale(identifier: "pl_PL")
        long.dateFormat = "EEEE"

        let pomoLog = UserDefaults.standard.dictionary(forKey: pomoKey) as? [String: Int] ?? [:]
        let bossLog = UserDefaults.standard.stringArray(forKey: bossKey) ?? []

        var s = Summary()
        var best: (day: Date, count: Int)? = nil
        for i in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: i, to: start) else { continue }
            let key = BadDay.dayString(day)
            let stats = vm.dailyStats.filter { BadDay.dayString($0.date) == key }
            let tasks = stats.reduce(0) { $0 + $1.tasksCompleted }
            s.tasks += tasks
            s.xp += stats.reduce(0) { $0 + $1.expEarned }
            s.gold += stats.reduce(0) { $0 + $1.goldEarned }
            s.hpLost += stats.reduce(0) { $0 + $1.hpLost }
            s.pomodoro += pomoLog[key] ?? 0
            s.perDay.append((label: short.string(from: day), count: tasks))
            if tasks > 0 && tasks > (best?.count ?? 0) { best = (day, tasks) }
            for entry in bossLog where entry.hasPrefix(key + "|") {
                s.bosses.append(String(entry.dropFirst(key.count + 1)))
            }
        }
        if let b = best { s.bestDay = "\(long.string(from: b.day)) (\(b.count) zad.)" }
        return s
    }
}

struct WeeklyReportView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    private func delta(_ cur: Int, _ prev: Int) -> String {
        if cur == 0 && prev == 0 { return "" }
        let d = cur - prev
        if d == 0 { return "tyle samo co tydzień wcześniej" }
        return d > 0 ? "↑ +\(d) vs tydzień wcześniej" : "↓ \(d) vs tydzień wcześniej"
    }

    private func tile(_ emoji: String, _ title: String, _ value: String, _ note: String = "") -> some View {
        HStack(spacing: 12) {
            if !emoji.isEmpty {
                PixelGlyphIconView(emoji: emoji, size: 22)
                    .frame(width: 26, height: 26)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.headline)
                if !note.isEmpty {
                    Text(note).font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .kenneyCard(accent: .orange, padding: 12)
    }

    private func barChart(_ s: WeeklyReport.Summary) -> some View {
        let maxV = max(1, s.perDay.map { $0.count }.max() ?? 1)
        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(s.perDay.enumerated()), id: \.offset) { _, d in
                VStack(spacing: 4) {
                    Text("\(d.count)").font(.caption2).foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.orange)
                        .frame(height: max(4, CGFloat(d.count) / CGFloat(maxV) * 90))
                    Text(d.label).font(.caption2)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 140, alignment: .bottom)
        .kenneyCard(accent: .orange, padding: 12)
    }

    var body: some View {
        let cur = WeeklyReport.summary(weekOffset: 0, vm: vm)
        let prev = WeeklyReport.summary(weekOffset: 1, vm: vm)
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    barChart(cur)
                    tile("", "Zadania (ostatnie 7 dni)", "\(cur.tasks)", delta(cur.tasks, prev.tasks))
                    tile("tomato", "Sesje Pomodoro", "\(cur.pomodoro)", delta(cur.pomodoro, prev.pomodoro))
                    tile("bolt", "XP z zadań", "\(cur.xp)", delta(cur.xp, prev.xp))
                    tile("coin", "Złoto z zadań", "\(cur.gold)", delta(cur.gold, prev.gold))
                    tile("flame", "Najlepszy dzień", cur.bestDay ?? "Jeszcze brak")
                    tile("chest", "Pokonani bossowie", cur.bosses.isEmpty ? "Brak w tym tygodniu" : cur.bosses.joined(separator: ", "))
                    if cur.hpLost > 0 {
                        tile("heart", "Utracone HP", "\(cur.hpLost)")
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Twój tydzień")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Gotowe") { dismiss() }.bold()
                }
            }
        }
    }
}

// MARK: - Wydarzenia sezonowe (stały kalendarz)
enum SeasonalEvents {
    struct Event {
        let name: String
        let emoji: String
        let start: Int
        let end: Int
    }

    static let all: [Event] = [
        Event(name: "Nowy Rok: świeży start", emoji: "🎆", start: 101, end: 107),
        Event(name: "Wiosenne porządki", emoji: "🌸", start: 320, end: 405),
        Event(name: "Letnie wietrzenie", emoji: "☀️", start: 621, end: 630),
        Event(name: "Halloween", emoji: "🎃", start: 1024, end: 1102),
        Event(name: "Zimowe święta", emoji: "🎄", start: 1215, end: 1231),
    ]

    static func current(on date: Date = Date()) -> Event? {
        let c = Calendar.current.dateComponents([.month, .day], from: date)
        let v = (c.month ?? 0) * 100 + (c.day ?? 0)
        return all.first { v >= $0.start && v <= $0.end }
    }

    static func daysLeft(_ event: Event, from date: Date = Date()) -> Int {
        let cal = Calendar.current
        var comps = DateComponents()
        comps.year = cal.component(.year, from: date)
        comps.month = event.end / 100
        comps.day = event.end % 100
        guard let endDate = cal.date(from: comps) else { return 0 }
        let d = cal.dateComponents([.day], from: cal.startOfDay(for: date), to: endDate).day ?? 0
        return max(0, d)
    }

    static func claimDailyBonus(vm: AppViewModel) {
        guard let event = current() else { return }
        let key = "season.bonusDay"
        let today = BadDay.dayString(Date())
        guard UserDefaults.standard.string(forKey: key) != today else { return }
        UserDefaults.standard.set(today, forKey: key)
        vm.gold += 25
        GameStore.addXP(vm, 25)
        var text = "\(event.emoji) \(event.name): +25 złota +25 XP"
        if let item = EquipmentStore.shared.rollItem(source: .heroMission, vm: vm, chance: 0.25) {
            text += " · \(item.icon) \(item.name)"
        }
        GameStore.shared.showToast(text)
        vm.saveToCloud()
    }
}
