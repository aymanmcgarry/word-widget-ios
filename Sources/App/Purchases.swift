import Observation
import StoreKit

/// Buying Plus: yearly or once. Apple takes the payment.
@MainActor
@Observable
final class Purchases {
    enum Shelf { case loading, ready, failed }
    enum Outcome: Equatable { case bought, cancelled, waiting, notCharged, unconfirmed }

    private(set) var yearly: Product?
    private(set) var once: Product?
    private(set) var yearlyPrice = ""
    private(set) var oncePrice = ""
    private(set) var shelf: Shelf = .loading
    private(set) var status = PlusStatus()

    /// Called whenever Apple's answer may have changed.
    @ObservationIgnored var onChange: (PlusStatus) -> Void = { _ in }
    @ObservationIgnored private var updates: Task<Void, Never>?

    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
    }

    func loadPrices() async {
        guard shelf != .ready else { return }
        shelf = .loading
        let products = (try? await Product.products(for: [PlusStatus.yearlyID, PlusStatus.onceID])) ?? []
        yearly = products.first { $0.id == PlusStatus.yearlyID }
        once = products.first { $0.id == PlusStatus.onceID }
        yearlyPrice = yearly?.displayPrice ?? ""
        oncePrice = once?.displayPrice ?? ""
        shelf = yearly != nil && once != nil ? .ready : .failed
    }

    func refresh() async {
        status = await PlusStatus.current()
        onChange(status)
    }

    func buy(_ plan: PlusStatus.Plan) async -> Outcome {
        guard let product = plan == .yearly ? yearly : once else { return .notCharged }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
                return .bought
            case .success(.unverified): return .unconfirmed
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

    /// True when a purchase was found.
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refresh()
        return status.plan != nil
    }

    #if DEBUG
    func pretend(_ status: PlusStatus) {
        self.status = status
        (yearlyPrice, oncePrice, shelf) = ("$14.99", "$24.99", .ready)
    }
    #endif
}
