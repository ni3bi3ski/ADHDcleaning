import SwiftUI
import WidgetKit

// MARK: - Snapshot współdzielony z aplikacją

struct LockHeroSnapshot: Codable {
    var name: String
    var level: Int
    var hp: Int
    var streak: Int
    var gold: Int
    var missionsDone: Int
    var missionsTotal: Int
    var bossName: String
    var bossHP: Int
    var bossMax: Int

    static let placeholder = LockHeroSnapshot(
        name: "Bohater", level: 7, hp: 78, streak: 4, gold: 320,
        missionsDone: 2, missionsTotal: 5, bossName: "Kurzowy Smok", bossHP: 40, bossMax: 100
    )

    /// Ta sama grupa co w entitlements aplikacji.
    static let groupID = "group.pl.jarekzurawski.focusmaster"

    static var groupIDResolved: String {
        (Bundle.main.object(forInfoDictionaryKey: "FocusAppGroup") as? String) ?? groupID
    }
}

// MARK: - Provider

struct LockHeroEntry: TimelineEntry {
    let date: Date
    let hero: LockHeroSnapshot
}

struct LockHeroProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockHeroEntry {
        LockHeroEntry(date: Date(), hero: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (LockHeroEntry) -> Void) {
        completion(LockHeroEntry(date: Date(), hero: load() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LockHeroEntry>) -> Void) {
        let entry = LockHeroEntry(date: Date(), hero: load() ?? .placeholder)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func load() -> LockHeroSnapshot? {
        let defaults = UserDefaults(suiteName: LockHeroSnapshot.groupIDResolved)
            ?? UserDefaults(suiteName: LockHeroSnapshot.groupIDResolved)
        guard let data = defaults?.data(forKey: "heroSnapshot") else { return nil }
        return try? JSONDecoder().decode(LockHeroSnapshot.self, from: data)
    }
}

// MARK: - Widżet

struct HeroLockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HeroLockWidget", provider: LockHeroProvider()) { entry in
            HeroLockWidgetView(hero: entry.hero)
        }
        .configurationDisplayName("Bohater i questy")
        .description("Postęp dnia, seria i złoto na ekranie blokady.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

private extension View {
    /// iOS 17+ używa containerBackground; starsze systemy dostają przezroczyste tło.
    @ViewBuilder
    func widgetBackgroundClear() -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { Color.clear }
        } else {
            self.background(Color.clear)
        }
    }
}

struct HeroLockWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let hero: LockHeroSnapshot

    private var missionsText: String {
        hero.missionsTotal > 0 ? "\(hero.missionsDone)/\(hero.missionsTotal)" : "—"
    }

    private var progress: Double {
        guard hero.missionsTotal > 0 else { return 0 }
        return Double(hero.missionsDone) / Double(hero.missionsTotal)
    }

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: circular
            case .accessoryInline:   inline
            default:                 rectangular
            }
        }
        .widgetBackgroundClear()
    }

    // MARK: Prostokąt

    private var rectangular: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("DZIŚ")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    Text(missionsText)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .widgetAccentable()
                    Text("questów")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: progress)
                    .tint(.green)
                    .frame(height: 3)

                HStack(spacing: 8) {
                    Label("\(hero.streak)", systemImage: "flame.fill")
                        .font(.system(size: 10, weight: .semibold))
                    Label("\(hero.gold)", systemImage: "circle.fill")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Koło

    private var circular: some View {
        Gauge(value: progress) {
            Image(systemName: "checkmark")
        } currentValueLabel: {
            Text(missionsText)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
        }
        .gaugeStyle(.accessoryCircular)
    }

    // MARK: Jedna linia

    private var inline: some View {
        Label("\(missionsText) questów · seria \(hero.streak)", systemImage: "flame.fill")
    }
}
