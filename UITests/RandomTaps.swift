import XCTest

/// Five minutes of taps in random places, three times. The app must still be running and still usable after each.
final class RandomTaps: AppCase {
    func testFirstFiveMinutes() { wander(seed: 1) }
    func testSecondFiveMinutes() { wander(seed: 2) }
    func testThirdFiveMinutes() { wander(seed: 3) }

    private func wander(seed: UInt64) {
        setUpApp()
        app.launchArguments = []
        var dice = seed
        func roll() -> Double {
            dice = dice &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(dice >> 33) / Double(1 << 31)
        }
        let window = app.windows.firstMatch, end = Date().addingTimeInterval(300)
        while Date() < end {
            // Below the clock and above the home bar, so that the taps stay in this app.
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.03 + roll() * 0.94, dy: 0.07 + roll() * 0.87)).tap()
            // The terms and the App Store's own pages open other apps. That is right, so come back and go on.
            if app.state == .runningBackground || app.state == .runningBackgroundSuspended { app.activate() }
            XCTAssertNotEqual(app.state, .notRunning, "the app crashed")
        }
        reopen()
        sees("Hear ")
    }
}
