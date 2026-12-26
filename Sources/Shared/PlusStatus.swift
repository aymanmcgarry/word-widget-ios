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
    /// Apple couldn't take the payment and keeps the plan on for some days while it tries again.
    var paymentFailed = false

    /// Both plans are in one group at Apple, so only one of them can be on at a time.
    static func current(now: Date = Clock.now) async -> PlusStatus {
        var over = PlusStatus(), on: [(plan: Plan, latest: Transaction)] = []
        for plan in Plan.allCases {
            guard case .verified(let latest)? = await Transaction.latest(for: plan.id) else { continue }
            // On iOS 27 a purchase that a parent refused still looks paid. Only its state tells: 0, where real ones go from 1 to 5.
            let state = await latest.subscriptionStatus?.state
            if state?.rawValue == 0 { continue }
            // iOS 27 also goes on listing a plan whose payment failed and whose days of grace are over.
            if state != .inBillingRetryPeriod, case .verified? = await Transaction.currentEntitlement(for: plan.id), latest.revocationDate == nil, !latest.isUpgraded {
                on.append((plan, latest))
                continue
            }
            // Swapped for the other plan, which has the real dates.
            if latest.isUpgraded { continue }
            // Apple can say that a plan is over before its date has changed.
            let end = min(latest.revocationDate ?? latest.expirationDate ?? .distantPast, now)
            if end > (over.end ?? .distantPast) { over = PlusStatus(start: latest.purchaseDate, end: end) }
        }
        // A plan that was picked for later may be there already. The one that has started counts.
        let first = on.filter { $0.latest.purchaseDate <= now }.max { $0.latest.purchaseDate < $1.latest.purchaseDate } ?? on.first
        guard let first else { return over }
        return await status(of: first.latest, plan: first.plan, now: now)
    }

    private static func status(of latest: Transaction, plan: Plan, now: Date) async -> PlusStatus {
        var status = PlusStatus(plan: plan, start: latest.purchaseDate, renews: true)
        // Apple keeps a plan alive for some days when a card fails, past its end date.
        let end = latest.expirationDate ?? now
        status.end = end > now ? end : now.addingTimeInterval(86_400)
        status.paymentFailed = await latest.subscriptionStatus?.state == .inGracePeriod
        if case .verified(let info)? = await latest.subscriptionStatus?.renewalInfo {
            status.renews = info.willAutoRenew
            if info.willAutoRenew, let id = info.autoRenewPreference, id != plan.id { status.next = Plan.allCases.first { $0.id == id } }
        }
        return status
    }
}
