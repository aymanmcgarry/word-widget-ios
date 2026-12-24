import StoreKitTest
import XCTest

/// Paying, with Apple's pretend store. It works on the iOS 26.2 simulator and is broken in 26.3 to 26.5.
final class BuyingTests: AppCase {
    private var store: SKTestSession!

    override func setUpWithError() throws {
        try super.setUpWithError()
        store = try SKTestSession(configurationFileNamed: "Aptword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
    }

    override func tearDown() { store?.clearTransactions() }

    func testBuyingPlusLandsOnTopics() {
        setUpApp()
        tap("Settings")
        tap("Topics")
        tap("See Plus")
        sees("$14.99 charged today")
        tap("once")
        sees("$24.99 charged today, once.")
        sees("This buys a license")
        keep("shop")
        tap("yearly")
        tap("Get Plus")
        sees("Pick your topics")
        tap("Arts")
        tap("Done")
        sees("4 on")
        sees("On, renews")
        keep("bought")
        tap("Plus")
        sees("Your yearly plan renews on")
        back()
        tap("Topics")
        XCTAssertFalse(finds("See Plus", within: 2), "nothing is sold to somebody who has paid")
    }

    /// Leaving the app before tapping Done keeps the topics picked so far.
    func testTopicsSurviveClosingTheApp() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        sees("$14.99 charged today")
        tap("once")
        tap("Get Plus")
        sees("Pick your topics")
        tap("Arts")
        reopen()
        tap("Settings")
        sees("4 on")
        sees("On, for good")
    }

    func testTwoQuickTapsPayOnce() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        sees("$14.99 charged today")
        app.buttons["Get Plus"].doubleTap()
        sees("Pick your topics")
        XCTAssertEqual(store.allTransactions().count, 1)
    }

    func testAskingAParentThenGettingAYes() throws {
        store.askToBuyEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        sees("$14.99 charged today")
        tap("Get Plus")
        sees("waiting for approval")
        keep("waiting")
        tap("OK")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sees("Pick your topics")
    }

    func testAFailedPaymentChangesNothing() {
        store.failTransactionsEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        sees("$14.99 charged today")
        tap("Get Plus")
        sees("Nothing was charged")
        tap("Not now")
        tap("Close")
        sees("1, or 4 with Plus")
    }
}
