import Foundation

/// Facts about the app that are filled in before it goes on the App Store.
enum AppInfo {
    static let name = "Aptword"
    static let group = "group.app.aptword"
    static let home = URL(string: "aptword://today")!
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// "Report a mistake" stays hidden until there is an address to write to.
    static let supportEmail: String? = nil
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
