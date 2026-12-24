import XCTest

/// Apple's automatic accessibility check on every screen: contrast, button size, cut-off text, unnamed buttons, text size.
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
                report.append("AUDIT \(screen) | \(issue.auditType.rawValue) | \(issue.compactDescription) | \(element)")
                return true
            }
        }
        report.forEach { print($0) }
        XCTAssertEqual(report, [], "see the AUDIT lines in the log")
    }
}
