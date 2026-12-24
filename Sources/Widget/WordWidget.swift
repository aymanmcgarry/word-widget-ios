import SwiftUI
import WidgetKit

@main
struct WordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "word", provider: WordProvider()) { WordWidgetView(entry: $0) }
            .configurationDisplayName("Word and meaning")
            .description("A new word every day, and a question in the evening.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}

struct WordProvider: TimelineProvider {
    /// Enough to keep going when the iPhone puts off refreshing for a while.
    private static let daysAhead = 14.0

    func placeholder(in context: Context) -> WordTime { WordTime(date: .now, word: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (WordTime) -> Void) {
        let preview = context.isPreview
        Task {
            var now = await Self.times(from: .now, days: 0).first
            // The gallery shows what the widget is for, whatever the hour.
            if preview { now?.asks = false }
            completion(now?.word == nil && preview ? WordTime(date: .now, word: Self.sample) : now ?? WordTime(date: .now, word: nil))
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<WordTime>) -> Void) {
        Task {
            let times = await Self.times(from: .now, days: Self.daysAhead)
            // Asking again within a day picks up a plan that renewed or ended.
            completion(Timeline(entries: times, policy: .after(.now.addingTimeInterval(20 * 3600))))
        }
    }

    static var sample: Word { WordList.bundled.word("luminous") ?? WordList.bundled.levels[.sharp]![0] }

    static func times(from now: Date, days: Double) async -> [WordTime] {
        guard var diary = DiaryStore.shared.load() else { return [WordTime(date: now, word: nil)] }
        let plus = await PlusStatus.current(now: now)
        diary.setPlus(from: plus.start, to: plus.end, at: now, words: .bundled)
        #if DEBUG
        if let time = DiaryStore.shared.defaults.string(forKey: "pictureTime") {
            return WordTime.list(diary, from: now, days: 0, words: .bundled).map { WordTime(date: $0.date, word: $0.word, entry: $0.entry, asks: time == "night") }
        }
        #endif
        return WordTime.list(diary, from: now, days: days, asks: DiaryStore.shared.asksInTheEvening, words: .bundled)
    }
}

struct WordWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WordTime

    var body: some View {
        content
            .containerBackground(for: .widget) { GlowView(glow: Glow.mood(entry.word?.mood ?? "")) }
            .widgetURL(AppInfo.link(to: entry.entry))
    }

    @ViewBuilder private var content: some View {
        if let word = entry.word {
            switch family {
            case .accessoryInline: if entry.asks { Text("\(word.text): what does it mean?") } else { Text("\(word.text): \(word.meaning)") }
            case .accessoryRectangular: LockFace(word: word, asks: entry.asks)
            case .systemSmall: HomeFace(word: word, size: .small, asks: entry.asks)
            case .systemLarge: HomeFace(word: word, size: .large, asks: entry.asks)
            default: HomeFace(word: word, size: .medium, asks: entry.asks)
            }
        } else {
            Text("Open \(AppInfo.name) to pick your level").font(.soraFixed(15, .semibold)).foregroundStyle(.white)
        }
    }
}
