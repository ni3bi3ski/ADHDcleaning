import SwiftUI

struct FMHomeDashboard: View {
    @ObservedObject var vm: AppViewModel
    let accent: Color
    var onOpenPomodoro: () -> Void
    var onOpenRewards: () -> Void
    var onOpenGoals: () -> Void
    var onOpenStats: () -> Void

    @ObservedObject private var game = GameStore.shared
    @ObservedObject private var pomodoro = PomodoroEngine.shared

    private var dailyTasks: [CleaningTask] { vm.tasks.filter { $0.frequency == .daily } }
    private var completedDaily: Int { dailyTasks.filter(\.isDone).count }

    var body: some View {
        VStack(spacing: FMSpacing.md) {
            FMDayHeader(name: vm.profile.name, title: vm.profile.displayTitle, level: vm.level, completed: completedDaily, total: dailyTasks.count, accent: accent)

            if vm.profile.pointsToAllocate > 0 {
                Button(action: onOpenStats) {
                    HStack(spacing: FMSpacing.sm) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(.title3, design: .rounded, weight: .bold))
                            .foregroundStyle(.yellow)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Masz \(vm.profile.pointsToAllocate) pkt do rozdania").font(FMFont.bodyStrong()).foregroundStyle(FMTheme.primaryText)
                            Text("Rozdziel atrybuty bohatera").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(FMTheme.secondaryText)
                    }
                    .frame(minHeight: 56)
                    .fmCard(accent: .yellow, padding: FMSpacing.sm)
                }
                .buttonStyle(PressableStyle())
            }

            nextStepSection
            quickActions
            goalsSummary
            moodSection
        }
        .animation(.snappy, value: completedDaily)
    }

    @ViewBuilder
    private var nextStepSection: some View {
        if let task = vm.pendingTasks.first {
            FMQuestSpotlight(title: task.title, detail: "\(task.category.rawValue) · \(task.difficulty.rawValue)", reward: "+\(task.exp) XP", accent: accent) {
                HapticManager.notification(true)
                SoundManager.shared.playTick()
                vm.toggle(task: task)
            }
        } else {
            VStack(spacing: FMSpacing.md) {
                HStack(spacing: FMSpacing.md) {
                    FMPetReaction(emoji: vm.profile.pets.first?.icon ?? "🧹", trigger: completedDaily, tint: accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dzień zaliczony").font(FMFont.sectionTitle()).foregroundStyle(FMTheme.primaryText)
                        Text("Wszystkie zadania na dziś są gotowe. Możesz odpocząć bez wyrzutów sumienia.").font(FMFont.body()).foregroundStyle(FMTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                Button { onOpenRewards() } label: { Label("Odbierz nagrody", systemImage: "gift.fill") }
                    .buttonStyle(FMPrimaryButtonStyle(tint: accent))
            }
            .fmCard(accent: accent)
        }
    }

    private var quickActions: some View {
        HStack(spacing: FMSpacing.sm) {
            quickButton(icon: "timer", title: pomodoro.running ? pomodoroTime : "Pomodoro", subtitle: pomodoro.running ? "W trakcie" : "Skup się", tint: .red, action: onOpenPomodoro)
            quickButton(icon: "gift.fill", title: "Nagrody", subtitle: "Skrzynie i koło", tint: .orange, action: onOpenRewards)
        }
    }

    private var pomodoroTime: String {
        let seconds = Int(pomodoro.remaining.rounded(.up))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private func quickButton(icon: String, title: String, subtitle: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: FMSpacing.xs) {
                Image(systemName: icon)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(tint.opacity(0.14)))
                Spacer(minLength: 0)
                Text(title).font(FMFont.cardTitle()).foregroundStyle(FMTheme.primaryText).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                Text(subtitle).font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText).lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 122, alignment: .leading)
            .fmCard(accent: tint, padding: FMSpacing.sm)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(title), \(subtitle)")
    }

    private var goalsSummary: some View {
        Button(action: onOpenGoals) {
            VStack(alignment: .leading, spacing: FMSpacing.sm) {
                HStack {
                    Label("Cele i misje", systemImage: "target").font(FMFont.cardTitle()).foregroundStyle(FMTheme.primaryText)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(FMTheme.secondaryText)
                }
                if let boss = game.boss {
                    let percentage = boss.maxHP > 0 ? Int(Double(boss.hp) / Double(boss.maxHP) * 100) : 0
                    HStack(spacing: FMSpacing.xs) {
                        Image(systemName: boss.defeated ? "checkmark.seal.fill" : "flame.fill").foregroundStyle(boss.defeated ? .green : .red)
                        Text(boss.defeated ? "Boss tygodnia pokonany" : "Boss tygodnia: \(percentage)% HP").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                    }
                } else {
                    Text("Nowe wyzwania pojawią się tutaj.").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .fmCard(accent: .purple, padding: FMSpacing.md)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Otwórz cele i misje")
    }

    private var moodSection: some View {
        VStack(alignment: .leading, spacing: FMSpacing.sm) {
            HStack {
                Text("Jak się czujesz?").font(FMFont.cardTitle()).foregroundStyle(FMTheme.primaryText)
                Spacer()
                if vm.currentMood != nil {
                    Text("Zapisano").font(FMFont.captionStrong()).foregroundStyle(.green)
                }
            }
            HStack(spacing: FMSpacing.xs) {
                ForEach(MoodLevel.allCases) { mood in
                    let selected = vm.currentMood == mood
                    Button { vm.logMood(mood) } label: {
                        Text(mood.rawEmoji)
                            .font(.title2)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(RoundedRectangle(cornerRadius: FMRadius.small, style: .continuous).fill(selected ? accent.opacity(0.18) : Color(.systemFill)))
                            .overlay(RoundedRectangle(cornerRadius: FMRadius.small, style: .continuous).strokeBorder(selected ? accent.opacity(0.55) : Color.clear, lineWidth: 2))
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(mood.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .fmCard(accent: accent, padding: FMSpacing.md)
        .sensoryFeedback(.selection, trigger: vm.currentMood)
    }
}

struct FMDayHeader: View {
    let name: String
    let title: String
    let level: Int
    let completed: Int
    let total: Int
    let accent: Color

    private var progress: Double { total > 0 ? Double(completed) / Double(total) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: FMSpacing.md) {
            HStack(spacing: FMSpacing.sm) {
                FMPixelAvatar(level: level, accent: accent, size: 72)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(FMFont.sectionTitle()).foregroundStyle(FMTheme.primaryText).lineLimit(1)
                    Text(title).font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText).lineLimit(1)
                }
                Spacer(minLength: 0)
                Text("Poziom \(level)")
                    .font(FMFont.captionStrong())
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(accent.opacity(0.12)))
                    .frame(minHeight: 44)
            }
            VStack(alignment: .leading, spacing: FMSpacing.xs) {
                HStack {
                    Text("Postęp dnia").font(FMFont.captionStrong()).foregroundStyle(FMTheme.primaryText)
                    Spacer()
                    Text("\(completed)/\(total)").font(FMFont.captionStrong()).foregroundStyle(accent).monospacedDigit()
                }
                FMProgressBar(value: Double(completed), total: Double(max(total, 1)), tint: accent, height: 12, label: nil)
                Text(progress >= 1 ? "Wszystko gotowe." : "Jedno zadanie naraz. Reszta może poczekać.").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
            }
        }
        .fmCard(accent: accent)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name), poziom \(level)")
        .accessibilityValue("Ukończono \(completed) z \(total) zadań dziennych")
    }
}

struct FMQuestSpotlight: View {
    let title: String
    let detail: String
    let reward: String
    let accent: Color
    let onComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: FMSpacing.md) {
            Label("Następny krok", systemImage: "bolt.fill")
                .font(FMFont.captionStrong())
                .foregroundStyle(accent)
            Text(title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(FMTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: FMSpacing.xs) {
                Label(detail, systemImage: "tag.fill").font(FMFont.caption()).foregroundStyle(FMTheme.secondaryText)
                Spacer()
                Text(reward).font(FMFont.captionStrong()).foregroundStyle(accent)
            }
            Button(action: onComplete) { Label("Zrobione", systemImage: "checkmark") }
                .buttonStyle(FMPrimaryButtonStyle(tint: accent))
                .accessibilityHint("Oznacza zadanie jako wykonane i przyznaje nagrodę")
        }
        .fmCard(accent: accent)
    }
}
