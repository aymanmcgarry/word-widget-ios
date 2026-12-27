#if !canImport(StoreKit)
import Foundation

// Only for `swift test` on Linux, which has none of Apple's frameworks: just enough of them for AppModel and Says to be tested there.
// Never part of the app.

struct LocalizedStringResource: ExpressibleByStringInterpolation, Equatable {
    let text: String
    init(stringLiteral value: String) { text = value }
}

extension String {
    init(localized text: LocalizedStringResource, comment: StaticString? = nil) { self = text.text }
}

@MainActor
final class WidgetCenter {
    static let shared = WidgetCenter()
    /// How often the widgets were told to draw themselves again.
    var reloads = 0
    func reloadAllTimelines() { reloads += 1 }
}

@MainActor
final class Purchases {
    private(set) var status = PlusStatus()
    var onChange: (PlusStatus) -> Void = { _ in }
    /// What the app has asked for.
    var asked: [String] = []
    var whileAsking: () -> Void = {}
    func start() { asked.append("start") }
    func refresh() async {
        asked.append("refresh")
        whileAsking()
        onChange(status)
    }
    func pretend(_ status: PlusStatus) { self.status = status }
}
#endif
