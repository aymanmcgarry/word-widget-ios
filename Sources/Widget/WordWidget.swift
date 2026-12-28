import SwiftUI
import WidgetKit

/// What it shows and when is in Sources/Shared/WidgetTimeline.swift, where the tests can reach it.
@main
struct WordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "word", provider: WordProvider()) { WordWidgetView(entry: $0) }
            .configurationDisplayName("Word and meaning")
            .description("A new word every day, and a question in the evening.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}
