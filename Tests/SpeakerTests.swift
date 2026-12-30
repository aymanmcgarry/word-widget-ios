import XCTest
@testable import Duskword

@MainActor
final class SpeakerTests: XCTestCase {
    /// Two taps, one right after the other: the screen doesn't wait for the sound, and only the second word is said.
    func testOnlyTheLastWordAskedForIsSaid() async throws {
        let speaker = Speaker.shared, before = speaker.finished, began = Date()
        speaker.say("luminous")
        speaker.say("quell")
        XCTAssertLessThan(Date().timeIntervalSince(began), 1, "the screen would stand still")
        XCTAssertTrue(speaker.isSpeaking, "it is on its way")
        let end = Date(timeIntervalSinceNow: 120)
        while speaker.finished == before, Date() < end { try await Task.sleep(for: .milliseconds(200)) }
        try await Task.sleep(for: .seconds(4))
        XCTAssertEqual(speaker.finished, before + 1)
        XCTAssertFalse(speaker.isSpeaking)
    }
}
