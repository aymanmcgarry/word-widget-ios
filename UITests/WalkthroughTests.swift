import StoreKitTest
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
        let button = app.buttons["BackButton"].firstMatch
        if button.exists, button.isHittable { button.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
    }

    /// Closes the app for good and opens it again with everything it had saved.
    func reopen(daysAhead: Int = 0) {
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
        app.launchArguments = ["-daysAhead", "\(daysAhead)"]
        app.launch()
    }

    func setUpApp() {
        app.launch()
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
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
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
        keep("evening")
        tap("evening widget")
        sees("Giving off soft, steady light.")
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
        let list = try JSONDecoder().decode([String: [ListedWord]].self, from: Data(contentsOf: XCTUnwrap(Bundle(for: Self.self).url(forResource: "words", withExtension: "json"))))
        let words = try XCTUnwrap(list["rare"]).map(\.w)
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

    private struct ListedWord: Decodable { let w: String }

    /// Screens with a made-up history on a fixed day, Friday, February 12, 2027, word for word.
    func testWhatTheScreensSay() {
        let screens: [(String, [String])] = [
            ("today", ["Friday, February 12"]),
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
            app.terminate()
            app.launchArguments = ["-demo", screen]
            app.launch()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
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
        tap("Delete my words")
        tap("Delete")
        back()
        sees("luminous")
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
