import Foundation
import StoreKit

/// What Apple says this person has paid for. The widgets ask too, so a plan that renews
/// keeps its four words even if the app is not opened.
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

    /// Both plans are in one group at Apple, so only one of them can be on at a time.
    static func current(now: Date = Clock.now) async -> PlusStatus {
        var over = PlusStatus()
        for plan in Plan.allCases {
            guard case .verified(let latest)? = await Transaction.latest(for: plan.id) else { continue }
            if case .verified? = await Transaction.currentEntitlement(for: plan.id), latest.revocationDate == nil, !latest.isUpgraded {
                return await status(of: latest, plan: plan, now: now)
            }
            // Swapped for the other plan, which has the real dates.
            if latest.isUpgraded { continue }
            let end = latest.revocationDate ?? latest.expirationDate
            if (end ?? .distantPast) > (over.end ?? .distantPast) { over = PlusStatus(start: latest.purchaseDate, end: end) }
        }
        return over
    }

    private static func status(of latest: Transaction, plan: Plan, now: Date) async -> PlusStatus {
        var status = PlusStatus(plan: plan, start: latest.purchaseDate, renews: true)
        // Apple keeps a plan alive for some days when a card fails, past its end date.
        let end = latest.expirationDate ?? now
        status.end = end > now ? end : now.addingTimeInterval(86_400)
        if case .verified(let info)? = await latest.subscriptionStatus?.renewalInfo {
            status.renews = info.willAutoRenew
            if info.willAutoRenew, let id = info.autoRenewPreference, id != plan.id { status.next = Plan.allCases.first { $0.id == id } }
        }
        return status
    }
}
