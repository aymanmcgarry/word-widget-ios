import StoreKit
import StoreKitTest
import XCTest
@testable import Aptword

@MainActor
final class PurchaseTests: XCTestCase {
    private func session() throws -> SKTestSession {
        let store = try SKTestSession(configurationFileNamed: "Aptword")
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
        XCTAssertEqual(shop.yearly?.price, Decimal(string: "14.99"))
        XCTAssertEqual(shop.once?.price, Decimal(string: "24.99"))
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
        try store.expireSubscription(productIdentifier: PlusStatus.yearlyID)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now, "the end date is kept, so past words stay right")
    }

    func testPayingOnceLastsUntilRefunded() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        let result = await shop.buy(.once)
        XCTAssertEqual(result, .bought)
        XCTAssertEqual(shop.status.plan, .once)
        XCTAssertEqual(shop.status.end, .distantFuture)
        let bought = try XCTUnwrap(store.allTransactions().first)
        try store.refundTransaction(identifier: bought.identifier)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
    }

    func testPayingOnceOnTopOfYearlySaysToCancel() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        _ = await shop.buy(.once)
        XCTAssertEqual(shop.status.plan, .once)
        XCTAssertTrue(shop.status.paysTwice)
        let yearly = try XCTUnwrap(store.allTransactions().first { $0.productIdentifier == PlusStatus.yearlyID })
        try store.disableAutoRenewForTransaction(identifier: yearly.identifier)
        await wait(shop) { !shop.status.paysTwice }
        XCTAssertFalse(shop.status.paysTwice)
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
        let result = await shop.buy(.once)
        XCTAssertEqual(result, .waiting)
        await shop.refresh()
        XCTAssertNil(shop.status.plan, "nothing unlocks before a parent says yes")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .once }
        XCTAssertEqual(shop.status.plan, .once)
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
        let result = await shop.buy(.once)
        XCTAssertNotEqual(result, .bought)
        XCTAssertNil(shop.status.plan)
        store.interruptedPurchasesEnabled = false
        try store.resolveIssueForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .once }
        XCTAssertEqual(shop.status.plan, .once)
        XCTAssertEqual(store.allTransactions().filter { $0.state == .purchased }.count, 1)
    }

    func testYearlyRenews() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        let end = try XCTUnwrap(shop.status.end)
        try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.yearlyID)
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
        for grace in [true, false] {
            let store = try session(), shop = Purchases()
            store.billingGracePeriodIsEnabled = grace
            store.shouldEnterBillingRetryOnRenewal = true
            await shop.loadPrices()
            _ = await shop.buy(.yearly)
            try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.yearlyID)
            if !grace { await wait(shop) { shop.status.plan == nil } } else { try await Task.sleep(for: .seconds(1)); await shop.refresh() }
            XCTAssertEqual(shop.status.plan, grace ? .yearly : nil, "grace: \(grace)")
        }
    }

    func testANewInstallFindsAnOldPurchase() async throws {
        _ = try session()
        let before = Purchases()
        await before.loadPrices()
        let nothing = await before.restore()
        XCTAssertFalse(nothing)
        _ = await before.buy(.once)
        let defaults = UserDefaults(suiteName: "reinstalled")!
        defaults.removePersistentDomain(forName: "reinstalled")
        let model = AppModel(store: DiaryStore(defaults: defaults))
        let found = await model.purchases.restore()
        XCTAssertTrue(found)
        model.choose(level: .rare)
        XCTAssertTrue(model.isPlus)
    }

    /// Apple's store cannot be reached: people who paid keep Plus, others can try again.
    func testStoreOutOfReach() async throws {
        let store = try session(), paid = Purchases()
        await paid.loadPrices()
        _ = await paid.buy(.once)
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        let shop = Purchases()
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .failed)
        await shop.refresh()
        XCTAssertEqual(shop.status.plan, .once)
        try await store.setSimulatedError(nil, forAPI: .loadProducts)
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .ready)
    }
}

@MainActor
final class ModelTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "model")
        defaults.removePersistentDomain(forName: "model")
    }

    func testNewPersonStartsAtSetupAndIsRememberedAfter() {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(model.isSettingUp)
        XCTAssertNil(model.current)
        model.choose(level: .rare)
        XCTAssertEqual(model.current?.word, "susurrus")
        model.finishSetup()
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertFalse(again.isSettingUp)
        XCTAssertEqual(again.current?.word, "susurrus")
        XCTAssertEqual(again.level, .rare)
    }

    func testSetupLeftHalfwayCarriesOn() {
        AppModel(store: DiaryStore(defaults: defaults)).choose(level: .rare)
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(again.isSettingUp)
        XCTAssertEqual(again.path, [.firstWord])
        XCTAssertEqual(again.current?.word, "susurrus")
    }

    func testAWidgetTapOpensTheWordItShowed() throws {
        defer { Clock.pinned = nil }
        Clock.pinned = Moment(day: 9500, minute: 600).date()
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        let first = try XCTUnwrap(model.current)
        model.open(AppInfo.link(to: first))
        XCTAssertFalse(model.isSettingUp, "whoever taps the widget has added it")
        XCTAssertEqual(model.path, [])
        Clock.pinned = Moment(day: 9501, minute: 5).date()
        model.showsPaywall = true
        model.open(AppInfo.link(to: first))
        XCTAssertFalse(model.showsPaywall)
        XCTAssertEqual(model.path, [.word(first)], "a widget that is still on yesterday's word opens that word")
        model.open(AppInfo.link(to: model.current))
        XCTAssertEqual(model.path, [])
        model.open(URL(string: "aptword://word/12/9")!)
        XCTAssertEqual(model.path, [], "a link to nothing opens today's word")
    }

    func testPlusEndedNoticeShowsOnceAndStaysUntilDismissed() {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        model.purchases.onChange(PlusStatus(plan: .yearly, start: .now, end: .now.addingTimeInterval(1000), renews: true))
        XCTAssertTrue(model.isPlus)
        XCTAssertFalse(model.showsPlusEnded)
        model.purchases.onChange(PlusStatus(end: .now.addingTimeInterval(-10)))
        XCTAssertFalse(model.isPlus)
        XCTAssertTrue(model.showsPlusEnded)
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(again.showsPlusEnded)
        again.dismissPlusEnded()
        XCTAssertFalse(AppModel(store: DiaryStore(defaults: defaults)).showsPlusEnded)
    }
}
