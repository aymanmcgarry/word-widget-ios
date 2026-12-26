import Foundation

// Dates and sentences that say what somebody has paid for or read. They are apart from the screens so that tests can read them.

extension PlusStatus {
    /// What the Plus page says about the plan. Nil when there is none.
    var sentence: LocalizedStringResource? {
        guard let plan, let end else { return nil }
        if paymentFailed && renews { return "Your last payment didn’t go through. Plus stays on while Apple tries again." }
        // "March 10" stays on one line.
        let until = end.formatted(.dateTime.month(.wide).day().year()).replacing(" ", with: String(UnicodeScalar(UInt8(0xA0))), maxReplacements: 1)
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
}

extension AppModel {
    /// The end of the Plus row in Settings.
    var plusValue: LocalizedStringResource {
        let status = purchases.status
        guard isPlus else { return "See what it adds" }
        guard let end = status.end, !(status.paymentFailed && status.renews) else { return "On" }
        let day = end.formatted(.dateTime.month(.abbreviated).day())
        return status.renews ? "On, renews \(day)" : "On, ends \(day)"
    }

    var topicsValue: LocalizedStringResource {
        guard isPlus else { return "Plus" }
        return topics.isEmpty ? "All" : "\(topics.count) on"
    }

    var wordsADayValue: LocalizedStringResource { isPlus ? "\(4.formatted())" : "1, or 4 with Plus" }
}

extension Diary.Entry {
    /// "Today", "Thu 24", then "Dec 3", and the hour when a day has more than one word. After most of a year, "Dec 3, 2026".
    func when(today: Int, isBusyDay: Bool) -> String {
        let date = at.date()
        if at.day <= today - 330 { return date.formatted(.dateTime.month(.abbreviated).day().year()) }
        let day = at.day == today ? String(localized: "Today")
            : at.day > today - 7 ? "\(date.formatted(.dateTime.weekday(.abbreviated))) \(date.formatted(.dateTime.day()))"
            : date.formatted(.dateTime.month(.abbreviated).day())
        guard isBusyDay, at.minute > 0 else { return day }
        // "7 PM", but "19:00": a bare 19 doesn't say it is a time.
        let hasHalves = [.oneToTwelve, .zeroToEleven].contains(Locale.current.hourCycle)
        return "\(day)\(AppLanguage.isArabic ? "،" : ",") \(date.formatted(hasHalves ? .dateTime.hour() : .dateTime.hour().minute()))"
    }
}
