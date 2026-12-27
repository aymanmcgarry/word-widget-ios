import Foundation
#if canImport(WidgetKit)
import WidgetKit

extension WordTime: TimelineEntry {}
#endif

/// One step of a widget's day: from this time on, show this word, or ask what it means.
struct WordTime: Equatable {
    let date: Date
    /// Nil until a level has been picked in the app.
    let word: Word?
    var entry: Diary.Entry?
    /// In the evening the meaning goes and the word comes back as a question. A tap opens the app with the answer.
    var asks = false

    /// 8 PM. The question stays until midnight.
    static let eveningMinute = 20 * 60

    /// Days a widget has ready: enough to keep going when the iPhone puts off refreshing for a while.
    static let daysAhead = 14.0
    /// Asking again within a day picks up a plan that renewed or ended.
    static func nextLook(after now: Date) -> Date { now.addingTimeInterval(20 * 3600) }

    /// What a widget shows while the iPhone waits for the rest. In the list of widgets it shows what it is for, whatever the
    /// hour, and before a level has been picked.
    static func snapshot(of shown: WordTime?, at now: Date, isPreview: Bool, sample: Word) -> WordTime {
        guard var shown, shown.word != nil else { return WordTime(date: now, word: isPreview ? sample : nil) }
        if isPreview { shown.asks = false }
        return shown
    }

    /// What a widget shows, from what the app saved and what Apple says about Plus.
    static func list(in store: DiaryStore, plusFrom start: Date?, to end: Date?, from now: Date, days: Double, in zone: TimeZone = .current, words: WordList) -> [WordTime] {
        guard var diary = store.load() else { return [WordTime(date: now, word: nil)] }
        diary.setPlus(from: start, to: end, at: now, in: zone, words: words)
        return list(diary, from: now, days: days, asks: store.asksInTheEvening, in: zone, words: words)
    }

    static func list(_ diary: Diary, from now: Date, days: Double, asks: Bool = true, in zone: TimeZone = .current, words: WordList) -> [WordTime] {
        let last = now.addingTimeInterval(days * 86_400), entries = diary.entries(through: last, in: zone, words: words)
        let start = Moment(now, in: zone), end = Moment(last, in: zone)
        func time(_ date: Date, _ moment: Moment) -> WordTime {
            let entry = Diary.showing(entries, at: moment)
            return WordTime(date: date, word: entry.flatMap { words.word($0.word) }, entry: entry, asks: asks && entry != nil && moment.minute >= eveningMinute)
        }
        var changes = Set(entries.map(\.at))
        if asks {
            for day in start.day...end.day { changes.formUnion([Moment(day: day, minute: eveningMinute), Moment(day: day + 1)]) }
        }
        return changes.filter { $0 > start && $0 <= end }.sorted().reduce(into: [time(now, start)]) { times, moment in
            let next = time(moment.date(in: zone), moment)
            if next.entry != times.last?.entry || next.asks != times.last?.asks { times.append(next) }
        }
    }
}
