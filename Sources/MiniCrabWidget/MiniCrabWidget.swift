import SwiftUI
import WidgetKit
import MiniCrabCore
import MiniCrabWidgetUI

struct Entry: TimelineEntry { let date: Date; let data: WidgetData? }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), data: nil) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: Date(), data: WidgetData.load())) }
    /// The app asks for a reload when something changes; the date is the fallback.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: Date(), data: WidgetData.load())], policy: .after(Date().addingTimeInterval(900))))
    }
}

struct Face: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry
    var body: some View {
        WidgetCard(data: entry.data, wide: family == .systemMedium).containerBackground(for: .widget) { WidgetCard.background }
    }
}

@main
struct MiniCrabWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "limits", provider: Provider()) { Face(entry: $0) }
            .configurationDisplayName("Mini Crab")
            .description("Your Claude limits, with Clawd.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
