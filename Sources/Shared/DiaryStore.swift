import Foundation

/// The one thing the app and the widgets share. The app writes it, the widgets only read it.
struct DiaryStore: @unchecked Sendable {
    let defaults: UserDefaults
    private let key = "diary"

    static let shared = DiaryStore(defaults: UserDefaults(suiteName: AppInfo.group) ?? .standard)

    func load() -> Diary? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Diary.self, from: $0) }
    }

    func save(_ diary: Diary) {
        guard let data = try? JSONEncoder().encode(diary) else { return }
        defaults.set(data, forKey: key)
    }
}
