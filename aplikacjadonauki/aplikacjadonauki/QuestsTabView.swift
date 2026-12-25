import SwiftUI

struct QuestsTabView: View {
    @ObservedObject var vm: AppViewModel

    @State private var frequency: TaskFrequency = .daily
    @State private var showAddTask = false
    @State private var showRandomQuest = false
    @State private var showBreakdown = false
    @State private var badDayActive = BadDay.isActiveToday
    @State private var quickTitle = ""
    @FocusState private var quickFocused: Bool

    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.dsPalette) private var p

    private var tasksForFrequency: [CleaningTask] {
        vm.tasks.filter { $0.frequency == frequency }
    }

    private var openTasks: [CleaningTask] { tasksForFrequency.filter { !$0.isDone } }
    private var doneTasks: [CleaningTask] { tasksForFrequency.filter { $0.isDone } }

    private var visibleOpen: [CleaningTask] {
        guard badDayActive else { return openTasks }
        func rank(_ d: TaskDifficulty) -> Int { d == .easy ? 0 : (d == .medium ? 1 : 2) }
        return Array(openTasks.sorted { rank($0.difficulty) < rank($1.difficulty) }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.Space.s) {
                    headerRow
                    quickAddRow
                    dayProgress
                    if badDayActive { badDayBanner }
                    frequencyPicker
                    taskList
                }
                .padding(.horizontal, DS.Space.m)
                .frame(maxWidth: hSize == .regular ? DS.Layout.readableWidth : .infinity)
                .frame(maxWidth: .infinity)
                .padding(.top, hSize == .regular ? DS.Space.xs : 64)
                .padding(.bottom, DS.Space.l)
            }
            .background(AppBackground(accent: .orange))
            .overlay(alignment: .top) {
                ConfettiBurst(trigger: vm.todayTasksCompleted)
                    .padding(.top, 140)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAddTask) { TasksTabView.AddTaskView(vm: vm) }
            .sheet(isPresented: $showRandomQuest) { RandomQuestView(vm: vm) }
            .sheet(isPresented: $showBreakdown) { QuestBreakdownView(vm: vm) }
            .onAppear {
                vm.checkDailyReset()
                badDayActive = BadDay.isActiveToday
            }
            .onChange(of: vm.todayTasksCompleted) { _, n in
                if n > 0 { SeasonalEvents.claimDailyBonus(vm: vm) }
            }
        }
    }

    // MARK: - Nagłówek
    private var headerRow: some View {
        HStack(spacing: DS.Space.s) {
            Text("Questy")
                .font(.dsTitle)
            if vm.chaosModeActive {
                Label("Chaos", systemImage: "flame.fill")
                    .font(.dsMeta.weight(.bold))
                    .foregroundStyle(p.danger)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(p.danger.opacity(0.12)))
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
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(p.textSecondary)
                    .frame(width: DS.Size.touch, height: DS.Size.touch)
            }
            .accessibilityLabel("Więcej")

            Button { showAddTask = true } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(p.accent)
                    .frame(width: DS.Size.touch, height: DS.Size.touch)
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Dodaj zadanie")
        }
    }

    // MARK: - Szybkie dodawanie
    private var quickAddRow: some View {
        HStack(spacing: DS.Space.xs) {
            TextField("Dodaj zadanie…", text: $quickTitle)
                .font(.dsBody)
                .textFieldStyle(.plain)
                .submitLabel(.done)
                .focused($quickFocused)
                .onSubmit(addQuick)
                .padding(.horizontal, DS.Space.s)
                .frame(minHeight: DS.Size.touch)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
                        .fill(p.track)
                )

            Button(action: addQuick) {
                Image(systemName: "plus")
                    .font(.headline)
                    .foregroundStyle(p.accent.dsReadableOn)
                    .frame(width: DS.Size.touch, height: DS.Size.touch)
                    .background(RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous).fill(p.accent))
            }
            .buttonStyle(PressableStyle())
            .disabled(quickTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Dodaj")
        }
    }

    private func addQuick() {
        let title = quickTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        vm.addCustomTask(title: title, category: .general, difficulty: .easy, frequency: frequency)
        quickTitle = ""
        HapticManager.notification(true)
    }

    // MARK: - Postęp dnia
    private var dayProgress: some View {
        let daily = vm.tasks.filter { $0.frequency == .daily }
        let done = daily.filter { $0.isDone }.count
        return HStack(spacing: DS.Space.s) {
            Text("Dziś \(done)/\(daily.count)")
                .font(.dsLabel)
                .monospacedDigit()
                .fixedSize()
            DSProgressBar(value: Double(done), total: Double(max(daily.count, 1)), label: "Misje dnia")
        }
        .padding(.horizontal, DS.Space.xs)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Zły dzień
    private var badDayBanner: some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: "bed.double.fill")
                .font(.title3)
                .foregroundStyle(p.epic)
            VStack(alignment: .leading, spacing: 2) {
                Text("Zły dzień: tryb minimum")
                    .font(.dsLabel)
                Text("Widzisz 3 najłatwiejsze zadania. Dziś nie ma kar, seria jest bezpieczna.")
                    .font(.dsMeta)
                    .foregroundStyle(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button("Cofnij") {
                BadDay.cancel()
                withAnimation { badDayActive = false }
                HapticManager.impact(.soft)
            }
            .font(.dsMeta.weight(.bold))
            .buttonStyle(DSSecondaryButtonStyle(accent: p.epic))
            .fixedSize()
        }
        .dsCard(padding: DS.Space.s)
    }

    // MARK: - Filtr częstotliwości
    private var frequencyPicker: some View {
        Picker("Częstotliwość", selection: $frequency) {
            Text("Dzienne").tag(TaskFrequency.daily)
            Text("Tygodniowe").tag(TaskFrequency.weekly)
            Text("Miesięczne").tag(TaskFrequency.monthly)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Filtr zadań")
    }

    // MARK: - Lista
    @ViewBuilder
    private var taskList: some View {
        if visibleOpen.isEmpty && doneTasks.isEmpty {
            emptyState
        } else {
            LazyVStack(spacing: DS.Space.xs) {
                ForEach(visibleOpen) { task in
                    TaskRowView(title: task.title,
                                exp: task.exp,
                                isDone: task.isDone,
                                category: task.category,
                                difficulty: task.difficulty,
                                onToggle: { vm.toggle(task: task) })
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

                if !doneTasks.isEmpty {
                    HStack {
                        Text("Zrobione")
                            .font(.dsMeta.weight(.semibold))
                            .foregroundStyle(p.textSecondary)
                        Spacer()
                        Text("\(doneTasks.count)")
                            .font(.dsMeta)
                            .foregroundStyle(p.textSecondary)
                    }
                    .padding(.top, DS.Space.s)
                    .padding(.horizontal, DS.Space.xxs)

                    ForEach(doneTasks) { task in
                        TaskRowView(title: task.title,
                                    exp: task.exp,
                                    isDone: task.isDone,
                                    category: task.category,
                                    difficulty: task.difficulty,
                                    onToggle: { vm.toggle(task: task) })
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
    }

    private var emptyState: some View {
        VStack(spacing: DS.Space.s) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(p.success)
            Text("Wszystko zrobione")
                .font(.dsHeadline)
            Text("Brak zadań w tej kategorii")
                .font(.dsMeta)
                .foregroundStyle(p.textSecondary)
            Button {
                showAddTask = true
            } label: {
                Label("Dodaj zadanie", systemImage: "plus")
            }
            .buttonStyle(DSPrimaryButtonStyle(accent: p.accent))
            .padding(.top, DS.Space.xs)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DS.Space.xl)
    }
}
