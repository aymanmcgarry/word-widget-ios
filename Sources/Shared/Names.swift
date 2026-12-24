import Foundation

// The names people read. They live apart from the rules, so that they can be translated.

extension Word.Part {
    var name: String {
        switch self {
        case .adjective: String(localized: "adjective")
        case .noun: String(localized: "noun")
        case .verb: String(localized: "verb")
        case .adverb: String(localized: "adverb")
        }
    }
}

extension Level {
    var name: String {
        switch self {
        case .familiar: String(localized: "Familiar", comment: "A level: words you half know")
        case .sharp: String(localized: "Sharp", comment: "A level: words worth using more")
        case .rare: String(localized: "Rare", comment: "A level: words few people use")
        }
    }

    var about: String {
        switch self {
        case .familiar: String(localized: "Words you half know")
        case .sharp: String(localized: "Words worth using more")
        case .rare: String(localized: "Words few people use")
        }
    }
}

extension Topic {
    var name: String {
        switch self {
        case .work: String(localized: "Work", comment: "A topic")
        case .people: String(localized: "People", comment: "A topic")
        case .feelings: String(localized: "Feelings", comment: "A topic")
        case .debate: String(localized: "Debate", comment: "A topic")
        case .food: String(localized: "Food", comment: "A topic")
        case .nature: String(localized: "Nature", comment: "A topic")
        case .arts: String(localized: "Arts", comment: "A topic")
        case .exams: String(localized: "Exams", comment: "A topic")
        case .money: String(localized: "Money", comment: "A topic")
        case .romance: String(localized: "Romance", comment: "A topic")
        case .weather: String(localized: "Weather", comment: "A topic")
        case .travel: String(localized: "Travel", comment: "A topic")
        case .law: String(localized: "Law", comment: "A topic")
        case .sea: String(localized: "Sea", comment: "A topic")
        }
    }

    /// As in "120 food words".
    var inSentence: String { self == .exams ? String(localized: "exam", comment: "As in: 120 exam words") : name.localizedLowercase }
}
