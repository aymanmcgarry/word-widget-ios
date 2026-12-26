import StoreKitTest
import XCTest

/// Every screen in Arabic, in the version of the app that has it: `bash ci/mac.sh 26` with the step "arabic".
/// Fails on a text left in English, cut-off text, something off the screen, a page that isn't turned around, and the wrong digits.
/// Broken letters and wrong arrows it doesn't see: somebody has to look at the pictures it keeps.
final class ArabicTests: AppCase {
    /// The English words, their sentences and names stay in Latin letters.
    private lazy var english: Set<String> = {
        struct Entry: Decodable { let w: String, e: String }
        let file = Bundle(for: Self.self).url(forResource: "words", withExtension: "json")!
        let lists = try! JSONDecoder().decode([String: [Entry]].self, from: Data(contentsOf: file))
        return Set(lists.values.joined().flatMap { [$0.w, $0.e] } + ["Plus", "Duskword"])
    }()

    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["ARABIC"] != nil, "the English version has no Arabic")
        try super.setUpWithError()
        arabic = ["Choose a level": "اختيار المستوى", "Show my first word": "عرض كلمتي الأولى", "Put it on my iPhone": "إضافتها إلى", "I’ve added it": "أضفتها",
                  "Search for Duskword": "ابحث عن", "Settings": "الإعدادات", "Edit": "تعديل", "Add Widget": "إضافة أداة", "Done": "تم", "Close": "إغلاق",
                  "What does it mean?": "ما معناها؟", "See Plus": "عرض", "Arts": "الفنون", "Pick your topics": "اختر مواضيعك"]
    }

    private func open(_ arguments: [String], in region: String) {
        app.terminate()
        app.launchArguments = arguments + ["-AppleLanguages", "(ar)", "-AppleLocale", region]
        app.launch()
    }

    /// Saudi Arabia writes ٧ and the Emirates 7.
    func testEveryScreenInSaudiArabia() throws { try look(at: AuditTests.screens + ["faces", "facesEvening"], in: "ar_SA", wrongDigits: "0123456789") }
    func testMainScreensInTheEmirates() throws {
        try look(at: ["today", "pastPlus", "settingsPlus", "topicsOn", "topic", "plus", "plusStatus", "about", "help", "evening"], in: "ar_AE", wrongDigits: "٠١٢٣٤٥٦٧٨٩")
    }

    private func look(at screens: [String], in region: String, wrongDigits: String) throws {
        continueAfterFailure = true
        var report: [String] = []
        for screen in screens {
            open(["-demo", screen], in: region)
            sleep(2)
            keep("\(region)-\(screen)")
            let window = app.windows.firstMatch.frame
            var found: [XCUIElementSnapshot] = []
            func collect(_ element: XCUIElementSnapshot) { found.append(element); element.children.forEach(collect) }
            collect(try app.snapshot())
            for element in found where [.staticText, .button, .switch, .link].contains(element.elementType) {
                let label = element.label
                if !isRight(label, on: screen) { report.append("\(screen): in English: \(label.prefix(80))") }
                if has(label, from: "؀", to: "ۿ"), !label.contains("$"), !label.contains("CC BY"), label.contains(where: { wrongDigits.contains($0) }) {
                    report.append("\(screen): the wrong digits: \(label.prefix(80))")
                }
                if !element.frame.isEmpty, !label.isEmpty, element.frame.minX < window.minX - 1 || element.frame.maxX > window.maxX + 1 {
                    report.append("\(screen): off the screen: \(label.prefix(40)) \(element.frame.integral)")
                }
            }
            // The way back, the level's mark and the way out of the prices change sides.
            let bar = app.navigationBars.firstMatch
            if screen == "today" {
                if app.buttons["الإعدادات"].firstMatch.frame.midX > window.midX { report.append("today: not turned around") }
            } else if screen.hasPrefix("plus"), screen != "plusStatus" {
                if app.buttons["إغلاق"].firstMatch.frame.midX > window.midX { report.append("\(screen): not turned around") }
            } else if bar.exists, bar.buttons.count > 0, !["welcome", "ended", "newTopic"].contains(screen) {
                if bar.buttons.firstMatch.frame.midX < window.midX, bar.buttons.count == 1 { report.append("\(screen): not turned around") }
            }
            try app.performAccessibilityAudit(for: .textClipped) { issue in
                // A text that ends in a name is reported although all of it shows (looked at on December 26, 2026):
                // Apple's check counts the invisible marks around the name.
                let endsInAName = issue.element?.label.hasSuffix("\u{2069}") ?? false
                if screen != "failed", !screen.hasPrefix("faces"), !endsInAName { report.append("\(screen): cut off: \(issue.element?.label.prefix(60) ?? "?")") }
                return true
            }
        }
        report.forEach { print("AUDIT \($0)") }
        XCTAssertEqual(report, [], "see the AUDIT lines in the log")
    }

    private func has(_ text: String, from: Unicode.Scalar, to: Unicode.Scalar) -> Bool { text.unicodeScalars.contains { (from...to).contains($0) } }

    /// Arabic, or one of the things that stay as they are: an English word or sentence, /ˈlumɪnəs/, a price, the licenses.
    private func isRight(_ label: String, on screen: String) -> Bool {
        if !has(label, from: "A", to: "z") || has(label, from: "؀", to: "ۿ") { return true }
        return screen == "licenses" || english.contains(label) || label.hasPrefix("/") || label.hasPrefix("$") || label.hasPrefix("US$")
    }

    /// Paying in Arabic, with Apple's pretend store. Works on iOS 26.2 only.
    func testBuyingPlus() throws {
        let store = try SKTestSession(configurationFileNamed: "Duskword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        defer { store.clearTransactions() }
        app.launchArguments += ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"]
        setUpArabicApp()
        tap("Settings")
        app.buttons["Topics"].firstMatch.tap()
        tapContaining("عرض")
        sees("يتجدد الاشتراك كل شهر مقابل")
        XCTAssertTrue(finds("$"), "the price comes from the App Store")
        tap("yearly")
        sees("يتجدد الاشتراك كل سنة مقابل")
        keep("arabic-shop")
        tap("subscribe")
        sees("Pick your topics")
        tap("Arts")
        tap("Done")
        // The three topics that were on, and one more: the form for 3 to 10.
        sees("مواضيع")
        sees("يتجدد في")
        keep("arabic-bought")
    }

    /// With the iPhone itself in Arabic, because a widget takes its language from there.
    func testWidgetOnTheHomeScreen() throws {
        app.launchArguments += ["-pictureTime", "day"]
        setUpArabicApp()
        try addWidget(expecting: "يشعّ ضوءًا", pictures: "arabic-home", isSetUp: true)
    }

    func testWidgetAsksInTheEvening() throws {
        app.launchArguments += ["-pictureTime", "night"]
        setUpArabicApp()
        try addWidget(expecting: "What does it mean?", pictures: "arabic-night", size: 2, isSetUp: true)
    }

    private func tapContaining(_ text: String) {
        let button = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "no button with \(text)")
        button.tap()
    }

    /// Names in an Arabic text have invisible marks around them, so these buttons are found by the words before the name.
    private func setUpArabicApp() {
        app.launch()
        tap("Choose a level")
        tap("Show my first word")
        sees("luminous")
        tapContaining("إضافتها إلى")
        tap("I’ve added it")
        sees("Search for Duskword")
        sleep(1)
        tap("I’ve added it")
        XCTAssertTrue(app.buttons["الإعدادات"].waitForExistence(timeout: 10))
    }
}
