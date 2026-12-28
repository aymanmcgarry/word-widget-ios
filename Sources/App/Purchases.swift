import Observation
import StoreKit

/// Buying Plus, by the month or by the year. Apple takes the payment.
@MainActor
@Observable
final class Purchases {
    enum Shelf { case loading, ready, failed }

    private var products: [PlusStatus.Plan: Product] = [:]
    /// As Apple writes them, such as "$4.99".
    private(set) var prices: [PlusStatus.Plan: String] = [:]
    private(set) var shelf: Shelf = .loading
    private(set) var status = PlusStatus()

    /// Called whenever Apple's answer may have changed.
    @ObservationIgnored var onChange: (PlusStatus) -> Void = { _ in }
    /// Apple's answer. Tests put their own here.
    @ObservationIgnored var ask: @MainActor () async -> PlusStatus = { await PlusStatus.current() }
    /// How often Apple has been asked, and the newest question that has its answer.
    @ObservationIgnored private var asked = 0
    @ObservationIgnored private var answered = 0
    @ObservationIgnored private var updates: [Task<Void, Never>] = []

    func start() {
        guard updates.isEmpty else { return }
        updates = [
            Task { [weak self] in
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result { await transaction.finish() }
                    await self?.refresh()
                }
            },
            // A purchase that a parent approves later doesn't always come through the list above in time.
            Task { [weak self] in
                for await _ in Product.SubscriptionInfo.Status.updates { await self?.refresh() }
            },
        ]
    }

    func loadPrices() async {
        guard shelf != .ready else { return }
        shelf = .loading
        let found = (try? await Product.products(for: PlusStatus.Plan.allCases.map(\.id))) ?? []
        for plan in PlusStatus.Plan.allCases {
            products[plan] = found.first { $0.id == plan.id }
            prices[plan] = products[plan]?.displayPrice
        }
        shelf = prices.count == PlusStatus.Plan.allCases.count ? .ready : .failed
    }

    func refresh() async {
        asked += 1
        let number = asked, answer = await ask()
        // Two questions at once: the older answer never replaces the newer one.
        guard number > answered else { return }
        answered = number
        status = answer
        onChange(status)
    }

    func buy(_ plan: PlusStatus.Plan) async -> BuyOutcome {
        guard let product = products[plan] else { return .notCharged }
        do {
            var result = try await product.purchase()
            // After a plan has ended, iOS 27 can answer with that old one and sell nothing. Once it is finished, asking again sells a new one.
            if case .success(.verified(let old)) = result, let end = old.expirationDate, end <= .now {
                await old.finish()
                result = try await product.purchase()
            }
            switch result {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
                return .bought
            case .success(.unverified):
                // Paid, but the proof can take a moment. Look again before saying that Plus is not on.
                for _ in 0..<3 {
                    try? await Task.sleep(for: .seconds(1))
                    await refresh()
                    if status.isOn { return .bought }
                }
                return .unconfirmed
            case .userCancelled: return .cancelled
            case .pending: return .waiting
            @unknown default: return .cancelled
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            return .notCharged
        }
    }

    func restore() async -> PlusStatus {
        try? await AppStore.sync()
        await refresh()
        return status
    }

    #if DEBUG
    func pretend(_ status: PlusStatus) {
        self.status = status
        (prices, shelf) = ([.monthly: "$4.99", .yearly: "$14.99"], .ready)
    }
    #endif
}
