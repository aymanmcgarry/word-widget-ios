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
