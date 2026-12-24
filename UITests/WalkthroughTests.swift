import StoreKitTest
import XCTest

/// Uses the app the way a new person would, from first open to the widget and to Plus.
final class WalkthroughTests: XCTestCase {
    private var app: XCUIApplication!
    private var store: SKTestSession!

    override func setUpWithError() throws {
        continueAfterFailure = false
        store = try SKTestSession(configurationFileNamed: "Aptword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        app = XCUIApplication()
        app.launchArguments = ["-reset", "YES"]
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func tap(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "no button \(name)", file: file, line: line)
        button.tap()
    }

    private func sees(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 10), "no text \(text)", file: file, line: line)
    }

    private func setUpApp() {
        app.launch()
        tap("Choose a level")
        tap("Show my first word")
        sees("luminous")
        tap("Put it on my iPhone")
        tap("I’ve added it")
        sees("Search for Aptword")
        tap("I’ve added it")
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        sees("luminous")
    }

    func testFreeFromFirstOpen() {
        setUpApp()
        tap("Hear luminous")
        tap("Past words")
        sees("Your last 7 days stay free.")
        app.navigationBars.buttons.firstMatch.tap()
        tap("Settings")
        tap("Level")
        tap("level-rare")
        tap("Use this level")
        tap("Topics")
        tap("Food, comes with Plus")
        sees("120 food words come with Plus.")
        app.navigationBars.buttons.firstMatch.tap()
        // The far edge of a tile still belongs to that tile.
        app.buttons["Food, comes with Plus"].coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()
        sees("120 food words come with Plus.")
        for _ in 0..<3 { app.navigationBars.buttons.firstMatch.tap() }
        sees("susurrus")
    }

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
        store.clearTransactions()
    }

    /// The Home Screen belongs to iOS and its menus move between versions, so this one is for pictures.
    func testWidgetOnTheHomeScreen() throws {
        setUpApp()
        XCUIDevice.shared.press(.home)
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 3)
        sleep(1)
        keep("home-1")
        guard home.buttons["Edit"].waitForExistence(timeout: 5) else { throw XCTSkip("no Edit button") }
        home.buttons["Edit"].tap()
        guard home.buttons["Add Widget"].waitForExistence(timeout: 5) else { throw XCTSkip("no Add Widget button") }
        home.buttons["Add Widget"].tap()
        let search = home.searchFields.firstMatch
        guard search.waitForExistence(timeout: 10) else { throw XCTSkip("no search field") }
        search.tap()
        search.typeText("Aptword")
        sleep(2)
        keep("home-2")
        let found = home.collectionViews.cells.matching(NSPredicate(format: "label CONTAINS 'Aptword'")).firstMatch
        let row = found.exists ? found : home.staticTexts["Aptword"].firstMatch
        guard row.waitForExistence(timeout: 5) else { throw XCTSkip("not in the list") }
        row.tap()
        sleep(3)
        keep("home-3")
        home.swipeLeft()
        sleep(2)
        keep("home-4")
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        guard add.waitForExistence(timeout: 5) else { throw XCTSkip("no Add Widget button in the gallery") }
        add.tap()
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(4)
        keep("home-5")
        let widget = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'luminous'")).firstMatch
        XCTAssertTrue(widget.waitForExistence(timeout: 20), "the widget should show the app's word")
        widget.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    /// As above, for the Lock Screen.
    func testWidgetOnTheLockScreen() throws {
        setUpApp()
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard"), lock = NSSelectorFromString("pressLockButton")
        guard XCUIDevice.shared.responds(to: lock) else { throw XCTSkip("this Xcode cannot lock the phone") }
        XCUIDevice.shared.perform(lock)
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2.5)
        sleep(2)
        keep("lock-1")
        guard home.buttons["Customize"].waitForExistence(timeout: 4) else { throw XCTSkip("no Customize button") }
        home.buttons["Customize"].firstMatch.tap()
        sleep(3)
        keep("lock-2")
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.33)).tap()
        sleep(3)
        keep("lock-3")
        let row = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Aptword'")).firstMatch
        for _ in 0..<3 where !row.isHittable { home.swipeUp(); sleep(1) }
        keep("lock-4")
        guard row.exists else { throw XCTSkip("not in the list") }
        row.tap()
        sleep(3)
        keep("lock-5")
    }
}
