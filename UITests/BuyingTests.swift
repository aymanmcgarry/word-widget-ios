import StoreKitTest
import XCTest

/// Paying, with Apple's pretend store. It works on the iOS 26.2 simulator and is broken in 26.3 to 26.5.
final class BuyingTests: AppCase {
    private var store: SKTestSession!
    private static var isWarm = false

    override func setUpWithError() throws {
        try super.setUpWithError()
        // On a fresh simulator the first session can fail to reach the pretend store and stays useless. The second works.
        if !Self.isWarm {
            store = try SKTestSession(configurationFileNamed: "Duskword")
            app.launch()
            sleep(10)
            app.terminate()
            Self.isWarm = true
        }
        store = try SKTestSession(configurationFileNamed: "Duskword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
    }

    /// The pretend store is sometimes not ready for the first question. The app then offers to try again, as it should.
    private func seesPrices() {
        let again = app.buttons["Prices didn’t load. Try again"].firstMatch
        if !finds("$4.99 charged today", within: 8), again.exists { again.tap() }
        sees("$4.99 charged today")
    }

    override func tearDown() { store?.clearTransactions() }

    func testBuyingPlusLandsOnTopics() {
        setUpApp()
        tap("Settings")
        tap("Topics")
        tap("See Plus")
        sees("$4.99 charged today. Renews every month")
        tap("yearly")
        sees("$14.99 charged today. Renews every year")
        keep("shop")
        tap("subscribe")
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
        seesPrices()
        tap("subscribe")
        sees("Pick your topics")
        tap("Arts")
        reopen()
        tap("Settings")
        sees("4 on")
        sees("On, renews")
    }

    func testTwoQuickTapsPayOnce() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        app.buttons["subscribe"].doubleTap()
        sees("Pick your topics")
        XCTAssertEqual(store.allTransactions().count, 1)
    }

    /// The prices come up by themselves once ever: on the second day, after the word has been on show.
    func testPricesComeUpByThemselvesOnce() {
        setUpApp()
        XCTAssertFalse(finds("New words from", within: 15), "not on the first day")
        reopen(daysAhead: 1)
        sees("ebullient")
        XCTAssertFalse(finds("New words from", within: 4), "there is time to read first")
        XCTAssertTrue(finds("New words from", within: 20))
        keep("offer")
        tap("Close")
        sees("ebullient")
        XCTAssertFalse(finds("New words from", within: 15), "once only")
        reopen(daysAhead: 2)
        sees("lofty")
        XCTAssertFalse(finds("New words from", within: 15), "once ever")
    }

    func testPricesStayAwayFromPeopleWhoHaveSeenThem() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("Close")
        reopen(daysAhead: 1)
        sees("ebullient")
        XCTAssertFalse(finds("New words from", within: 15))
    }

    func testAskingAParentThenGettingAYes() throws {
        store.askToBuyEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("waiting for approval")
        keep("waiting")
        tap("OK")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sees("Pick your topics")
    }

    func testAskingAParentThenGettingANo() throws {
        store.askToBuyEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("waiting for approval")
        tap("OK")
        try store.declineAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sleep(2)
        reopen()
        XCTAssertFalse(finds("Plus has ended", within: 3), "nothing had begun")
        tap("Settings")
        sees("1, or 4 with Plus")
    }

    func testAFailedPaymentChangesNothing() {
        store.failTransactionsEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("Nothing was charged")
        tap("Not now")
        tap("Close")
        sees("1, or 4 with Plus")
    }
}
