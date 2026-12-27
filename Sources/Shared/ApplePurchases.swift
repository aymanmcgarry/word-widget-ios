import Foundation
import StoreKit

extension PlusStatus {
    /// Asks Apple.
    static func current(now: Date = Clock.now) async -> PlusStatus {
        var purchases: [Purchase] = []
        for plan in Plan.allCases {
            guard case .verified(let latest)? = await Transaction.latest(for: plan.id) else { continue }
            var item = Purchase(plan: plan, date: latest.purchaseDate, end: latest.expirationDate, refunded: latest.revocationDate, isSwapped: latest.isUpgraded)
            if case .verified? = await Transaction.currentEntitlement(for: plan.id) {} else { item.isListed = false }
            if let status = await latest.subscriptionStatus {
                item.state = Purchase.State(rawValue: status.state.rawValue)
                if case .verified(let info) = status.renewalInfo {
                    item.willRenew = info.willAutoRenew
                    item.nextPlan = Plan.allCases.first { $0.id == info.autoRenewPreference }
                }
            }
            purchases.append(item)
        }
        return from(purchases, now: now)
    }
}
