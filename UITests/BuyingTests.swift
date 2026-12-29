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

    /// Mostly it takes a second. Now and then the pretend store keeps a purchase for longer, and the app waits for it, as it should.
    private func buy(file: StaticString = #filePath, line: UInt = #line) {
        tap("subscribe", file: file, line: line)
        let began = Date()
        XCTAssertTrue(finds("Pick your topics", within: 90), "the purchase did not go through", file: file, line: line)
        print("BOUGHT after \(Int(Date().timeIntervalSince(began))) seconds")
    }

    override func tearDown() { store?.clearTransactions() }

    func testBuyingPlusLandsOnTopics() {
        setUpApp()
        tap("Settings")
        tap("Topics")
        tap("Food, comes with Plus")
        tap("See Plus")
        sees("$4.99 charged today. Renews every month")
        tap("yearly")
        sees("$14.99 charged today. Renews every year")
        keep("shop")
        buy()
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
        buy()
    }

    /// How light the lower half of the screen is, from 0 to 1.
    private var brightness: Double {
        guard let image = app.screenshot().image.cgImage,
              let half = image.cropping(to: CGRect(x: 0, y: image.height / 2, width: image.width, height: image.height / 2)),
              let page = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 8, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return 0 }
        page.interpolationQuality = .medium
        page.draw(half, in: CGRect(x: 0, y: 0, width: 8, height: 8))
        guard let data = page.data else { return 0 }
        let dots = data.bindMemory(to: UInt8.self, capacity: 64)
        return (0..<64).reduce(0.0) { $0 + Double(dots[$1]) } / 64 / 255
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
        // Apple's own page comes up over this one.
        let ours = brightness
        app.buttons["Change or cancel"].firstMatch.tap()
        // iOS 27 still calls our button tappable under it, so this looks at the picture: Apple's page is much lighter or darker than ours.
        let end = Date(timeIntervalSinceNow: 30)
        while abs(brightness - ours) < 0.08, Date() < end { sleep(2) }
        sleep(2)
        keep("manage")
        XCTAssertGreaterThan(abs(brightness - ours), 0.08, "Apple's page did not come up")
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
        buy()
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sleep(65)
        reopen()
        reads("Plus has ended")
        store.timeRate = .realTime
        tap("See Plus")
        seesPrices()
        tap(plan)
        buy()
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
        buy()
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        tap("Done")
        tap("Plus")
        reads("Plus is on")
        XCTAssertTrue(finds("Plus has ended", within: 90))
        keep("ended-while-open")
        tap("See Plus")
        seesPrices()
        tap("Close")
        back()
        row("Words a day", says: "1, or 4 with Plus")
        row("Plus", says: "See what it adds")
        back()
        reads("Plus has ended")
        tap("Got it")
        gone("Plus has ended")
        reopen()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        XCTAssertFalse(finds("Plus has ended", within: 5), "once is enough")
    }

    /// An update brings a new topic. It is announced until somebody answers, and never again after that.
    func testTheNewTopicIsAnnouncedUntilSomebodyAnswers() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        buy()
        for (topic, answer, topics) in [("arts", "Not now", "3 on"), ("exams", "Add it", "4 on")] {
            let news = "New topic: \(topic.capitalized)"
            for _ in 0..<2 {
                reopen(newTopic: topic)
                reads(news)
            }
            tap(answer)
            gone(news)
            reopen(newTopic: topic)
            XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
            XCTAssertFalse(finds(news, within: 5), "\(answer) is an answer")
            tap("Settings")
            row("Topics", says: topics)
        }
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
        buy()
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
        buy()
        XCTAssertEqual(picked(), ["Work", "Food", "Nature"])

        func check(_ topics: Set<String>, _ way: String) {
            let value = topics.isEmpty ? "All" : "\(topics.count) on"
            row("Topics", says: value)
            reopen()
            tap("Settings")
            row("Topics", says: value)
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
        for topic in ["Nature", "Arts", "Exams", "People"] { tap(topic) }
        reads("With no topic picked, the other 3 words come from all of them.")
        back()
        check([], "switched off every topic")
        tap("Debate")
        tap("Done")
        check(["Debate"], "from none to one")
    }

    /// Leaving the app before tapping Done keeps the topics picked so far.
    func testTopicsSurviveClosingTheApp() {
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        buy()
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
        // Straight on to another page: the reading time starts again afterwards, and the prices don't come over that page.
        tap("Settings")
        XCTAssertFalse(finds("New words from", within: 12), "not over another page")
        back()
        // And so does another app.
        XCUIDevice.shared.press(.home)
        sleep(12)
        app.activate()
        XCTAssertFalse(finds("New words from", within: 4), "the reading time starts again after another app")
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

    /// The answer comes while the message about waiting is still up.
    func testGettingAYesUnderTheMessage() throws {
        store.askToBuyEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("subscribe")
        sees("waiting for approval")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        sees("Pick your topics")
        XCTAssertFalse(app.buttons["OK"].exists)
        tap("Done")
        sees("On, renews")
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

    /// The pretend store goes on refusing after it was told to stop, so a purchase that works can't be reached here.
    /// What can be seen is that every tap asks the App Store once more: the card goes and comes back.
    /// A button that only closes the card asks nothing, and the card stays away.
    func testTryAgainAfterAFailedPayment() {
        store.failTransactionsEnabled = true
        setUpApp()
        tap("Settings")
        tap("Plus")
        seesPrices()
        tap("yearly")
        tap("subscribe")
        reads("Nothing was charged")
        // iOS 27 keeps no list of payments that failed.
        let isListed = store.allTransactions().count == 1
        for attempts in 2...3 {
            tap("Try again")
            sleep(3)
            reads("Nothing was charged")
            if isListed { XCTAssertEqual(store.allTransactions().count, attempts, "Try again did not ask the App Store") }
        }
        tap("Not now")
        sees("$14.99 charged today")
    }

    /// Apple can't be reached, then it can.
    @MainActor
    func testPricesThatDontLoad() async throws {
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        setUpApp()
        tap("Settings")
        tap("Plus")
        sees("Prices didn’t load. Try again")
        reads("Your free word a day carries on either way.")
        try await store.setSimulatedError(nil, forAPI: .loadProducts)
        tap("Prices didn’t load. Try again")
        sees("$4.99 charged today")
        XCTAssertEqual(app.buttons["subscribe"].firstMatch.label, "Subscribe for $4.99 a month")
    }

    /// With Plus no new word comes at midnight, and still an open page has to change its dates.
    func testPastWordsWithPlusStayRightAtMidnight() {
        buyYearly()
        reopen(untilMidnight: 90)
        tap("Past words")
        XCTAssertTrue(app.buttons["Favorites"].waitForExistence(timeout: 10))
        let before = datedRows
        XCTAssertFalse(before.isEmpty)
        XCTAssertTrue(before.allSatisfy { $0.contains(", Today") }, "\(before)")
        let expected = before.map { $0.replacingOccurrences(of: "Today", with: day(0, "EEE d")) }
        for _ in 0..<60 where datedRows != expected { sleep(2) }
        XCTAssertEqual(datedRows, expected)
    }
}
