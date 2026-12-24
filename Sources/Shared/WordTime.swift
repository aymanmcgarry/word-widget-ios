import WidgetKit

/// One step of a widget's day: from this time on, show this word.
struct WordTime: TimelineEntry, Equatable {
    let date: Date
    /// Nil until a level has been picked in the app.
    let word: Word?

    static func list(_ diary: Diary, from now: Date, days: Double, words: WordList) -> [WordTime] {
        let entries = diary.entries(through: now.addingTimeInterval(days * 86_400), words: words), moment = Moment(now)
        let first = WordTime(date: now, word: Diary.showing(entries, at: moment).flatMap { words.word($0.word) })
        return [first] + entries.filter { $0.at > moment }.map { WordTime(date: $0.at.date(), word: words.word($0.word)) }
    }
}
