import StoreKit
import StoreKitTest
import XCTest
@testable import Duskword

@MainActor
final class PurchaseTests: XCTestCase {
    /// What was bought here stays in the simulator, and the tests that walk through the app start with nothing.
    /// The other way around too: a purchase of an earlier test can take a moment to go.
    override func setUp() async throws { try await forgetPurchases() }
    override func tearDown() async throws { try await forgetPurchases() }

    private func forgetPurchases() async throws {
        _ = try session()
        let shop = Purchases()
        await wait(shop) { shop.status == PlusStatus() }
    }

    private func session() throws -> SKTestSession {
        let store = try SKTestSession(configurationFileNamed: "Duskword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        return store
    }

    private func wait(_ shop: Purchases, until done: () -> Bool) async {
        for _ in 0..<40 {
            await shop.refresh()
            if done() { return }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    func testBothPricesLoad() async throws {
        _ = try session()
        let shop = Purchases()
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .ready)
        XCTAssertEqual(shop.prices, [.monthly: "$4.99", .yearly: "$14.99"])
        await shop.refresh()
        XCTAssertNil(shop.status.plan)
    }

    func testYearlyTurnsOnThenEnds() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .bought)
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), .now)
        XCTAssertTrue(shop.status.renews)
        try store.expireSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now, "the end date is kept, so past words stay right")
    }

    func testMonthlyTurnsOnAndEndsWhenRefunded() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertEqual(result, .bought)
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertTrue(shop.status.renews)
        try store.refundTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now)
    }

    func testMonthlyThatRunsOutEnds() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        try store.expireSubscription(productIdentifier: PlusStatus.Plan.monthly.id)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now)
    }

    /// The plan runs out by itself, and the same one is bought again.
    func testBuyingAgainAfterThePlanEnded() async throws {
        for plan in PlusStatus.Plan.allCases {
            let store = try session(), shop = Purchases()
            store.timeRate = .oneRenewalEveryThirtySeconds
            await shop.loadPrices()
            _ = await shop.buy(plan)
            try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
            for _ in 0..<80 where shop.status.plan != nil {
                try await Task.sleep(for: .seconds(1))
                await shop.refresh()
            }
            XCTAssertNil(shop.status.plan, "\(plan) should have run out")
            store.timeRate = .realTime
            let result = await shop.buy(plan)
            XCTAssertEqual(result, .bought)
            XCTAssertEqual(shop.status.plan, plan)
            XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), .now)
        }
    }

    /// Going up to yearly happens at once, and only one of the two is ever on.
    func testMonthlyToYearlySwitchesRightAway() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        _ = await shop.buy(.yearly)
        await wait(shop) { shop.status.plan == .yearly }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertNil(shop.status.next)
        // Refunding the yearly one ends Plus. The old monthly one does not come back to life.
        let yearly = try XCTUnwrap(store.allTransactions().first { $0.productIdentifier == PlusStatus.Plan.yearly.id })
        try store.refundTransaction(identifier: yearly.identifier)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        let end = shop.status.end
        await shop.refresh()
        XCTAssertEqual(shop.status.end, end, "the end date stays put")
    }

    /// Going down to monthly waits for the end of the paid year.
    func testYearlyToMonthlyWaitsForTheRenewal() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        _ = await shop.buy(.monthly)
        await wait(shop) { shop.status.next == .monthly }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertEqual(shop.status.next, .monthly)
        try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertNil(shop.status.next)
    }

    func testFailedPaymentSaysSo() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        store.failTransactionsEnabled = true
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .notCharged)
        XCTAssertNil(shop.status.plan)
    }

    func testAskToBuyWaitsThenTurnsOn() async throws {
        let store = try session(), shop = Purchases()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertEqual(result, .waiting)
        await shop.refresh()
        XCTAssertNil(shop.status.plan, "nothing unlocks before a parent says yes")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
    }

    /// As above, with nobody asking Apple again: the app has to hear of it by itself.
    func testAYesFromAParentIsHeardWithoutAsking() async throws {
        let store = try session(), shop = Purchases()
        shop.start()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        for _ in 0..<40 where shop.status.plan == nil { try await Task.sleep(for: .milliseconds(250)) }
        XCTAssertEqual(shop.status.plan, .monthly)
    }

    func testAskToBuyRefusedStaysFree() async throws {
        let store = try session(), shop = Purchases()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .waiting)
        try store.declineAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        try await Task.sleep(for: .seconds(1))
        await shop.refresh()
        XCTAssertNil(shop.status.plan)
    }

    /// Apple stops the purchase to ask for something, such as new terms, and it goes through later.
    func testInterruptedPurchaseFinishesLaterAndOnce() async throws {
        let store = try session(), shop = Purchases()
        shop.start()
        store.interruptedPurchasesEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertNotEqual(result, .bought)
        XCTAssertNil(shop.status.plan)
        store.interruptedPurchasesEnabled = false
        try store.resolveIssueForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertEqual(store.allTransactions().filter { $0.state == .purchased }.count, 1)
    }

    func testYearlyRenews() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        let end = try XCTUnwrap(shop.status.end)
        try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.end.map { $0 > end } ?? false }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), end)
    }

    func testCanceledYearlyStaysOnUntilItsEnd() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { !shop.status.renews }
        XCTAssertFalse(shop.status.renews)
        XCTAssertEqual(shop.status.plan, .yearly)
    }

    /// The card fails at renewal. With Apple's days of grace Plus stays on, and without them it ends.
    func testFailedCardAtRenewal() async throws {
        for plan in PlusStatus.Plan.allCases {
            for grace in [true, false] {
                let store = try session(), shop = Purchases()
                store.billingGracePeriodIsEnabled = grace
                store.shouldEnterBillingRetryOnRenewal = true
                await shop.loadPrices()
                _ = await shop.buy(plan)
                try store.forceRenewalOfSubscription(productIdentifier: plan.id)
                if !grace { await wait(shop) { shop.status.plan == nil } } else { try await Task.sleep(for: .seconds(1)); await shop.refresh() }
                XCTAssertEqual(shop.status.plan, grace ? plan : nil, "\(plan), grace: \(grace)")
                XCTAssertEqual(shop.status.paymentFailed, grace)
            }
        }
    }

    func testANewInstallFindsAnOldPurchase() async throws {
        _ = try session()
        let before = Purchases()
        await before.loadPrices()
        let nothing = await before.restore()
        XCTAssertFalse(nothing.isOn)
        _ = await before.buy(.monthly)
        let defaults = UserDefaults(suiteName: "reinstalled")!
        defaults.removePersistentDomain(forName: "reinstalled")
        let model = AppModel(store: DiaryStore(defaults: defaults))
        let found = await model.purchases.restore()
        XCTAssertTrue(found.isOn)
        model.choose(level: .rare)
        XCTAssertTrue(model.isPlus)
    }

    /// Apple's proof that the payment is real can come a moment late, or never. The store in the tests never sends it late, so its answer is written here.
    func testAPurchaseThatIsConfirmedLate() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        try await store.setSimulatedError(.verification(.invalidSignature), forAPI: .verification)
        var questions = 0
        shop.ask = { questions += 1; return questions < 2 ? PlusStatus() : PlusStatus(plan: .yearly) }
        let late = await shop.buy(.yearly)
        XCTAssertEqual(late, .bought)
        XCTAssertEqual(questions, 2)
        XCTAssertTrue(shop.status.isOn)
    }

    func testAPurchaseThatIsNeverConfirmed() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        try await store.setSimulatedError(.verification(.invalidSignature), forAPI: .verification)
        let never = await shop.buy(.yearly)
        XCTAssertEqual(never, .unconfirmed)
        XCTAssertNil(shop.status.plan, "nothing opens without proof")
    }

    /// Apple's store cannot be reached: people who paid keep Plus, others can try again.
    func testStoreOutOfReach() async throws {
        let store = try session(), paid = Purchases()
        await paid.loadPrices()
        _ = await paid.buy(.monthly)
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        let shop = Purchases()
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .failed)
        await shop.refresh()
        XCTAssertEqual(shop.status.plan, .monthly)
        try await store.setSimulatedError(nil, forAPI: .loadProducts)
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .ready)
    }
}
