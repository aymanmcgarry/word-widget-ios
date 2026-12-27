import Foundation

/// What this person has paid for. The widgets ask too, so a plan that renews keeps its four words even if the app is not opened.
struct PlusStatus: Equatable, Sendable {
    enum Plan: String, CaseIterable, Sendable {
        case monthly, yearly
        var id: String { "duskword.plus.\(rawValue)" }
    }

    var plan: Plan?
    var start: Date?
    /// For a plan that is over, the time it ended.
    var end: Date?
    var renews = false
    /// The other plan, when that one takes over at the next renewal.
    var next: Plan?
    /// Apple couldn't take the payment and keeps the plan on for some days while it tries again.
    var paymentFailed = false

    var isOn: Bool { plan != nil }

    /// The newest purchase of one plan, as Apple tells it.
    struct Purchase {
        /// Apple's numbers. It names 1 to 5. On iOS 27 a purchase that a parent refused has 0.
        enum State: Int { case refused, subscribed, expired, retryingPayment, graceDays, revoked }

        var plan: Plan
        var date: Date
        var end: Date?
        /// Apple lists it among the things that are paid for.
        var isListed = true
        var refunded: Date?
        /// Swapped for the other plan, which has the real dates.
        var isSwapped = false
        /// Nil when Apple can't be asked.
        var state: State?
        var willRenew = true
        var nextPlan: Plan?
    }

    /// Both plans are in one group at Apple, so only one of them can be on at a time.
    static func from(_ purchases: [Purchase], now: Date) -> PlusStatus {
        var over = PlusStatus(), on: [Purchase] = []
        // iOS 27 goes on listing a purchase that a parent refused, and one whose payment failed after the days of grace.
        for item in purchases where item.state != .refused && !item.isSwapped {
            if item.isListed, item.refunded == nil, item.state != .retryingPayment {
                on.append(item)
                continue
            }
            // Apple can say that a plan is over before its date has changed.
            let end = min(item.refunded ?? item.end ?? .distantPast, now)
            if end > (over.end ?? .distantPast) { over = PlusStatus(start: item.date, end: end) }
        }
        // A plan that was picked for later may be there already. The one that has started counts.
        guard let first = on.filter({ $0.date <= now }).max(by: { $0.date < $1.date }) ?? on.first else { return over }
        // Apple keeps a plan alive for some days when a card fails, past its end date.
        let end = first.end ?? now
        return PlusStatus(plan: first.plan, start: first.date, end: end > now ? end : now.addingTimeInterval(86_400), renews: first.willRenew,
                          next: first.willRenew && first.nextPlan != first.plan ? first.nextPlan : nil, paymentFailed: first.state == .graceDays)
    }
}
