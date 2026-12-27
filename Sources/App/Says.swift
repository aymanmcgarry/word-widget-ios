import Foundation

// What the screens say and show when that depends on something: the plan, a count, a date. It is all here and not in the
// screens, so that `swift test` can read it in seconds and `ci/break_lines.py` can break every line of it.
// `locale` is always the iPhone's own, except in tests.

// MARK: Dates

extension Moment {
    /// "Friday, December 25"
    func longDay(in locale: Locale = .current) -> String { date().formatted(.dateTime.weekday(.wide).month(.wide).day().locale(locale)) }
}

extension Diary.Entry {
    /// "Today", "Thu 24", then "Dec 3", and the hour when a day has more than one word. After most of a year, "Dec 3, 2026".
    func when(today: Int, isBusyDay: Bool, in locale: Locale = .current) -> String {
        let date = at.date(), style = Date.FormatStyle.dateTime.locale(locale)
        if at.day <= today - 330 { return date.formatted(style.month(.abbreviated).day().year()) }
        let day = at.day == today ? String(localized: "Today")
            : at.day > today - 7 ? "\(date.formatted(style.weekday(.abbreviated))) \(date.formatted(style.day()))"
            : date.formatted(style.month(.abbreviated).day())
        guard isBusyDay, at.minute > 0 else { return day }
        // "7 PM", but "19:00": a bare 19 doesn't say it is a time.
        let hasHalves = [.oneToTwelve, .zeroToEleven].contains(locale.hourCycle)
        return "\(day)\(AppLanguage.isArabic ? "،" : ",") \(date.formatted(hasHalves ? style.hour() : style.hour().minute()))"
    }
}

extension AppModel {
    struct PastRow: Hashable { let entry: Diary.Entry, when: String }

    func pastRows(in locale: Locale = .current) -> [PastRow] {
        let today = Moment(Clock.now).day, words = Dictionary(grouping: history, by: \.at.day).mapValues(\.count)
        return history.map { PastRow(entry: $0, when: $0.when(today: today, isBusyDay: words[$0.at.day, default: 0] > 1, in: locale)) }
    }

    /// Everything somebody has met, also on free, as a file.
    func export() -> String {
        let columns = [String(localized: "Date"), String(localized: "Time"), String(localized: "Word"), String(localized: "Meaning"), String(localized: "Example"), String(localized: "Favorite")]
        return diary?.table(columns: columns, at: Clock.now, words: words) ?? ""
    }
}

// MARK: Paying

/// How a purchase went.
enum BuyOutcome: Equatable {
    case bought, cancelled, waiting, notCharged, unconfirmed

    /// Nothing for the two that somebody chose, and none for a failed payment, which has a card of its own.
    var message: LocalizedStringResource? {
        switch self {
        case .waiting: "This is waiting for approval. Plus turns on by itself as soon as it’s approved."
        case .unconfirmed: "Apple couldn’t confirm this purchase, so Plus is not on yet. Tap Restore in a minute."
        case .bought, .cancelled, .notCharged: nil
        }
    }
}

extension PlusStatus.Plan {
    func button(price: String?) -> LocalizedStringResource {
        guard let price else { return "Subscribe" }
        return self == .monthly ? "Subscribe for \(price) a month" : "Subscribe for \(price) a year"
    }

    func terms(price: String?) -> LocalizedStringResource {
        guard let price else { return "Your free word a day carries on either way." }
        return self == .monthly ? "\(price) charged today. Renews every month at \(price) until you cancel, any time, in Settings."
            : "\(price) charged today. Renews every year at \(price) until you cancel, any time, in Settings."
    }
}

extension PlusStatus {
    /// What the Plus page says about the plan. Nil when there is none.
    func sentence(in locale: Locale = .current) -> LocalizedStringResource? {
        guard let plan, let end else { return nil }
        if paymentFailed && renews { return "Your last payment didn’t go through. Plus stays on while Apple tries again." }
        // "March 10" stays on one line.
        let until = end.formatted(.dateTime.month(.wide).day().year().locale(locale)).replacing(" ", with: String(UnicodeScalar(UInt8(0xA0))), maxReplacements: 1)
        // Whole sentences, because other languages order the words differently.
        switch (plan, next, renews) {
        case (.monthly, .yearly, true): return "Your monthly plan changes to yearly on \(until)."
        case (.yearly, .monthly, true): return "Your yearly plan changes to monthly on \(until)."
        case (.yearly, _, true): return "Your yearly plan renews on \(until)."
        case (.yearly, _, false): return "Your yearly plan is canceled. Plus stays on until \(until)."
        case (.monthly, _, true): return "Your monthly plan renews on \(until)."
        case (.monthly, _, false): return "Your monthly plan is canceled. Plus stays on until \(until)."
        }
    }

    /// After a tap on Restore.
    var restoreAnswer: LocalizedStringResource { isOn ? "Plus is on." : "No purchase was found for this Apple Account." }

    /// What Plus gives, on the page of somebody who has it.
    static var parts: [String] {
        // "3 PM" stays on one line.
        [String(localized: "New words at 7 AM, 11 AM, 3 PM and 7 PM").replacingOccurrences(of: " AM", with: "\u{A0}AM").replacingOccurrences(of: " PM", with: "\u{A0}PM"),
         String(localized: "\(Topic.allCases.count) topics to pick from"), String(localized: "A new topic in every monthly update"), String(localized: "Every past word, kept")]
    }
}

extension AppModel {
    /// The plan can run out while the Plus page is open.
    var plusHeading: LocalizedStringResource { isPlus ? "Plus is on" : "Plus has ended" }
    func plusSentence(in locale: Locale = .current) -> LocalizedStringResource? {
        isPlus ? purchases.status.sentence(in: locale) : "You are back to one free word a day. Your topics and past words are saved if you return."
    }
}

// MARK: Settings

extension AppModel {
    func plusValue(in locale: Locale = .current) -> LocalizedStringResource {
        let status = purchases.status
        guard isPlus else { return "See what it adds" }
        guard let end = status.end, !(status.paymentFailed && status.renews) else { return "On" }
        let day = end.formatted(.dateTime.month(.abbreviated).day().locale(locale))
        return status.renews ? "On, renews \(day)" : "On, ends \(day)"
    }

    var topicsValue: LocalizedStringResource {
        guard isPlus else { return "Plus" }
        return topics.isEmpty ? "All" : "\(topics.count) on"
    }

    var wordsADayValue: LocalizedStringResource { isPlus ? "\(4.formatted())" : "1, or 4 with Plus" }
    var favoritesValue: LocalizedStringResource? { favorites.isEmpty ? nil : "\(favorites.count.formatted())" }
    var eveningValue: LocalizedStringResource { asksInTheEvening ? "On" : "Off" }
    var aboutHeading: LocalizedStringResource { "\(words.count.formatted()) real words,\neach one checked" }
}

// MARK: Topics

extension Topic {
    /// The newest one first.
    static func onShow(monthly: [Topic] = Topic.monthly) -> [Topic] { monthly.reversed() + lasting }
}

extension AppModel {
    /// Three real words from a topic, before any talk of paying.
    func samples(of topic: Topic) -> [Word] { Array((words.topics[topic] ?? []).prefix(3)) }
    private func count(_ topic: Topic) -> Int { words.topics[topic]?.count ?? 0 }
    func promise(of topic: Topic) -> LocalizedStringResource { "\(count(topic)) \(topic.inSentence) words come with Plus." }
    func news(of topic: Topic) -> LocalizedStringResource { "\(count(topic)) new words. Add it to your topics?" }

    var topicsHeading: LocalizedStringResource { isPlus ? "Pick your topics" : "Choose what your\nwords are about" }
    func topicsNote(picked: Set<Topic>) -> LocalizedStringResource {
        if !isPlus { return "Tap a topic to see 3 of its words first." }
        return picked.isEmpty ? "With no topic picked, the other 3 words come from all of them."
            : "Your level word still comes every morning. The other 3 come from these topics."
    }

    /// What VoiceOver reads on a topic's tile.
    func tileLabel(_ topic: Topic) -> LocalizedStringResource {
        switch (topic == newestTopic, isPlus) {
        case (false, true): "\(topic.name)"
        case (true, true): "\(topic.name), new"
        case (false, false): "\(topic.name), comes with Plus"
        case (true, false): "\(topic.name), new, comes with Plus"
        }
    }
}

// MARK: Words

extension Word {
    /// What somebody sends to a friend.
    var shared: String { "\(text): \(meaning)\n\(example)" }
}

extension AppModel {
    func heartLabel(_ word: Word) -> LocalizedStringResource { isFavorite(word) ? "Remove \(word.text) from favorites" : "Add \(word.text) to favorites" }
}

extension WordTime {
    /// "8:00 PM", or "20:00" where people count to 24.
    static func evening(in locale: Locale = .current) -> String {
        Moment(day: 0, minute: eveningMinute).date().formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale))
    }
}
