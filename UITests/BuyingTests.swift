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
        reads("Your yearly plan renews on \(aYearFromNow).")
        back()
        tap("Topics")
        XCTAssertFalse(finds("See Plus", within: 2), "nothing is sold to somebody who has paid")
    }

    private var aYearFromNow: String {
        let writer = DateFormatter()
        writer.locale = Locale(identifier: "en_US_POSIX")
        writer.dateFormat = "MMMM\u{A0}d, yyyy"
        return writer.string(from: Calendar.current.date(byAdding: .year, value: 1, to: Date())!)
    }

    private func buyYearly() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("yearly")
        tap("subscribe")
        sees("Pick your topics")
    }

    func testACanceledPlanSaysWhenItEnds() throws {
        buyYearly()
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sleep(2)
        reopen()
        tap("Settings")
        sees("On, ends")
        tap("Plus")
        reads("Your yearly plan is canceled. Plus stays on until \(aYearFromNow).")
        keep("canceled")
    }

    /// Ten days of Plus: every word is kept, back to the first. Once Plus is over, the last 7 days.
    func testPastWordsWithPlusAndAfterIt() throws {
        buyYearly()
        reopen(daysAhead: 10)
        tap("Past words")
        let first = app.buttons["luminous, \(day(0, "MMM d"))"].firstMatch
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
        for _ in 0..<12 where !first.isHittable { app.swipeUp(velocity: .fast) }
        XCTAssertTrue(first.isHittable, "the first word is still there")
        app.swipeUp()
        XCTAssertEqual(datedRows.last, first.label, "and it is the last one")
        keep("plus-past")
        XCTAssertFalse(app.buttons["See Plus"].exists)
        try store.expireSubscription(productIdentifier: "duskword.plus.yearly")
        sleep(2)
        reopen(daysAhead: 10)
        reads("Plus has ended")
        tap("Got it")
        tap("Past words")
        sees("Your last 7 days stay free.")
        for _ in 0..<3 { app.swipeUp() }
        XCTAssertFalse(first.exists)
        XCTAssertTrue(datedRows.last?.contains(", \(day(4, "EEE d"))") ?? false, "\(datedRows)")
    }

    func testBuyingTheMonthAgainAfterItEnded() throws { try buyAgain("monthly") }
    func testBuyingTheYearAgainAfterItEnded() throws { try buyAgain("yearly") }

    /// The plan runs out by itself after 30 seconds. "Pick your topics" is only said to somebody who has Plus.
    private func buyAgain(_ plan: String) throws {
        store.timeRate = .oneRenewalEveryThirtySeconds
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap(plan)
        tap("subscribe")
        sees("Pick your topics")
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sleep(65)
        reopen()
        reads("Plus has ended")
        store.timeRate = .realTime
        tap("See Plus")
        seesPrices()
        tap(plan)
        tap("subscribe")
        sees("Pick your topics")
        reopen()
        tap("Settings")
        sees("On, renews")
        keep("again-\(plan)")
    }

    /// The plan runs out while somebody has the app open. Apple sends no news then, and nobody opens the app again.
    func testAPlanThatRunsOutWhileTheAppIsOpen() throws {
        store.timeRate = .oneRenewalEveryThirtySeconds
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("Pick your topics")
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        tap("Done")
        back()
        XCTAssertTrue(finds("Plus has ended", within: 90))
        keep("ended-while-open")
        tap("Got it")
        tap("Settings")
        row("Words a day", says: "1, or 4 with Plus")
        row("Plus", says: "See what it adds")
    }

    /// Restore answers for what is there now: nothing bought, a plan that is on, a plan that has ended.
    func testRestoreSaysWhatItFound() throws {
        let nothing = "No purchase was found for this Apple Account."
        setUpApp()
        tap("Settings")
        tap("Restore purchase")
        reads(nothing)
        tap("OK")
        tap("Plus")
        seesPrices()
        tap("Restore")
        reads(nothing)
        tap("OK")
        tap("subscribe")
        sees("Pick your topics")
        tap("Done")
        row("Words a day", says: "4")
        tap("Restore purchase")
        reads("Plus is on.")
        keep("restore-on")
        tap("OK")
        try store.expireSubscription(productIdentifier: "duskword.plus.monthly")
        sleep(2)
        reopen()
        tap("Got it")
        tap("Settings")
        row("Plus", says: "See what it adds")
        tap("Restore purchase")
        reads(nothing)
        keep("restore-ended")
    }

    /// Back, Done or closing the app: the topics picked are kept, also the next time the app opens.
    func testTopicsAreKeptHoweverSomebodyLeaves() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("Pick your topics")
        XCTAssertEqual(picked(), ["Work", "Food", "Nature"])

        func check(_ topics: Set<String>, _ way: String) {
            row("Topics", says: "\(topics.count) on")
            reopen()
            tap("Settings")
            row("Topics", says: "\(topics.count) on")
            tap("Topics")
            XCTAssertEqual(picked(), topics, way)
        }
        tap("Arts")
        back()
        check(["Work", "Food", "Nature", "Arts"], "left with Back")
        tap("Exams")
        tap("Work")
        tap("People")
        tap("Done")
        check(["Food", "Nature", "Arts", "Exams", "People"], "left with Done")
        tap("Food")
        reopen()
        tap("Settings")
        check(["Nature", "Arts", "Exams", "People"], "closed the app")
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
