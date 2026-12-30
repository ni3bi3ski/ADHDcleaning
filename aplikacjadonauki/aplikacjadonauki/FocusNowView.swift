import SwiftUI
import Combine

struct FocusNowView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var remaining = 120
    @State private var running = false
    @State private var finished = false
    @State private var index = 0

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var candidates: [CleaningTask] {
        vm.tasks.filter { !$0.isDone }
    }

    private var task: CleaningTask? {
        guard !candidates.isEmpty else { return nil }
        return candidates[min(index, candidates.count - 1)]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                KenneyBackground(accent: FocusPalette.action)

                if let task {
                    content(task)
                } else {
                    doneState
                }
            }
            .navigationTitle("Jedno zadanie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zamknij") { dismiss() }
                }
            }
            .onReceive(tick) { _ in
                guard running, remaining > 0 else { return }
                remaining -= 1
                if remaining == 0 {
                    running = false
                    finished = true
                    HapticManager.notification(true)
                    SoundManager.shared.playMagic()
                }
            }
        }
    }

    // MARK: - Treść

    private func content(_ task: CleaningTask) -> some View {
        VStack(spacing: FocusSpace.l) {
            Spacer(minLength: FocusSpace.l)

            Text("TERAZ")
                .font(FocusType.metaStrong)
                .tracking(1.4)
                .foregroundStyle(FocusPalette.textSecondary)

            Text(L10n.name(task.title))
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(FocusPalette.text)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, FocusSpace.l)

            Label("\(task.category.rawValue) · \(task.exp) XP", systemImage: task.category.icon)
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)

            timerRing
                .padding(.vertical, FocusSpace.s)

            if finished {
                Text("Dwie minuty minęły. Jeśli jesteś w środku, dokończ. Jeśli nie — odhacz i idź dalej.")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, FocusSpace.l)
            }

            Spacer(minLength: FocusSpace.s)

            VStack(spacing: FocusSpace.s) {
                Button {
                    vm.toggle(task: task)
                    HapticManager.notification(true)
                    SoundManager.shared.playCoin()
                    dismiss()
                } label: {
                    Label("Zrobione", systemImage: "checkmark")
                }
                .buttonStyle(FocusPrimaryButtonStyle())

                HStack(spacing: FocusSpace.s) {
                    if !running {
                        Button(finished ? "Jeszcze dwie minuty" : "Start: 2 minuty") {
                            remaining = 120
                            finished = false
                            running = true
                            HapticManager.impact(.light)
                        }
                        .buttonStyle(FocusSecondaryButtonStyle())
                    } else {
                        Button("Pauza") {
                            running = false
                            HapticManager.impact(.soft)
                        }
                        .buttonStyle(FocusSecondaryButtonStyle())
                    }

                    Button("Inne zadanie") {
                        withAnimation(.snappy) {
                            index = (index + 1) % max(candidates.count, 1)
                            remaining = 120
                            running = false
                            finished = false
                        }
                        HapticManager.selection()
                    }
                    .buttonStyle(FocusSecondaryButtonStyle())
                }
            }
            .padding(.horizontal, FocusSpace.l)
            .padding(.bottom, FocusSpace.l)
        }
    }

    // MARK: - Pierścień

    private var timerRing: some View {
        let progress = 1 - Double(remaining) / 120.0

        return ZStack {
            Circle()
                .stroke(FocusPalette.progressTrack, lineWidth: 12)
            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(
                    AngularGradient(colors: [FocusPalette.action, FocusPalette.success, FocusPalette.action],
                                    center: .center),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .linear(duration: 1), value: progress)

            VStack(spacing: 2) {
                Text(timeText)
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(FocusPalette.text)
                    .contentTransition(.numericText(countsDown: true))
                Text(finished ? "gotowe" : "zostało")
                    .font(FocusType.meta)
                    .foregroundStyle(FocusPalette.textSecondary)
            }
        }
        .frame(width: 190, height: 190)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(finished ? "Dwie minuty minęły" : "Zostało \(remaining) sekund")
    }

    private var timeText: String {
        String(format: "%d:%02d", remaining / 60, remaining % 60)
    }

    // MARK: - Pusto

    private var doneState: some View {
        VStack(spacing: FocusSpace.m) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 52))
                .foregroundStyle(FocusPalette.success)
            Text("Nie ma nic do zrobienia")
                .font(FocusType.screenTitle)
                .foregroundStyle(FocusPalette.text)
            Text("Wszystkie zadania na dziś są odhaczone.")
                .font(FocusType.meta)
                .foregroundStyle(FocusPalette.textSecondary)
                .multilineTextAlignment(.center)
            Button("Zamknij") { dismiss() }
                .buttonStyle(FocusPrimaryButtonStyle())
                .padding(.horizontal, FocusSpace.xl)
        }
        .padding(FocusSpace.l)
    }
}
