import Foundation

/// One entry of words.json. The short keys keep the file small.
struct Word: Codable, Equatable, Identifiable, Hashable, Sendable {
    enum Part: String, Codable, Sendable {
        case adjective = "a", noun = "n", verb = "v", adverb = "d"
    }

    let text: String, part: Part, say: String, meaning: String, example: String, mood: String

    var id: String { text }

    enum CodingKeys: String, CodingKey {
        case text = "w", part = "p", say = "s", meaning = "m", example = "e", mood = "g"
    }
}

enum Level: String, Codable, CaseIterable, Identifiable, Sendable {
    case familiar, sharp, rare

    var id: String { rawValue }

    /// Where the daily word comes from once this level is used up.
    var next: [Level] {
        switch self {
        case .familiar: [.sharp, .rare]
        case .sharp: [.rare, .familiar]
        case .rare: [.sharp, .familiar]
        }
    }
}

enum Topic: String, Codable, CaseIterable, Identifiable, Sendable {
    case work, people, feelings, debate, food, nature, arts, exams
    case money, romance, weather, travel, law, sea

    /// The ones that are there from the start.
    static let lasting: [Topic] = [.work, .people, .feelings, .debate, .food, .nature, .arts, .exams]

    /// One new topic for Plus on the first of every month. They ship ahead of time, so never let the list run
    /// out: add the next ones here and in words/ at least two months before the last one opens.
    static let months: [Opening] = [
        Opening(topic: .money, opens: Moment(year: 2027, month: 1)), Opening(topic: .romance, opens: Moment(year: 2027, month: 2)),
        Opening(topic: .weather, opens: Moment(year: 2027, month: 3)), Opening(topic: .travel, opens: Moment(year: 2027, month: 4)),
        Opening(topic: .law, opens: Moment(year: 2027, month: 5)), Opening(topic: .sea, opens: Moment(year: 2027, month: 6)),
    ]

    struct Opening: Hashable, Sendable {
        let topic: Topic, opens: Moment
    }

    /// Everything that can be picked on a day.
    static func open(on day: Int) -> [Topic] { lasting + months.filter { $0.opens.day <= day }.map(\.topic) }

    /// The topic that opened this month, if there is one.
    static func new(at moment: Moment) -> Topic? {
        months.last { $0.opens <= moment }.flatMap { $0.opens.isSameMonth(as: moment) ? $0.topic : nil }
    }

    static func coming(after moment: Moment) -> [Opening] { months.filter { $0.opens > moment } }

    var id: String { rawValue }
}

/// All the words, in the order they are handed out.
struct WordList: Sendable {
    let levels: [Level: [Word]], topics: [Topic: [Word]]
    private let byID: [String: Word]

    init(levels: [Level: [Word]], topics: [Topic: [Word]]) {
        self.levels = levels
        self.topics = topics
        byID = Dictionary((Array(levels.values.joined()) + Array(topics.values.joined())).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// `meanings` and `sounds` are for people learning English: what each word means in their language, and how to say
    /// it in the signs their dictionaries use. The word and its example stay in English.
    init(json: Data, meanings: [String: String] = [:], sounds: [String: String] = [:]) throws {
        let lists = try JSONDecoder().decode([String: [Word]].self, from: json).mapValues { list in
            list.map { Word(text: $0.text, part: $0.part, say: sounds[$0.text] ?? $0.say, meaning: meanings[$0.text] ?? $0.meaning, example: $0.example, mood: $0.mood) }
        }
        self.init(levels: Dictionary(uniqueKeysWithValues: Level.allCases.map { ($0, lists[$0.rawValue] ?? []) }),
                  topics: Dictionary(uniqueKeysWithValues: Topic.allCases.map { ($0, lists[$0.rawValue] ?? []) }))
    }

    var count: Int { byID.count }
    /// Without the topics that open later.
    func count(on day: Int) -> Int { count - Topic.coming(after: Moment(day: day)).reduce(0) { $0 + (topics[$1.topic]?.count ?? 0) } }
    var all: [Word] { Array(byID.values) }
    func word(_ id: String) -> Word? { byID[id] }

    /// Read once. The file ships inside both the app and the widget.
    static let bundled: WordList = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        func read(_ name: String) -> Data? { bundle.url(forResource: name, withExtension: "json").flatMap { try? Data(contentsOf: $0) } }
        func pairs(_ name: String) -> [String: String]? { read(name).flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } }
        // In English, and in any version that ships without other languages, there is no such file.
        let meanings = pairs("meanings-\(bundle.preferredLocalizations.first ?? "en")")
        guard let data = read("words"),
              let list = try? WordList(json: data, meanings: meanings ?? [:], sounds: meanings == nil ? [:] : pairs("sounds") ?? [:]) else {
            fatalError("words.json is missing or damaged")
        }
        return list
    }()
}
