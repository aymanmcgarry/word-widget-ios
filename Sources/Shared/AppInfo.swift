import Foundation

/// Facts about the app that are filled in before it goes on the App Store.
enum AppInfo {
    static let name = "Aptword"
    static let group = "group.app.aptword"
    static let scheme = "aptword"
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// "Report a mistake" stays hidden until there is an address to write to.
    static let supportEmail: String? = nil

    /// What a widget opens: the word it was showing, which may be older than the app's if the iPhone was slow to change it.
    static func link(to entry: Diary.Entry?) -> URL {
        URL(string: entry.map { "\(scheme)://word/\($0.at.day)/\($0.slot)" } ?? "\(scheme)://today")!
    }

    static func entry(for link: URL, in past: [Diary.Entry]) -> Diary.Entry? {
        let numbers = link.pathComponents.compactMap(Int.init)
        guard link.scheme == scheme, numbers.count == 2 else { return nil }
        return past.last { $0.at.day == numbers[0] && $0.slot == numbers[1] }
    }
}

/// The time, which a debug build can pin so that a screen always looks the same.
enum Clock {
    #if DEBUG
    nonisolated(unsafe) static var pinned: Date?
    static var now: Date { pinned ?? .now }
    #else
    static var now: Date { .now }
    #endif
}
