import WidgetKit
import SwiftUI

struct HomeHeroEntry: TimelineEntry {
    let date: Date
    let title: String
    let progress: Double
    let streak: Int
}

struct HomeHeroProvider: TimelineProvider {
    private var defaults: UserDefaults? {
        UserDefaults(suiteName: "group.pl.jarekzurawski.focusmaster")
    }

    func placeholder(in context: Context) -> HomeHeroEntry {
        HomeHeroEntry(date: Date(), title: "Twój quest na dziś", progress: 0.4, streak: 3)
    }

    func getSnapshot(in context: Context, completion: @escaping (HomeHeroEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeHeroEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        completion(Timeline(entries: [entry()], policy: .after(next)))
    }

    private func entry() -> HomeHeroEntry {
        HomeHeroEntry(
            date: Date(),
            title: defaults?.string(forKey: "hero.title") ?? "Twój quest na dziś",
            progress: defaults?.double(forKey: "hero.progress") ?? 0,
            streak: defaults?.integer(forKey: "hero.streak") ?? 0
        )
    }
}

struct HomeHeroWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HomeHeroEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DZIŚ")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(L10n.name(entry.title))
                .font(family == .systemSmall ? .subheadline.weight(.semibold) : .headline)
                .lineLimit(2)

            Spacer(minLength: 0)

            ProgressView(value: min(max(entry.progress, 0), 1))
                .tint(.accentColor)

            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                Text("\(entry.streak) dni")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            Color(.systemBackground)
        }
    }
}

struct HomeHeroWidget: Widget {
    let kind = "HomeHeroWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HomeHeroProvider()) { entry in
            HomeHeroWidgetView(entry: entry)
        }
        .configurationDisplayName("FocusMaster")
        .description("Twój dzisiejszy quest, postęp i seria dni.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
