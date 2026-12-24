import Foundation

/// The one thing the app and the widgets share. The app writes it, the widgets only read it.
struct DiaryStore: @unchecked Sendable {
    let defaults: UserDefaults
    private let key = "diary", unreadable = "diaryUnreadable"

    static let shared = DiaryStore(defaults: UserDefaults(suiteName: AppInfo.group) ?? .standard)

    func load() -> Diary? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Diary.self, from: $0) }
    }

    /// Puts a save that can't be read aside before a new one takes its place, so that a later version can still rescue it.
    func keepUnreadable() {
        guard let data = defaults.data(forKey: key), load() == nil else { return }
        defaults.set(data, forKey: unreadable)
    }

    func forgetUnreadable() { defaults.removeObject(forKey: unreadable) }

    func save(_ diary: Diary) {
        guard let data = try? JSONEncoder().encode(diary) else { return }
        defaults.set(data, forKey: key)
    }
}
