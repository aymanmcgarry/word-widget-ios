import Foundation

/// One entry of words.json. The short keys keep the file small.
struct Word: Codable, Equatable, Identifiable, Hashable, Sendable {
    enum Part: String, Codable, Sendable {
        case adjective = "a", noun = "n", verb = "v", adverb = "d"

        var name: String {
            switch self {
            case .adjective: "adjective"
            case .noun: "noun"
            case .verb: "verb"
            case .adverb: "adverb"
            }
        }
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
    var name: String { rawValue.capitalized }

    var about: String {
        switch self {
        case .familiar: "Words you half know"
        case .sharp: "Words worth using more"
        case .rare: "Words few people use"
        }
    }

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
    var name: String { rawValue.capitalized }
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

    init(json: Data) throws {
        let lists = try JSONDecoder().decode([String: [Word]].self, from: json)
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
        guard let url = bundle.url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url), let list = try? WordList(json: data) else {
            fatalError("words.json is missing or damaged")
        }
        return list
    }()
}
