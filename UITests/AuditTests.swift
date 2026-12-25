import XCTest

/// Apple's automatic accessibility check on every screen: button size, cut-off text, unnamed buttons and the rest.
/// Two of its subjects are only written down as notes, because they are measured better elsewhere:
/// - Contrast: `scripts/check_glows.py` works it out for every glow. Over moving colors Apple's check guesses.
/// - Text size: text grows up to a limit, and small copies of a widget don't grow, which this reports each time. The pictures
///   with the largest text size show what really happens.
/// And on the failed payment, the page behind the message is hidden on purpose, which it reports as text nobody can reach.
final class AuditTests: AppCase {
    static let screens = ["welcome", "level", "first", "lock", "home", "today", "ended", "past", "pastPlus", "favorites", "noFavorites", "settings", "settingsPlus", "topics", "topicsOn",
                          "topic", "plus", "plusYearly", "failed", "plusStatus", "switching", "newTopic", "evening", "help", "about", "privacy", "licenses"]

    func testEveryScreen() throws {
        continueAfterFailure = true
        var report: [String] = []
        for screen in Self.screens {
            app.terminate()
            app.launchArguments = ["-demo", screen]
            app.launch()
            sleep(1)
            try app.performAccessibilityAudit { issue in
                let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame.integral)" } ?? "no element"
                let isNote = issue.auditType == .contrast || issue.auditType == .dynamicType
                    || (screen == "failed" && issue.auditType == .elementDetection)
                let line = "\(screen) | \(issue.auditType.rawValue) | \(issue.compactDescription) | \(element)"
                if isNote { print("NOTE \(line)") } else { report.append("AUDIT \(line)") }
                return true
            }
        }
        report.forEach { print($0) }
        XCTAssertEqual(report, [], "see the AUDIT lines in the log")
    }

    /// A picture of every screen, for iPhones whose pictures the Mac cannot take from outside, such as the iPhone Duo.
    func testPicturesOfEveryScreen() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["PICTURES"] != nil, "only where ci/mac.sh asks for it")
        for screen in Self.screens + ["faces", "facesEvening"] {
            app.terminate()
            app.launchArguments = ["-demo", screen]
            app.launch()
            sleep(2)
            keep("screen-\(screen)")
        }
    }
}
