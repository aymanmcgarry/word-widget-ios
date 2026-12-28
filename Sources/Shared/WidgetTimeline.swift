import SwiftUI
import WidgetKit

/// Hands the iPhone what the widgets show from now on. The functions with `at` do all of it, so that the tests can ask them too.
struct WordProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordTime { WordTime(date: .now, word: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (WordTime) -> Void) {
        let isPreview = context.isPreview
        Task { completion(await Self.snapshot(at: .now, isPreview: isPreview)) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<WordTime>) -> Void) {
        Task { completion(await Self.timeline(at: .now)) }
    }

    static var sample: Word { WordList.bundled.word("luminous") ?? WordList.bundled.levels[.sharp]![0] }

    static func snapshot(at now: Date, isPreview: Bool, in store: DiaryStore = .shared, plus: PlusStatus? = nil) async -> WordTime {
        WordTime.snapshot(of: await times(from: now, days: 0, in: store, plus: plus).first, at: now, isPreview: isPreview, sample: sample)
    }

    static func timeline(at now: Date, in store: DiaryStore = .shared, plus: PlusStatus? = nil) async -> sending Timeline<WordTime> {
        Timeline(entries: await times(from: now, days: WordTime.daysAhead, in: store, plus: plus), policy: .after(WordTime.nextLook(after: now)))
    }

    /// Without `plus`, Apple is asked.
    private static func times(from now: Date, days: Double, in store: DiaryStore, plus known: PlusStatus?) async -> [WordTime] {
        let plus: PlusStatus
        if let known { plus = known } else { plus = await PlusStatus.current(now: now) }
        #if DEBUG
        if let time = store.defaults.string(forKey: "pictureTime") {
            return WordTime.list(in: store, plusFrom: plus.start, to: plus.end, from: now, days: 0, words: .bundled)
                .map { WordTime(date: $0.date, word: $0.word, entry: $0.entry, asks: time == "night" && $0.word != nil) }
        }
        #endif
        return WordTime.list(in: store, plusFrom: plus.start, to: plus.end, from: now, days: days, words: .bundled)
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
            case .accessoryInline: Text(Self.line(word, asks: entry.asks))
            case .accessoryRectangular: LockFace(word: word, asks: entry.asks)
            default: HomeFace(word: word, size: Self.size(family), asks: entry.asks)
            }
        } else {
            Text("Open \(AppInfo.name) to pick your level").font(.soraFixed(15, .semibold)).foregroundStyle(.white)
        }
    }

    /// The one line above the clock on the Lock Screen.
    static func line(_ word: Word, asks: Bool) -> LocalizedStringResource {
        asks ? "\(word.text): what does it mean?" : "\(word.text): \(word.meaning)"
    }

    static func size(_ family: WidgetFamily) -> HomeFace.Size {
        switch family {
        case .systemSmall: .small
        case .systemLarge: .large
        default: .medium
        }
    }
}
