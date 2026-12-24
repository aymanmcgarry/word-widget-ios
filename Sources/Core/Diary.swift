import Foundation

/// Which word shows when.
///
/// `past` holds what has really been shown. Everything after that is worked out from the choices
/// below, and always comes out the same, so the app and the widgets agree without talking to each
/// other. Only the app writes `past`.
struct Diary: Codable, Equatable, Sendable {
    struct Entry: Codable, Equatable, Hashable, Sendable {
        let at: Moment
        /// 0 is the level word. 1 to 3 are the extra Plus words.
        let slot: Int
        let word: String
        /// The topic an extra word was picked for.
        var topic: Topic?

        init(at: Moment, slot: Int, word: String, topic: Topic? = nil) { (self.at, self.slot, self.word, self.topic) = (at, slot, word, topic) }

        /// A topic this version doesn't know costs the topic, not the word.
        init(from decoder: Decoder) throws {
            let saved = try decoder.container(keyedBy: CodingKeys.self)
            at = try saved.decode(Moment.self, forKey: .at)
            slot = try saved.decode(Int.self, forKey: .slot)
            word = try saved.decode(String.self, forKey: .word)
            topic = try? saved.decode(Topic.self, forKey: .topic)
        }
    }

    /// 7 AM, 11 AM, 3 PM and 7 PM. The free word comes at midnight instead.
    static let plusMinutes = [7 * 60, 11 * 60, 15 * 60, 19 * 60]
    static let freeDays = 7

    /// Goes up when what is saved changes its meaning. Then `init(from:)` turns the older ones into the new kind, and a
    /// save written by the version before joins `testSavesFromEveryVersionOpen`. Saves without a number are from before 1.
    static let version = 1
    private(set) var version = Diary.version

    private(set) var level: Level
    private(set) var topics: Set<Topic> = [.work, .food, .nature]
    /// Plus words stop at this time. Nil means never had Plus.
    private(set) var plusEnds: Date?
    private(set) var past: [Entry] = []
    /// Words somebody has put a heart on, oldest first. They stay when the word leaves the last 7 days, also on free.
    private(set) var favorites: [String] = []

    init(level: Level) { self.level = level }

    /// Reads whatever is still readable: a damaged or missing part costs that part, not the whole diary.
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        let entries = ((try? saved.decode([Readable<Entry>].self, forKey: .past)) ?? []).compactMap(\.value)
        level = (try? saved.decode(Level.self, forKey: .level)) ?? .sharp
        if let names = try? saved.decode([Readable<Topic>].self, forKey: .topics) { topics = Set(names.compactMap(\.value)) }
        plusEnds = try? saved.decode(Date.self, forKey: .plusEnds)
        past = entries.sorted { ($0.at, $0.slot) < ($1.at, $1.slot) }
        favorites = ((try? saved.decode([Readable<String>].self, forKey: .favorites)) ?? []).compactMap(\.value)
    }

    private struct Readable<Value: Decodable>: Decodable {
        let value: Value?
        init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
    }

    // MARK: Reading

    func isPlus(at date: Date) -> Bool { plusEnds.map { date < $0 } ?? false }

    /// The entry on show at a moment. Before the first word's time comes, that is the first word.
    static func showing(_ entries: [Entry], at moment: Moment) -> Entry? {
        entries.last { $0.at <= moment } ?? entries.first
    }

    /// Everything shown up to now, newest first. Free keeps the last 7 days in view.
    func history(at date: Date, in zone: TimeZone = .current) -> [Entry] {
        let now = Moment(date, in: zone), all = past.reversed().filter { $0.at <= now }
        return isPlus(at: date) ? Array(all) : all.filter { $0.at.day > now.day - Self.freeDays }
    }

    /// What has been shown and what comes next, up to a date. This is what the widgets read.
    func entries(through date: Date, in zone: TimeZone = .current, words: WordList) -> [Entry] {
        var copy = self
        copy.catchUp(to: date, in: zone, words: words)
        return copy.past
    }

    /// Every word shown so far, oldest first, and then favorites from a level tried for a moment, as a table for Numbers or Excel. Also for people on free: it is their own list.
    func table(columns: [String], at date: Date, in zone: TimeZone = .current, words: WordList) -> String {
        let now = Moment(date, in: zone)
        func cells(_ word: Word) -> [String] { [word.text, word.meaning, word.example, favorites.contains(word.id) ? "♥" : ""] }
        let rows = past.filter { $0.at <= now }.compactMap { entry -> [String]? in
            guard let word = words.word(entry.word) else { return nil }
            let day = ISO8601DateFormatter.string(from: Moment(day: entry.at.day).date(in: .gmt), timeZone: .gmt, formatOptions: [.withFullDate])
            return [day, String(format: "%02d:%02d", entry.at.minute / 60, entry.at.minute % 60)] + cells(word)
        }
        let shown = Set(past.filter { $0.at <= now }.map(\.word))
        let others = favorites.filter { !shown.contains($0) }.compactMap(words.word).map { ["", ""] + cells($0) }
        // The first sign tells Excel that the file has accents in it.
        return "\u{FEFF}" + ([columns] + rows + others).map { row in
            row.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }.joined(separator: ",") + "\r\n"
        }.joined()
    }

    // MARK: Changing

    /// Puts a heart on a word, or takes it off.
    mutating func toggleFavorite(_ word: String) {
        if favorites.contains(word) { favorites.removeAll { $0 == word } } else { favorites.append(word) }
    }

    /// Deletes every word shown so far and every favorite. Words start again from the first one; the level, topics and Plus stay.
    mutating func forgetWords(at date: Date, in zone: TimeZone = .current, words: WordList) {
        past = []
        favorites = []
        catchUp(to: date, in: zone, words: words)
    }

    /// Writes down every word that has come due since the last time.
    mutating func catchUp(to date: Date, in zone: TimeZone = .current, words: WordList) {
        let now = Moment(date, in: zone)
        var picker = Picker(diary: self, words: words)
        // Days before the last one written down are closed.
        for day in (past.last?.at.day ?? now.day)...max(now.day, past.last?.at.day ?? now.day) {
            let today = past.filter { $0.at.day == day }
            for slot in 0..<Self.plusMinutes.count where !today.contains(where: { $0.slot == slot }) {
                var at = Moment(day: day, minute: Self.plusMinutes[slot])
                let hasPlus = isPlus(at: at.date(in: zone))
                if slot == 0 {
                    if !hasPlus || past.isEmpty { at.minute = 0 }
                } else if !hasPlus { continue }
                guard at <= now, let entry = picker.pick(at: at, slot: slot) else { continue }
                past.append(entry)
            }
        }
        past.sort { ($0.at, $0.slot) < ($1.at, $1.slot) }
    }

    /// A new level changes today's word right away.
    mutating func setLevel(_ new: Level, at date: Date, in zone: TimeZone = .current, words: WordList) {
        catchUp(to: date, in: zone, words: words)
        guard new != level else { return }
        level = new
        replaceToday(at: date, in: zone, words: words) { $0.slot == 0 }
    }

    /// Words already shown today stay if their topic is still on.
    mutating func setTopics(_ new: Set<Topic>, at date: Date, in zone: TimeZone = .current, words: WordList) {
        catchUp(to: date, in: zone, words: words)
        guard new != topics else { return }
        topics = new
        replaceToday(at: date, in: zone, words: words) { entry in
            entry.slot > 0 && !new.isEmpty && !(entry.topic.map(new.contains) ?? false)
        }
    }

    /// `start` is when the paid time began. If it follows straight on from the old end date, the plan
    /// simply renewed. Otherwise the days up to now were shown under the old end date.
    mutating func setPlus(from start: Date?, to end: Date?, at date: Date, in zone: TimeZone = .current, words: WordList) {
        guard end != plusEnds else { return catchUp(to: date, in: zone, words: words) }
        let renewed = plusEnds.map { old in start.map { $0 <= old.addingTimeInterval(3600) } ?? false } ?? false
        if !renewed { catchUp(to: date, in: zone, words: words) }
        plusEnds = end
        catchUp(to: date, in: zone, words: words)
    }

    private mutating func replaceToday(at date: Date, in zone: TimeZone, words: WordList, where changes: (Entry) -> Bool) {
        let today = Moment(date, in: zone).day
        let old = past.filter { $0.at.day == today && changes($0) }
        past.removeAll { $0.at.day == today && changes($0) }
        var picker = Picker(diary: self, words: words)
        for entry in old {
            if let new = picker.pick(at: entry.at, slot: entry.slot) { past.append(new) }
        }
        past.sort { ($0.at, $0.slot) < ($1.at, $1.slot) }
    }
}

/// Hands out words so that none comes back before every other word has been used.
private struct Picker {
    let level: Level, topics: Set<Topic>, words: WordList
    private var uses: [String: Int] = [:]
    /// How often the least used word has been used, for each set of lists. It only ever goes up.
    private var least: [Int: Int] = [:]

    init(diary: Diary, words: WordList) {
        (level, topics) = (diary.level, diary.topics)
        self.words = words
        for entry in diary.past where words.word(entry.word) != nil { uses[entry.word, default: 0] += 1 }
    }

    mutating func pick(at: Moment, slot: Int) -> Diary.Entry? {
        let words = words, open = Topic.lasting + Topic.monthly
        let levelLists = ([level] + level.next).map { (nil as Topic?, words.levels[$0] ?? []) }
        func topicLists(_ topics: [Topic]) -> [(Topic?, [Word])] { topics.map { ($0, words.topics[$0] ?? []) } }
        var lists: [(Topic?, [Word])]
        if slot == 0 {
            // The free word. Monthly topics are for Plus, so it leaves them alone.
            lists = levelLists + topicLists(Topic.lasting)
        } else {
            // Three words a day, taking turns through the chosen topics.
            let picked = open.filter(topics.contains), chosen = picked.isEmpty ? open : picked
            let first = (at.day * 3 + slot - 1) % chosen.count
            lists = topicLists(Array(chosen[first...] + chosen[..<first]))
            lists += topicLists(open.filter { !chosen.contains($0) }) + levelLists
        }
        guard lists.contains(where: { !$0.1.isEmpty }) else { return nil }
        let kind = min(slot, 1)
        var times = least[kind, default: 0]
        while true {
            for (topic, list) in lists {
                guard let word = list.first(where: { uses[$0.id, default: 0] == times }) else { continue }
                least[kind] = times
                uses[word.id, default: 0] += 1
                return Diary.Entry(at: at, slot: slot, word: word.id, topic: topic)
            }
            times += 1
        }
    }
}
