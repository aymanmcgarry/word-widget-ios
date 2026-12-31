import StoreKitTest
import Vision
import XCTest

/// What every walk through the app needs: a fresh install, and short ways to tap and look.
class AppCase: XCTestCase {
    var app: XCUIApplication!
    /// What buttons and texts say when the app is in Arabic. Empty in English.
    var arabic: [String: String] = [:]
    func says(_ english: String) -> String { arabic[english] ?? english }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-reset", "YES"]
        // Set by ci/breaks.py, which wants to see whether this test notices.
        app.launchEnvironment["BREAK"] = ProcessInfo.processInfo.environment["BREAK"]
    }

    /// One screen with a made-up history on a fixed day, Friday, February 12, 2027.
    func show(_ screen: String) {
        app.terminate()
        app.launchArguments = ["-demo", screen]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
    }

    struct ListedWord: Decodable { let w: String, m: String }

    /// The words as they are in the file, not as the app hands them out.
    func listed() throws -> [String: [ListedWord]] {
        try JSONDecoder().decode([String: [ListedWord]].self, from: Data(contentsOf: XCTUnwrap(Bundle(for: AppCase.self).url(forResource: "words", withExtension: "json"))))
    }

    func gone(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let whole = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", text)).firstMatch
        XCTAssertTrue(whole.waitForNonExistence(timeout: 5), "still there: \(text)", file: file, line: line)
    }

    /// What a row in Settings says.
    func row(_ name: String, says value: String?, file: StaticString = #filePath, line: UInt = #line) {
        let row = app.buttons[name].firstMatch, text = value.map { "\(name), \($0)" } ?? name
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no row \(name)", file: file, line: line)
        let isRight = expectation(for: NSPredicate(format: "label == %@", text), evaluatedWith: row)
        if XCTWaiter.wait(for: [isRight], timeout: 5) != .completed { XCTFail("\(row.label) instead of \(text)", file: file, line: line) }
    }

    /// The topics with a check mark.
    func picked() -> Set<String> {
        let names = ["Work", "People", "Feelings", "Debate", "Food", "Nature", "Arts", "Exams"]
        XCTAssertTrue(app.buttons["Work"].firstMatch.waitForExistence(timeout: 10))
        return Set(names.filter { app.buttons.matching(NSPredicate(format: "label IN %@", [$0, "\($0), new"])).firstMatch.isSelected })
    }

    func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func tap(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[says(name)].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "no button \(name)", file: file, line: line)
        bringIntoView(button)
        button.tap()
    }

    /// Scrolls to a button and waits until the page stands still. A tap on a page that is still moving only stops it.
    private func bringIntoView(_ button: XCUIElement) {
        if button.isHittable { return }
        sleep(1)
        for _ in 0..<8 where !button.isHittable {
            if button.frame.midY < app.frame.midY { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
            sleep(1)
        }
    }

    func finds(_ text: String, within seconds: TimeInterval = 10) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", says(text))).firstMatch.waitForExistence(timeout: seconds)
    }

    func sees(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(finds(text), "no text \(text)", file: file, line: line)
    }

    /// The whole text, word for word. `sees` is happy with a part of it.
    func reads(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let whole = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", text)).firstMatch
        XCTAssertTrue(whole.waitForExistence(timeout: 10), "nothing says exactly: \(text)", file: file, line: line)
    }

    /// A day as the app should write it, worked out without the app's own code.
    func day(_ daysFromNow: Int, _ format: String) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let writer = DateFormatter()
        writer.locale = Locale(identifier: "en_US_POSIX")
        writer.dateFormat = format
        return writer.string(from: calendar.date(byAdding: .day, value: daysFromNow, to: Date())!)
    }

    /// The rows of a list of words with dates, from the top.
    var datedRows: [String] { app.buttons.allElementsBoundByIndex.map(\.label).filter { $0.contains(", ") } }

    /// On the iPhone Duo the bar's buttons sit at the side, outside the bar.
    func back() {
        let button = app.buttons["BackButton"].firstMatch, inBar = app.navigationBars.buttons.firstMatch
        // While a page is still sliding away there may be neither.
        let end = Date(timeIntervalSinceNow: 15)
        while Date() < end {
            if button.exists, button.isHittable { return button.tap() }
            if inBar.exists, inBar.isHittable { return inBar.tap() }
            usleep(300_000)
        }
        XCTFail("no way back")
    }

    /// Closes the app for good and opens it again with everything it had saved.
    /// `untilMidnight` opens it that many seconds before midnight.
    /// `newTopic` opens it as if an update had just brought that topic.
    func reopen(daysAhead: Int = 0, untilMidnight: Int? = nil, newTopic: String? = nil) {
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
        app.launchArguments = ["-daysAhead", "\(daysAhead)"] + (untilMidnight.map { ["-secondsToMidnight", "\($0)"] } ?? [])
            + (newTopic.map { ["-topicOfTheMonth", $0] } ?? [])
        app.launch()
    }

    func setUpApp() {
        app.launch()
        // On a simulator that has just started, the first look at the screen can take the test a minute. That isn't the app's time.
        _ = app.buttons[says("Choose a level")].firstMatch.waitForExistence(timeout: 30)
        let opened = Date()
        tap("Choose a level")
        tap("Show my first word")
        sees("luminous")
        XCTAssertLessThan(Date().timeIntervalSince(opened), 30, "the first word should come quickly")
        tap("Put it on my iPhone")
        tap("I’ve added it")
        sees("Search for Duskword")
        sleep(1) // the page before has the same button and takes a moment to slide away
        tap("I’ve added it")
        XCTAssertTrue(app.buttons[says("Settings")].waitForExistence(timeout: 10))
        sees("luminous")
    }

    /// Adds the widget through Apple's own menus, and checks what it says.
    func addWidget(expecting text: String, pictures: String, size: Int = 1, isSetUp: Bool = false) throws {
        let began = Date()
        if !isSetUp { setUpApp() }
        XCUIDevice.shared.press(.home)
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 3)
        sleep(1)
        keep("\(pictures)-1")
        guard home.buttons[says("Edit")].waitForExistence(timeout: 5) else { throw XCTSkip("no Edit button") }
        home.buttons[says("Edit")].tap()
        guard home.buttons[says("Add Widget")].waitForExistence(timeout: 5) else { throw XCTSkip("no Add Widget button") }
        home.buttons[says("Add Widget")].tap()
        let search = home.searchFields.firstMatch
        guard search.waitForExistence(timeout: 10) else { throw XCTSkip("no search field") }
        search.tap()
        search.typeText("Duskword")
        sleep(2)
        keep("\(pictures)-2")
        let found = home.collectionViews.cells.matching(NSPredicate(format: "label CONTAINS 'Duskword'")).firstMatch
        let row = found.exists ? found : home.staticTexts["Duskword"].firstMatch
        guard row.waitForExistence(timeout: 5) else { throw XCTSkip("not in the list") }
        row.tap()
        sleep(3)
        keep("\(pictures)-3")
        for _ in 0..<size { if arabic.isEmpty { home.swipeLeft() } else { home.swipeRight() }; sleep(2) }
        keep("\(pictures)-4")
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS %@", says("Add Widget"))).firstMatch
        guard add.waitForExistence(timeout: 5) else { throw XCTSkip("no Add Widget button in the gallery") }
        add.tap()
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(4)
        keep("\(pictures)-5")
        let widget = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'luminous'")).firstMatch
        XCTAssertTrue(widget.waitForExistence(timeout: 20), "the widget should show the app's word")
        XCTAssertTrue(widget.label.contains(says(text)), widget.label)
        let seconds = Int(Date().timeIntervalSince(began))
        print("TIMED \(seconds) seconds from first open to a widget with the word on it")
        XCTAssertLessThan(seconds, 120)
        widget.tap()
        let isOpen = app.wait(for: .runningForeground, timeout: 30)
        keep("\(pictures)-6")
        XCTAssertTrue(isOpen, "a tap on the widget opens the app")
    }
}

/// Uses the app the way a new person would, from first open to the widget.
final class WalkthroughTests: AppCase {
    func testFreeFromFirstOpen() {
        setUpApp()
        tap("Hear luminous")
        XCTAssertTrue(app.buttons["Share luminous"].exists)
        tap("Add luminous to favorites")
        XCTAssertTrue(app.buttons["Remove luminous from favorites"].waitForExistence(timeout: 5))
        tap("Past words")
        sees("Your last 7 days stay free.")
        tap("See Plus")
        reads("New words from\ndawn to dusk")
        tap("Close")
        tap("Favorites")
        tap("luminous")
        tap("Remove luminous from favorites")
        back()
        sees("No favorites yet")
        back()
        back()
        tap("Settings")
        tap("Level")
        tap("level-rare")
        tap("Use this level")
        tap("Topics")
        tap("Food, comes with Plus")
        sees("120 food words come with Plus.")
        back()
        // The far edge of a tile still belongs to that tile.
        app.buttons["Food, comes with Plus"].coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()
        sees("120 food words come with Plus.")
        for _ in 0..<3 { back() }
        sees("susurrus")
    }

    /// Every row in Settings leads somewhere, and there is a way back from it.
    func testEveryButtonLeadsSomewhere() {
        setUpApp()
        tap("Settings")
        for (row, text) in [("Level", "Pick a level"), ("Topics", "Choose what your"), ("Add to Lock Screen", "Touch and hold your Lock Screen"),
                            ("Add to Home Screen", "Search for Duskword"), ("Widget not showing?", "Three quick fixes"),
                            ("About the words", "real words"), ("Privacy", "Nothing is collected")] {
            tap(row)
            sees(text)
            back()
        }
        // The evening question can be tried at any hour, and turned off.
        tap("Evening question")
        sees("What does it mean?")
        XCTAssertFalse(finds("Giving off soft", within: 1), "the meaning is hidden until somebody taps")
        sees("8:00")
        keep("evening")
        tap("evening widget")
        sees("Giving off soft, steady light.")
        reads("On your iPhone, a tap on the widget opens the word here.")
        let question = app.switches["Ask me in the evening"].firstMatch
        XCTAssertEqual(question.value as? String, "1", "on from the start")
        // The switch itself sits at the end of the row, which is much longer on an iPad.
        question.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: -30, dy: 0)).tap()
        XCTAssertEqual(question.value as? String, "0")
        back()
        sees("Off")
        tap("Widget not showing?")
        tap("Refresh my widgets")
        tap("OK")
        tap("Show me how to add one")
        sees("Touch and hold your Lock Screen")
        tap("Done")
        back()
        tap("About the words")
        sees("Report a mistake")
        tap("Read the licenses")
        sees("WordNet")
        back()
        back()
        for row in ["Plus", "Words a day"] {
            tap(row)
            sees("New words from")
            tap("Privacy")
            sees("Nothing is collected")
            tap("Done")
            tap("Close")
            XCTAssertTrue(app.buttons["Restore purchase"].waitForExistence(timeout: 5), "closing the paid screen goes back to where it was opened")
        }
        back()
        tap("Past words")
        tap("luminous, Today")
        sees("Hear luminous")
    }

    /// A month on free, with every choice changed: it is all still there, and Past words has the last 7 days with the right dates.
    func testAMonthLaterOnFree() throws {
        setUpApp()
        tap("Add luminous to favorites")
        tap("Settings")
        tap("Level")
        tap("level-rare")
        tap("Use this level")
        tap("Evening question")
        app.switches["Ask me in the evening"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: -30, dy: 0)).tap()
        back()
        reopen(daysAhead: 29)
        tap("Past words")
        sees("Your last 7 days stay free.")
        let words = try XCTUnwrap(listed()["rare"]).map(\.w)
        let expected = (0..<7).map { "\(words[29 - $0]), \($0 == 0 ? "Today" : day(29 - $0, "EEE d"))" }
        XCTAssertEqual(datedRows, expected)
        let last = app.buttons[expected[6]].firstMatch
        for _ in 0..<2 { app.swipeUp() }
        sleep(1)
        keep("month-past")
        XCTAssertLessThanOrEqual(last.frame.maxY, app.staticTexts["Your last 7 days stay free."].firstMatch.frame.minY, "nothing lies over the last word")
        last.tap()
        reads(day(23, "EEEE, MMMM d"))
        back()
        back()
        tap("Settings")
        for (row, value) in [("Level", "Rare"), ("Favorites", "1"), ("Evening question", "Off"), ("Words a day", "1, or 4 with Plus"), ("Plus", "See what it adds")] {
            XCTAssertEqual(app.buttons[row].firstMatch.label, "\(row), \(value)")
        }
        tap("Evening question")
        XCTAssertEqual(app.switches["Ask me in the evening"].firstMatch.value as? String, "0")
    }

    /// Before paying, a topic shows its first three words and no more.
    func testATopicShowsThreeWordsOnFree() throws {
        setUpApp()
        tap("Settings")
        tap("Topics")
        reads("Tap a topic to see 3 of its words first.")
        for (name, key) in [("Food", "food"), ("Exams", "exams")] {
            let words = try XCTUnwrap(listed()[key])
            XCTAssertFalse(app.buttons["\(name), comes with Plus"].firstMatch.isSelected)
            tap("\(name), comes with Plus")
            reads(name)
            reads("\(words.count) \(key == "exams" ? "exam" : key) words come with Plus.")
            for word in words[..<3] { sees("\(word.w), \(word.m)") }
            for word in [words[3], words[4], words[words.count - 1]] { XCTAssertFalse(finds(word.w, within: 0.5), "\(word.w) is only for Plus") }
            keep("topic-\(key)")
            back()
        }
        tap("Food, comes with Plus")
        tap("See Plus")
        reads("New words from\ndawn to dusk")
        tap("Close")
        back()
        reads("Tap a topic to see 3 of its words first.")
        tap("See Plus")
        reads("New words from\ndawn to dusk")
    }

    /// The number on About the words is the number of words in the file, topics included.
    func testAboutTheWordsCountsAllOfThem() throws {
        let count = Set(try listed().values.joined().map(\.w)).count
        show("about")
        reads("\(count / 1000),\(String(format: "%03d", count % 1000)) real words,\neach one checked")
        reads("Said aloud, Your iPhone’s own voice reads the word, even with no internet.")
        tap("Report a mistake")
        sees("This iPhone has no mail app set up. Write to inquiries@jobcatcherapp.com instead.")
    }

    /// The pages that only say something, line by line, and the widget's faces by day and in the evening.
    func testThePagesWithFacts() {
        let pages = [
            "about": ["No made-up words, Every word is in Open English WordNet, a public dictionary database.",
                      "Written plainly, We rewrite each meaning in short, clear English and write every example.",
                      "Credits, Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary."],
            "privacy": ["Nothing is collected, Duskword has no server, no account, no ads and no tracking.",
                        "What stays on your iPhone, Your level, your topics, your favorites and the words you have met. You can export or delete them in Settings, and deleting the app deletes them too.",
                        "Payments, Apple handles them. The app only learns whether Plus is on. It never sees your name or card."],
            "help": ["3, Yesterday’s word still there?, Changes can run a few minutes late. Open the app to refresh it now."],
            "plusStatus": ["8 topics to pick from"],
        ]
        for (page, texts) in pages {
            show(page)
            texts.forEach { reads($0) }
        }
        show("faces")
        for text in ["Giving off soft, steady light.", "Magic tricks done with the hands."] { sees(text) }
        XCTAssertFalse(finds("What does it mean?", within: 1))
        show("facesEvening")
        for text in ["luminous", "prestidigitation", "flibbertigibbet"] {
            XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS 'What does it mean?'", text)).firstMatch.waitForExistence(timeout: 10), text)
        }
        for text in ["Giving off soft, steady light.", "Magic tricks done with the hands.", "A silly person who talks too much."] { XCTAssertFalse(finds(text, within: 1), text) }
    }

    /// Somebody has a page open at midnight and touches nothing.
    func testTheWordChangesAtMidnight() {
        setUpApp()
        reopen(untilMidnight: 60)
        sees("Hear luminous")
        reads(day(0, "EEEE, MMMM d"))
        XCTAssertTrue(finds("Hear ebullient", within: 90))
        reads(day(1, "EEEE, MMMM d"))
    }

    /// On iOS 27 Apple's page for a plan sometimes doesn't come up. Nobody may be kept from canceling.
    func testApplesPageThatDoesNotCome() {
        let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        app.launchArguments = ["-demo", "plusStatus", "-planPageStays", "YES"]
        app.launch()
        tap("Change or cancel")
        XCTAssertFalse(browser.wait(for: .runningForeground, timeout: 10), "one press waits for Apple's page")
        tap("Change or cancel")
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 60), "the second press opens it in the browser")
        browser.terminate()
        app.terminate()
        app.launchArguments = ["-demo", "plusStatus", "-planPageFails", "YES"]
        app.launch()
        tap("Change or cancel")
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 60), "it opens in the browser at once")
        browser.terminate()
    }

    func testPastWordsStayRightAtMidnight() {
        setUpApp()
        reopen(untilMidnight: 90)
        tap("Past words")
        XCTAssertTrue(app.buttons["luminous, Today"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["ebullient, Today"].waitForExistence(timeout: 120))
        XCTAssertEqual(datedRows, ["ebullient, Today", "luminous, \(day(0, "EEE d"))"])
        keep("past-midnight")
    }

    /// Two favorites: the last one first, each opens its own word, and one that is taken off stays off.
    func testFavoritesKeepTheirOrder() {
        setUpApp()
        tap("Add luminous to favorites")
        reopen(daysAhead: 1)
        tap("Add ebullient to favorites")
        tap("Settings")
        row("Favorites", says: "2")
        tap("Favorites")
        let old = app.buttons["luminous"].firstMatch, new = app.buttons["ebullient"].firstMatch
        XCTAssertTrue(old.waitForExistence(timeout: 10))
        XCTAssertLessThan(new.frame.minY, old.frame.minY)
        tap("luminous")
        sees("Hear luminous")
        tap("Remove luminous from favorites")
        reopen(daysAhead: 1)
        tap("Settings")
        row("Favorites", says: "1")
        tap("Favorites")
        XCTAssertTrue(new.waitForExistence(timeout: 10))
        XCTAssertFalse(old.exists)
    }

    /// The pages on the web open in Safari.
    func testLinksOpenInSafari() {
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        for (page, link) in [("settings", "Help and contact"), ("privacy", "Read the full policy"), ("plus", "Terms")] {
            show(page)
            let element = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", link)).firstMatch
            XCTAssertTrue(element.waitForExistence(timeout: 10), link)
            for _ in 0..<4 where !element.isHittable { app.swipeUp(velocity: .slow); sleep(1) }
            element.tap()
            XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 30), link)
            keep("safari-\(page)")
            safari.terminate()
        }
    }

    /// What a friend gets: the word, its meaning and the example.
    func testSharingAWord() {
        setUpApp()
        tap("Share luminous")
        sees("luminous: Giving off soft, steady light.")
        keep("share")
    }

    /// Apple's own request comes after a word has been heard to the end, a week after the first, and not again the next day.
    func testTheRatingRequestAfterHearingAWord() throws {
        setUpApp()
        tap("Settings")
        tap("Plus")
        tap("Close")
        let request = { (seconds: Int) -> XCUIElement? in
            for _ in 0..<seconds {
                for place in [self.app!, XCUIApplication(bundleIdentifier: "com.apple.springboard")] {
                    let button = place.buttons["Not Now"].firstMatch
                    if button.exists { return button }
                }
                sleep(1)
            }
            return nil
        }
        reopen(daysAhead: 8)
        XCTAssertNil(request(5), "not before a word has been heard")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hear '")).firstMatch.tap()
        let button = request(25)
        keep("rating")
        try XCTUnwrap(button, "the request comes").tap()
        reopen(daysAhead: 9)
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hear '")).firstMatch.tap()
        XCTAssertNil(request(10), "once in four months")
    }

    /// The two notices over the word of the day, and every way to answer them.
    func testNoticesOverTheWord() {
        show("newTopic")
        reads("New topic: Arts")
        reads("120 new words. Add it to your topics?")
        XCTAssertFalse(app.staticTexts["Plus has ended"].exists)
        tap("Add it")
        gone("New topic: Arts")
        tap("Settings")
        row("Topics", says: "4 on")
        tap("Topics")
        XCTAssertEqual(picked(), ["Work", "Food", "Nature", "Arts"])

        show("newTopic")
        tap("Not now")
        gone("New topic: Arts")
        tap("Settings")
        row("Topics", says: "3 on")

        // Seeing it among the topics is enough too.
        show("newTopic")
        reads("New topic: Arts")
        tap("Settings")
        tap("Topics")
        XCTAssertTrue(app.buttons["Arts, new"].waitForExistence(timeout: 10))
        back()
        back()
        XCTAssertTrue(app.buttons["Past words"].waitForExistence(timeout: 10))
        gone("New topic: Arts")

        show("ended")
        tap("Got it")
        gone("Plus has ended")
        show("ended")
        tap("See Plus")
        reads("New words from\ndawn to dusk")
        tap("Close")
        reads("Plus has ended")
    }

    /// The page with the prices, button by button.
    func testThePricesPage() {
        show("plus")
        for text in ["New words from\ndawn to dusk", "Meet 4 words a day, 3 of them from\ntopics you pick, and keep every one", "And a new topic of 30 words\nin every monthly update",
                     "A new word at 7 AM, 11 AM, 3 PM and 7 PM"] { reads(text) }
        let month = app.buttons["monthly"].firstMatch, year = app.buttons["yearly"].firstMatch, subscribe = app.buttons["subscribe"].firstMatch
        XCTAssertEqual([month.label, year.label, subscribe.label], ["Monthly, $4.99, a month", "Yearly, $14.99, a year", "Subscribe for $4.99 a month"])
        XCTAssertEqual([month.isSelected, year.isSelected, subscribe.isEnabled], [true, false, true])
        year.tap()
        reads("$14.99 charged today. Renews every year at $14.99 until you cancel, any time, in Settings.")
        XCTAssertEqual([month.isSelected, year.isSelected], [false, true])
        XCTAssertEqual(subscribe.label, "Subscribe for $14.99 a year")
        month.tap()
        XCTAssertEqual(subscribe.label, "Subscribe for $4.99 a month")
        tap("Privacy")
        sees("Nothing is collected")
        tap("Done")

        show("failed")
        reads("Nothing was charged")
        reads("The App Store did not complete the payment. Your free word a day carries on.")
        tap("Not now")
        gone("Nothing was charged")
    }

    /// For somebody who has Plus.
    func testPlusAndTopicsOnceTheyArePaidFor() {
        show("plusStatus")
        for text in ["New words at 7\u{A0}AM, 11\u{A0}AM, 3\u{A0}PM and 7\u{A0}PM", "A new topic in every monthly update", "Every past word, kept"] { reads(text) }
        XCTAssertTrue(app.buttons["Change or cancel"].exists)
        XCTAssertFalse(app.buttons["See Plus"].exists)
        back()

        show("topicsOn")
        reads("Pick your topics")
        XCTAssertEqual(picked(), ["Work", "Food", "Nature"])
        tap("Arts")
        tap("Food")
        XCTAssertEqual(picked(), ["Work", "Nature", "Arts"])
        for name in ["Work", "Nature", "Arts"] { tap(name) }
        reads("With no topic picked, the other 3 words come from all of them.")
        XCTAssertFalse(app.buttons["See Plus"].exists)

        show("settingsPlus")
        tap("Words a day")
        reads("Plus is on")
        back()
        tap("Plus")
        reads("Plus is on")

        show("pastPlus")
        sees("glade")
        XCTAssertFalse(app.buttons["See Plus"].exists, "nothing is sold to somebody who has paid")
        tap(datedRows[0])
        reads("Friday, February 12")
        sees("Hear glade")
    }

    /// Setup, the other way through: another level, no Lock Screen, no Home Screen.
    func testSkippingThroughSetup() {
        app.launch()
        reads("A word\nto carry\ntoday")
        tap("Choose a level")
        let levels = ["familiar", "sharp", "rare"].map { app.buttons["level-\($0)"].firstMatch }
        XCTAssertTrue(levels[2].waitForExistence(timeout: 10))
        XCTAssertEqual(levels.map(\.isSelected), [false, true, false])
        XCTAssertEqual(levels.map(\.label), ["Familiar. Words you half know. For example, candid", "Sharp. Words worth using more. For example, luminous", "Rare. Words few people use. For example, susurrus"])
        levels[0].tap()
        XCTAssertEqual(levels.map(\.isSelected), [true, false, false])
        tap("Show my first word")
        reads("Your first word")
        sees("candid")
        tap("Put it on my iPhone")
        for text in ["1, Touch and hold your Lock Screen, then tap Customize", "2, Tap Add Widgets, then Duskword", "3, Tap the word, then Done"] { reads(text) }
        tap("Skip to Home Screen")
        for text in ["1, Touch and hold an empty spot, tap Edit, then Add Widget", "2, Search for Duskword", "3, Pick a size, then tap Add Widget"] { reads(text) }
        tap("Not now")
        tap("Settings")
        row("Level", says: "Familiar")
        row("Favorites", says: nil)
        row("Evening question", says: "On")
        tap("Add to Home Screen")
        reads("1, Touch and hold an empty spot, tap Edit, then Add Widget")
        XCTAssertFalse(app.buttons["Not now"].exists)
        tap("Done")
        tap("Widget not showing?")
        for text in ["1, Open Duskword once, A new widget needs the app to have been opened first.", "2, Not in the list of apps?, Restart your iPhone, then look for Duskword again."] { reads(text) }
        tap("Refresh my widgets")
        sees("Done. Your widgets will show today’s word in a moment.")
    }

    /// A widget can be a day behind. A tap on it opens the word it was showing.
    func testATapOnAnOldWidget() throws {
        setUpApp()
        reopen(daysAhead: 1)
        sees("Hear ebullient")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let first = try XCTUnwrap(calendar.date(from: DateComponents(year: 2001, month: 1, day: 1)))
        let today = try XCTUnwrap(calendar.dateComponents([.day], from: first, to: Date()).day)
        app.open(try XCTUnwrap(URL(string: "duskword://word/\(today)/0")))
        sees("Hear luminous")
        reads(day(0, "EEEE, MMMM d"))
        back()
        sees("Hear ebullient")
    }

    /// Screens with a made-up history on a fixed day, word for word.
    func testWhatTheScreensSay() {
        let screens: [(String, [String])] = [
            ("today", ["Friday, February 12", "quell", "verb", "To calm or put a stop to.", "One phone call helped quell the rumor."]),
            ("ended", ["Plus has ended", "You are back to one free word a day. Your topics and past words are saved if you return."]),
            ("past", ["quell, Today", "meander, Thu 11", "ephemeral, Wed 10", "terse, Tue 9", "lofty, Mon 8", "ebullient, Sun 7", "luminous, Sat 6"]),
            ("pastPlus", ["glade, Today, 7 PM"]),
            ("plusStatus", ["Plus is on", "Your monthly plan renews on March\u{A0}10, 2027."]),
            ("switching", ["Your monthly plan changes to yearly on March\u{A0}10, 2027."]),
            ("paymentFailed", ["Plus is on", "Your last payment didn’t go through. Plus stays on while Apple tries again."]),
            ("settingsPlus", ["Topics, 3 on", "Words a day, 4", "Plus, On, renews Mar 10"]),
            ("topic", ["120 food words come with Plus."]),
            ("plus", ["Subscribe for $4.99 a month", "$4.99 charged today. Renews every month at $4.99 until you cancel, any time, in Settings."]),
            ("plusYearly", ["Subscribe for $14.99 a year", "$14.99 charged today. Renews every year at $14.99 until you cancel, any time, in Settings."]),
        ]
        for (screen, texts) in screens {
            show(screen)
            if screen == "past" {
                sees("Your last 7 days")
                XCTAssertEqual(datedRows, texts)
            } else if screen == "pastPlus" {
                sees("glade")
                XCTAssertTrue(datedRows.first?.replacingOccurrences(of: "\u{202F}", with: " ") == texts[0], "\(datedRows)")
            } else {
                texts.forEach { reads($0) }
                if screen == "paymentFailed" { keep(screen) }
            }
        }
    }

    func testPeopleCanWriteToUsAndTakeOrDeleteTheirWords() {
        setUpApp()
        tap("Add luminous to favorites")
        tap("Settings")
        tap("Send feedback")
        // A simulator has no mail app, like some people's iPhones.
        sees("Write to")
        tap("OK")
        tap("Export my words")
        sees("Duskword")
        keep("export")
        let close = app.buttons["Close"].firstMatch
        if close.waitForExistence(timeout: 5) { close.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        tap("Delete my words")
        keep("delete")
        tap("Cancel")
        row("Favorites", says: "1")
        tap("Delete my words")
        sees("Your level, topics and Plus stay as they are.")
        tap("Delete")
        row("Favorites", says: nil)
        back()
        XCTAssertTrue(app.buttons["Add luminous to favorites"].waitForExistence(timeout: 5))
        sees("luminous")
        reopen()
        sees("luminous")
        tap("Settings")
        row("Favorites", says: nil)
    }

    /// The other tests ask for what is read aloud. This one looks at the picture, in case something else is drawn.
    func testWhatIsDrawn() throws {
        show("plus")
        try draws(["New words from", "dawn to dusk", "7 AM", "11 AM", "3 PM", "7 PM", "Monthly", "$4.99", "Yearly", "$14.99", "Subscribe for $4.99 a month"])
        tap("yearly")
        try draws(["Subscribe for $14.99 a year"])
        show("level")
        try draws(["Familiar", "Words you half know", "candid", "Sharp", "Words worth using more", "luminous", "Rare", "Words few people use", "susurrus"])
        show("first")
        try draws(["luminous", "LOO-min-us", "adjective", "Giving off soft,"])
        show("topicsOn")
        try draws(["Work", "People", "Feelings", "Debate", "Food", "Nature"])
        show("newTopic")
        tap("Settings")
        tap("Topics")
        app.swipeUp()
        try draws(["Arts", "New", "Exams"])
    }

    /// Reads the letters in a picture of the screen.
    private func draws(_ texts: [String], file: StaticString = #filePath, line: UInt = #line) throws {
        var missing = texts, seen: [String] = []
        for _ in 0..<5 where !missing.isEmpty {
            sleep(2)
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["en-US"]
            request.usesLanguageCorrection = false
            try VNImageRequestHandler(cgImage: XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)).perform([request])
            seen = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            let all = seen.joined(separator: " ").lowercased()
            missing = texts.filter { !all.contains($0.lowercased()) }
        }
        XCTAssertEqual(missing, [], "not drawn. Seen: \(seen)", file: file, line: line)
    }

    /// The level is asked once, also when setup is left halfway.
    func testSetupCarriesOnWhereItStopped() {
        app.launch()
        tap("Choose a level")
        tap("level-rare")
        tap("Show my first word")
        sees("susurrus")
        reopen()
        sees("Your first word")
        sees("susurrus")
        tap("Not now")
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        reopen()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        sees("susurrus")
    }

    /// The Home Screen belongs to iOS and its menus move between versions, so this one is for pictures.
    func testWidgetOnTheHomeScreen() throws {
        app.launchArguments += ["-pictureTime", "day"]
        try addWidget(expecting: "Giving off soft", pictures: "home")
    }

    /// The large one, left on the Home Screen for the App Store pictures.
    func testLargeWidgetForTheStore() throws {
        app.launchArguments += ["-pictureTime", "day"]
        try addWidget(expecting: "Giving off soft", pictures: "large", size: 2)
    }

    /// The same widget after 8 PM.
    func testWidgetAsksInTheEvening() throws {
        app.launchArguments += ["-pictureTime", "night"]
        try addWidget(expecting: "What does it mean?", pictures: "night")
    }

    /// As above, for the Lock Screen.
    func testWidgetOnTheLockScreen() throws {
        app.launchArguments += ["-pictureTime", "day"]
        setUpApp()
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard"), lock = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: lock) else { throw XCTSkip("this Xcode cannot lock the phone") }
        let named = { (text: String) in home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch }
        XCUIDevice.shared.perform(lock)
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2.5)
        sleep(2)
        keep("lock-1")
        guard home.buttons["Customize"].waitForExistence(timeout: 4) else { throw XCTSkip("no Customize button") }
        home.buttons["Customize"].firstMatch.tap()
        // The boxes for widgets take a few seconds to show. This one sits at the bottom of an empty Lock Screen since iOS 26.
        let box = home.buttons["grouped-widgets-reticle-view"].firstMatch
        guard box.waitForExistence(timeout: 20) else { print(home.debugDescription); throw XCTSkip("no box for widgets") }
        sleep(2)
        keep("lock-2")
        box.tap()
        sleep(4)
        keep("lock-3")
        let row = named("Duskword")
        for _ in 0..<4 where !(row.exists && row.isHittable) {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).press(forDuration: 0.1, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
            sleep(1)
        }
        keep("lock-4")
        guard row.exists else { print(home.debugDescription); throw XCTSkip("not in the list") }
        row.tap()
        sleep(3)
        keep("lock-5")
        let widget = home.buttons["Duskword, Word and meaning"].firstMatch
        guard widget.waitForExistence(timeout: 5) else { print(home.debugDescription); throw XCTSkip("no widget to pick") }
        widget.tap()
        sleep(2)
        keep("lock-6")
        for _ in 0..<2 where !(home.buttons["Done"].exists && home.buttons["Done"].isHittable) {
            let close = home.buttons.matching(NSPredicate(format: "label IN {'Close', 'close', 'xmark'}")).firstMatch
            if close.exists { close.tap() } else { home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap() }
            sleep(2)
        }
        keep("lock-7")
        guard home.buttons["Done"].exists else { print(home.debugDescription); throw XCTSkip("no Done button") }
        home.buttons["Done"].firstMatch.tap()
        sleep(3)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(3)
        keep("lock-8")
        print(home.debugDescription)
        XCTAssertTrue(named("luminous").exists || named("Word and meaning").exists, "the Lock Screen should show the app's word")
    }
}
