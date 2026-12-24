import Foundation

/// A time on the wall clock where the phone is: which day, and how many minutes into it.
/// Words follow the wall clock, so flying somewhere never skips or repeats one.
struct Moment: Codable, Comparable, Hashable, Sendable {
    /// Days since January 1, 2001, on the local calendar.
    var day: Int
    var minute: Int

    init(day: Int, minute: Int = 0) { self.day = day; self.minute = minute }

    /// The start of a month.
    init(year: Int, month: Int) {
        let first = Self.calendar(.gmt).date(from: DateComponents(year: year, month: month, day: 1))!
        self.init(day: Int((first.timeIntervalSinceReferenceDate / 86_400).rounded()))
    }

    func isSameMonth(as other: Moment) -> Bool {
        let calendar = Self.calendar(.gmt)
        return calendar.isDate(date(in: .gmt), equalTo: other.date(in: .gmt), toGranularity: .month)
    }

    init(_ date: Date, in zone: TimeZone = .current) {
        let calendar = Self.calendar(zone)
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        var plain = Self.calendar(.gmt)
        plain.timeZone = .gmt
        let midnight = plain.date(from: DateComponents(year: parts.year, month: parts.month, day: parts.day))!
        day = Int((midnight.timeIntervalSinceReferenceDate / 86_400).rounded())
        minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// The real instant. A time that daylight saving skips becomes the next one that exists.
    func date(in zone: TimeZone = .current) -> Date {
        let midnight = Date(timeIntervalSinceReferenceDate: Double(day) * 86_400)
        var parts = Self.calendar(.gmt).dateComponents([.year, .month, .day], from: midnight)
        parts.hour = minute / 60
        parts.minute = minute % 60
        return Self.calendar(zone).date(from: parts)!
    }

    static func < (a: Moment, b: Moment) -> Bool { (a.day, a.minute) < (b.day, b.minute) }

    private static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}
