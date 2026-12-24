import Foundation
import StoreKit

/// What Apple says this person has paid for. The widgets ask too, so a yearly plan that renews
/// keeps its four words even if the app is not opened.
struct PlusStatus: Equatable, Sendable {
    enum Plan: Sendable { case yearly, once }

    static let yearlyID = "aptword.plus.yearly"
    static let onceID = "aptword.plus.once"

    var plan: Plan?
    var start: Date?
    /// For a plan that is over, the time it ended.
    var end: Date?
    var renews = false
    /// The yearly plan is still going although Plus was also paid for once.
    var paysTwice = false

    static func current(now: Date = Clock.now) async -> PlusStatus {
        let yearly = await yearlyPlan(now: now)
        if case .verified(let once)? = await Transaction.latest(for: onceID), once.revocationDate == nil {
            return PlusStatus(plan: .once, start: once.purchaseDate, end: .distantFuture, paysTwice: yearly.plan != nil && yearly.renews)
        }
        return yearly
    }

    private static func yearlyPlan(now: Date) async -> PlusStatus {
        guard case .verified(let latest)? = await Transaction.latest(for: yearlyID) else { return PlusStatus() }
        let over = latest.revocationDate ?? latest.expirationDate
        guard case .verified? = await Transaction.currentEntitlement(for: yearlyID), latest.revocationDate == nil else {
            return PlusStatus(start: latest.purchaseDate, end: over)
        }
        // Apple keeps a plan alive for some days when a card fails, past its end date.
        let end = max(over ?? now, now.addingTimeInterval(86_400))
        var renews = true
        if case .verified(let info)? = await latest.subscriptionStatus?.renewalInfo { renews = info.willAutoRenew }
        return PlusStatus(plan: .yearly, start: latest.purchaseDate, end: over.map { $0 > now ? $0 : end } ?? end, renews: renews)
    }
}
