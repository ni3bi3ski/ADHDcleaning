import SwiftUI
import Combine

struct TasksTabView: View {
    @ObservedObject var vm: AppViewModel
    @State private var showAddTask     = false
    @State private var showRandomQuest = false
    @State private var selectedFilter: TaskFrequency? = nil
    @State private var badDayActive = BadDay.isActiveToday

    var filteredTasks: [CleaningTask] {
        let base = selectedFilter == nil
            ? vm.tasks
            : vm.tasks.filter { $0.frequency == selectedFilter }
        guard badDayActive else { return base }
        func rank(_ d: TaskDifficulty) -> Int { d == .easy ? 0 : (d == .medium ? 1 : 2) }
        let daily = base.filter { $0.frequency == .daily }
        return Array(daily.sorted { rank($0.difficulty) < rank($1.difficulty) }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    questsHeader
                    progressHeader
                    badDaySection
                    bannersSection
                    wheelSection
                    chaosModeSection
                    filterSection
                    taskListSection
                }
                .padding(.top, UIDevice.current.userInterfaceIdiom == .pad ? 8 : 64)
                .padding(.bottom, 12)
            }
            .background(AppBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
                    .padding(.top, 140)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAddTask) {
                AddTaskView(vm: vm)
            }
            .sheet(isPresented: $showRandomQuest) {
                RandomQuestView(vm: vm)
            }
            .onAppear {
                vm.checkDailyReset()
                badDayActive = BadDay.isActiveToday
            }
        }
    }

    // MARK: - Przycisk dodawania (HUD-bez-naglowkow)
    private var questsHeader: some View {
        HStack {
            Button {
                showRandomQuest = true
            } label: {
                Text("🎲")
                    .font(.system(size: 30))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Losuj quest")
            Spacer()
            Button {
                showAddTask = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(.blue)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Dodaj zadanie")
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Zły dzień
    @ViewBuilder
    private var badDaySection: some View {
        if badDayActive {
            HStack(spacing: 10) {
                Text("🛌").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Zły dzień: tryb minimum")
                        .font(.subheadline).bold()
                    Text("Widzisz tylko 3 najłatwiejsze zadania. Dziś nie ma kar, a seria jest bezpieczna.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.12)))
            .padding(.horizontal)
        } else if BadDay.isAvailable {
            Button {
                if BadDay.activate() {
                    withAnimation { badDayActive = true }
                    HapticManager.impact(.soft)
                }
            } label: {
                HStack(spacing: 10) {
                    Text("🛌").font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Zły dzień?").font(.subheadline).bold()
                        Text("Raz w tygodniu: 3 zadania, bez kar, seria zamrożona")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption).foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.indigo.opacity(0.08)))
            }
            .buttonStyle(PressableStyle())
            .padding(.horizontal)
        }
    }

    // MARK: - Postęp dnia
    private var progressHeader: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done  = daily.filter { $0.isDone }.count
        let p     = daily.isEmpty ? 0.0 : Double(done) / Double(daily.count)
        let message: String = {
            if daily.isEmpty { return "Dodaj pierwsze zadanie" }
            if p >= 1 { return "Wszystko zrobione! 🎉" }
            if done == 0 { return "Zacznij od najmniejszego zadania" }
            if p >= 0.5 { return "Ponad połowa, jedziesz! 🔥" }
            return "Dobrze Ci idzie, tak trzymaj"
        }()
        return HStack(spacing: 18) {
            ZStack {
                Circle().stroke(Color.orange.opacity(0.18), lineWidth: 11)
                Circle()
                    .trim(from: 0, to: p)
                    .stroke(
                        LinearGradient(colors: [.orange, .yellow],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 11, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Text("\(Int(p * 100))%")
                    .font(.headline.weight(.heavy))
                    .contentTransition(.numericText())
            }
            .frame(width: 78, height: 78)

            VStack(alignment: .leading, spacing: 4) {
                Text("Misje dnia")
                    .font(.title3.weight(.bold))
                Text("\(done) z \(daily.count) zadań dziennych")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(message)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.orange)
            }
            Spacer(minLength: 0)
        }
        .card(accent: .orange)
        .padding(.horizontal)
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

    // MARK: - Daily Wheel
    private var wheelSection: some View {
        VStack(spacing: 8) {
            Button { vm.spinWheel() } label: {
                HStack(spacing: 10) {
                    Text("🎡").font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.hasSpunWheelToday ? "Koło obrócone dziś ✓" : "Obróć Dzienne Koło!")
                            .font(.subheadline).bold()
                        Text(vm.hasSpunWheelToday ? "Wróć jutro po nagrodę" : "Losowa nagroda co 24h")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !vm.hasSpunWheelToday {
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(vm.hasSpunWheelToday ? Color.gray.opacity(0.08) : Color.purple.opacity(0.10))
                        .shadow(color: .purple.opacity(vm.hasSpunWheelToday ? 0 : 0.15), radius: 6, x: 0, y: 2)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(vm.hasSpunWheelToday ? Color.gray.opacity(0.15) : Color.purple.opacity(0.25), lineWidth: 1)
                )
            }
            .buttonStyle(PressableStyle())
            .disabled(vm.hasSpunWheelToday)
            .padding(.horizontal)

            if vm.showWheel, let reward = vm.wheelReward {
                WheelRewardBannerView(reward: reward)
                    .padding(.horizontal, 16).padding(.top, 8)
                    .transition(AnyTransition.scale.combined(with: .opacity))
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: vm.showWheel)
            }

            activeBoostsRow
        }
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

    // MARK: - Chaos Mode
    private var chaosModeSection: some View {
        Button { vm.toggleChaosMode() } label: {
            HStack(spacing: 10) {
                Text(vm.chaosModeActive ? "🔥" : "⚡").font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(vm.chaosModeActive ? "Chaos Mode aktywny!" : "Chaos Mode — szybkie zadania")
                        .font(.subheadline).bold()
                    Text(vm.chaosModeActive ? "4 mini-zadania dodane" : "Masz ADHD blokadę? Tap!")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: vm.chaosModeActive ? "xmark.circle.fill" : "bolt.circle.fill")
                    .foregroundColor(vm.chaosModeActive ? .red : .orange)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(vm.chaosModeActive ? Color.red.opacity(0.08) : Color.orange.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(vm.chaosModeActive ? Color.red.opacity(0.25) : Color.orange.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal)
    }

    // MARK: - Filtry
    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(label: "Wszystkie", icon: "list.bullet", color: .gray,
                           isSelected: selectedFilter == nil) { selectedFilter = nil }
                FilterChip(label: "Dzienne", icon: "sun.max.fill", color: .orange,
                           isSelected: selectedFilter == .daily) { selectedFilter = .daily }
                FilterChip(label: "Tygodniowe", icon: "calendar.badge.clock", color: .blue,
                           isSelected: selectedFilter == .weekly) { selectedFilter = .weekly }
                FilterChip(label: "Miesięczne", icon: "calendar", color: .purple,
                           isSelected: selectedFilter == .monthly) { selectedFilter = .monthly }
            }
            .padding(.horizontal)
        }
        .padding(.horizontal)
    }

    // MARK: - Lista zadań
    private var taskListSection: some View {
        LazyVStack(spacing: 10) {
            if filteredTasks.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.green)
                    Text("Wszystko zrobione! 🎉")
                        .font(.title3).bold()
                    Text("Brak zadań w tej kategorii")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Button {
                        showAddTask = true
                    } label: {
                        Label("Dodaj zadanie", systemImage: "plus.circle.fill")
                            .font(.subheadline).bold()
                            .padding(.horizontal, 20).padding(.vertical, 10)
                            .background(Capsule().fill(Color.blue))
                            .foregroundColor(.white)
                    }
                    .buttonStyle(PressableStyle())
                }
                .frame(maxWidth: .infinity)
                .padding(40)
            } else {
                let dailyTasks   = filteredTasks.filter { $0.frequency == .daily }
                let weeklyTasks  = filteredTasks.filter { $0.frequency == .weekly }
                let monthlyTasks = filteredTasks.filter { $0.frequency == .monthly }

                if !dailyTasks.isEmpty {
                    sectionHeader(title: "Dzienne", icon: "sun.max.fill", color: .orange,
                                  done: dailyTasks.filter { $0.isDone }.count, total: dailyTasks.count)
                    ForEach(dailyTasks) { task in
                        TaskRowView(
                            title: task.title,
                            exp: task.exp,
                            isDone: task.isDone,
                            category: task.category,
                            difficulty: task.difficulty,
                            onToggle: { vm.toggle(task: task) }
                        )
                        .padding(.horizontal)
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
                }

                if !weeklyTasks.isEmpty {
                    sectionHeader(title: "Tygodniowe", icon: "calendar.badge.clock", color: .blue,
                                  done: weeklyTasks.filter { $0.isDone }.count, total: weeklyTasks.count)
                    ForEach(weeklyTasks) { task in
                        TaskRowView(
                            title: task.title,
                            exp: task.exp,
                            isDone: task.isDone,
                            category: task.category,
                            difficulty: task.difficulty,
                            onToggle: { vm.toggle(task: task) }
                        )
                        .padding(.horizontal)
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
                }

                if !monthlyTasks.isEmpty {
                    sectionHeader(title: "Miesięczne", icon: "calendar", color: .purple,
                                  done: monthlyTasks.filter { $0.isDone }.count, total: monthlyTasks.count)
                    ForEach(monthlyTasks) { task in
                        TaskRowView(
                            title: task.title,
                            exp: task.exp,
                            isDone: task.isDone,
                            category: task.category,
                            difficulty: task.difficulty,
                            onToggle: { vm.toggle(task: task) }
                        )
                        .padding(.horizontal)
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
                }
            }
        }
        .padding(.bottom, 24)
    }

    private func sectionHeader(title: String, icon: String, color: Color, done: Int, total: Int) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.caption.bold())
            Text(title)
                .font(.subheadline).bold()
                .foregroundColor(color)
            Spacer()
            Text("\(done)/\(total)")
                .font(.caption).bold()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Capsule().fill(Color(.systemFill)))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - Wheel Reward Banner
    struct WheelRewardBannerView: View {
        let reward: WheelReward
        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: reward.icon)
                    .font(.title2).foregroundColor(.purple)
                VStack(alignment: .leading, spacing: 2) {
                    Text("🎉 Nagroda z koła!").font(.subheadline).bold()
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
                            Text("🍴 Kuchnia").tag(TaskCategory.kitchen)
                            Text("🚿 Łazienka").tag(TaskCategory.bathroom)
                            Text("🛋 Salon").tag(TaskCategory.living)
                            Text("🛏 Sypialnia").tag(TaskCategory.bedroom)
                            Text("🏠 Ogólne").tag(TaskCategory.general)
                            Text("❤️ Zdrowie").tag(TaskCategory.health)
                            Text("🏃 Fitness").tag(TaskCategory.fitness)
                            Text("🧠 Fokus").tag(TaskCategory.focus)
                            Text("💰 Finanse").tag(TaskCategory.finance)
                            Text("💬 Społeczne").tag(TaskCategory.social)
                            Text("🧖 Dbanie o siebie").tag(TaskCategory.selfcare)
                            Text("📚 Praca/Nauka").tag(TaskCategory.work)
                            Text("➕ Własne").tag(TaskCategory.custom)
                        }
                    }

                    Section("Trudność") {
                        Picker("Trudność", selection: $difficulty) {
                            Text("😊 Łatwe").tag(TaskDifficulty.easy)
                            Text("😤 Średnie").tag(TaskDifficulty.medium)
                            Text("💀 Trudne").tag(TaskDifficulty.hard)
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
                            Label("\(xp) XP", systemImage: "bolt.fill").foregroundColor(.blue)
                            Spacer()
                            Label("\(gld) Gold", systemImage: "dollarsign.circle.fill").foregroundColor(.yellow)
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
            Text("🎲 Losuj quest")
                .font(.title2.weight(.heavy))
                .padding(.top, 20)

            Toggle("Tylko 5 minut (łatwe zadania)", isOn: $onlyFive)
                .padding(.horizontal, 24)

            if let task = current {
                VStack(spacing: 6) {
                    Text(task.title)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    Text("+\(task.exp) XP · +\(task.gold) 🪙")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemBackground)))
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
                    Text("Zrobione ✅")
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
                Text("Wszystko zrobione! 🎉")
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
