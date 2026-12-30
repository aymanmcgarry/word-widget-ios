import Foundation

/// Facts about the app, and its pages on the web.
enum AppInfo {
    static let name = "Duskword"
    static let group = "group.app.duskword"
    static let scheme = "duskword"
    static let terms = URL(string: "https://jobcatcherapp.com/terms")!
    /// The app's own Privacy screen says the same. Change both together.
    static let privacy = URL(string: "https://jobcatcherapp.com/privacy/duskword")!
    static let support = URL(string: "https://jobcatcherapp.com/support/duskword")!
    /// Apple's own list of subscriptions, for when its page doesn't come up inside the app.
    static let plans = URL(string: "https://apps.apple.com/account/subscriptions")!
    static let email = "inquiries@jobcatcherapp.com"
    static let reportMistake = URL(string: "mailto:\(email)?subject=Mistake%20in%20a%20Duskword%20word")!
    static let feedback = URL(string: "mailto:\(email)?subject=Duskword%20feedback")!

    /// What a widget opens: the word it was showing, which may be older than the app's if the iPhone was slow to change it.
    static func link(to entry: Diary.Entry?) -> URL {
        URL(string: entry.map { "\(scheme)://word/\($0.at.day)/\($0.slot)" } ?? "\(scheme)://today")!
    }

    static func entry(for link: URL, in past: [Diary.Entry]) -> Diary.Entry? {
        let numbers = link.pathComponents.compactMap(Int.init)
        guard numbers.count == 2 else { return nil }
        return past.last { $0.at.day == numbers[0] && $0.slot == numbers[1] }
    }
}

/// The time, which a debug build can pin so that a screen always looks the same.
enum Clock {
    #if DEBUG
    nonisolated(unsafe) static var pinned: Date?
    /// `-daysAhead 1` opens the app as if it were tomorrow.
    /// `-secondsToMidnight 60` opens it a minute before midnight, and from there the clock runs on.
    private static let shift: Double = {
        let days = UserDefaults.standard.double(forKey: "daysAhead") * 86_400, left = UserDefaults.standard.double(forKey: "secondsToMidnight")
        guard left > 0 else { return days }
        let now = Date.now.addingTimeInterval(days)
        return days + Moment(day: Moment(now).day + 1).date().timeIntervalSince(now) - left
    }()
    static var now: Date { pinned ?? .now.addingTimeInterval(shift) }
    #else
    static var now: Date { .now }
    #endif
}
