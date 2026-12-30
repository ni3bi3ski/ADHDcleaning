import ActivityKit
import SwiftUI
import WidgetKit

private func pomoColor(_ key: String) -> Color {
    switch key {
    case "work":  return .red
    case "short": return .green
    default:      return .teal
    }
}

private func pomoFormat(_ seconds: Double) -> String {
    let t = max(0, Int(seconds.rounded(.up)))
    return String(format: "%02d:%02d", t / 60, t % 60)
}

private struct PomodoroTimerText: View {
    let state: PomodoroActivityAttributes.ContentState

    var body: some View {
        if state.running {
            Text(timerInterval: state.startDate...state.endDate, countsDown: true)
                .monospacedDigit()
        } else {
            Text(pomoFormat(state.remaining))
                .monospacedDigit()
        }
    }
}

private struct PomodoroBar: View {
    let state: PomodoroActivityAttributes.ContentState

    var body: some View {
        if state.running {
            ProgressView(timerInterval: state.startDate...state.endDate, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(pomoColor(state.phaseKey))
        } else {
            ProgressView(value: state.total > 0 ? max(0, min(1, 1 - state.remaining / state.total)) : 0)
                .tint(pomoColor(state.phaseKey))
        }
    }
}

private struct PomodoroBossRow: View {
    let state: PomodoroActivityAttributes.ContentState

    var body: some View {
        if state.bossMax > 0 {
            HStack(spacing: 8) {
                Text("⚔️").font(.caption)
                Text(state.bossName)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                ProgressView(value: Double(max(0, state.bossHP)), total: Double(max(state.bossMax, 1)))
                    .tint(.orange)
                Text(state.bossHP > 0 ? "\(state.bossHP)/\(state.bossMax)" : "pokonany")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct PomodoroLockView: View {
    let state: PomodoroActivityAttributes.ContentState

    private var subtitle: String {
        (state.running ? "W trakcie" : "Wstrzymane") + " · seria \(state.series)/4"
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Text(state.emoji).font(.system(size: 34))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.name(state.title)).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                PomodoroTimerText(state: state)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .frame(maxWidth: 120, alignment: .trailing)
            }
            PomodoroBar(state: state)
            PomodoroBossRow(state: state)
        }
        .padding(16)
        .activityBackgroundTint(Color.black.opacity(0.35))
        .activitySystemActionForegroundColor(Color.white)
    }
}

struct PomodoroLiveActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PomodoroActivityAttributes.self) { context in
            PomodoroLockView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.emoji).font(.largeTitle)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    PomodoroTimerText(state: context.state)
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .frame(maxWidth: 110, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title).font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        PomodoroBar(state: context.state)
                        PomodoroBossRow(state: context.state)
                    }
                }
            } compactLeading: {
                Text(context.state.emoji)
            } compactTrailing: {
                PomodoroTimerText(state: context.state)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .frame(width: 46)
            } minimal: {
                Text(context.state.emoji)
            }
            .keylineTint(pomoColor(context.state.phaseKey))
        }
    }
}
