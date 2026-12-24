import Foundation
#if canImport(WidgetKit)
import WidgetKit

extension WordTime: TimelineEntry {}
#endif

/// One step of a widget's day: from this time on, show this word.
struct WordTime: Equatable {
    let date: Date
    /// Nil until a level has been picked in the app.
    let word: Word?
    var entry: Diary.Entry?

    static func list(_ diary: Diary, from now: Date, days: Double, words: WordList) -> [WordTime] {
        let entries = diary.entries(through: now.addingTimeInterval(days * 86_400), words: words), moment = Moment(now)
        let showing = Diary.showing(entries, at: moment)
        let first = WordTime(date: now, word: showing.flatMap { words.word($0.word) }, entry: showing)
        return [first] + entries.filter { $0.at > moment }.map { WordTime(date: $0.at.date(), word: words.word($0.word), entry: $0) }
    }
}
