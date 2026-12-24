#if canImport(AVFoundation)
import AVFoundation
#endif
import XCTest
@testable import Aptword

/// Years of use, odd dates, damaged files and every spoken word.
final class LastingTests: XCTestCase {
    private let words = WordList.bundled
    private let zone = TimeZone(identifier: "America/Chicago")!

    private func moment(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testADamagedSaveKeepsTheGoodPart() throws {
        var diary = Diary(level: .rare), day = Moment(day: 100, minute: 540).date(in: zone)
        diary.catchUp(to: day, in: zone, words: words)
        day.addTimeInterval(3 * 86_400)
        diary.catchUp(to: day, in: zone, words: words)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(diary)) as? [String: Any])
        var past = try XCTUnwrap(json["past"] as? [Any])
        XCTAssertEqual(past.count, 4)
        past[1] = ["slot": "half writ"]
        json["past"] = past
        json["topics"] = ["food", "gone"]
        let read = try JSONDecoder().decode(Diary.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(read.level, .rare)
        XCTAssertEqual(read.topics, [.food])
        XCTAssertEqual(read.past, [diary.past[0], diary.past[2], diary.past[3]])
        json["past"] = 7
        json["level"] = "purple"
        XCTAssertNoThrow(try JSONDecoder().decode(Diary.self, from: JSONSerialization.data(withJSONObject: json)))
    }

    func testRubbishInTheSaveStartsAfresh() {
        let defaults = UserDefaults(suiteName: "rubbish")!
        defer { defaults.removePersistentDomain(forName: "rubbish") }
        defaults.set(Data("{\"level\":\"ra".utf8), forKey: "diary")
        XCTAssertNil(DiaryStore(defaults: defaults).load())
    }

    /// Ten years of Plus is far more than anybody will have.
    func testTenYearsOpenInUnderTwoSeconds() {
        let defaults = UserDefaults(suiteName: "years")!
        defer { defaults.removePersistentDomain(forName: "years") }
        let start = Moment(day: 6000, minute: 540).date(in: zone)
        var diary = Diary(level: .sharp)
        diary.setPlus(from: start, to: .distantFuture, at: start, in: zone, words: words)
        // Written a month at a time, as it would be by somebody who opens the app now and then.
        for month in 1...120 { diary.catchUp(to: start.addingTimeInterval(Double(month) * 30.4 * 86_400), in: zone, words: words) }
        XCTAssertGreaterThan(diary.past.count, 14_000)
        let store = DiaryStore(defaults: defaults), end = start.addingTimeInterval(3650 * 86_400)
        store.save(diary)
        let began = Date()
        var opened = store.load()!
        opened.catchUp(to: end, in: zone, words: words)
        XCTAssertGreaterThan(opened.history(at: end, in: zone).count, 14_000)
        XCTAssertFalse(WordTime.list(opened, from: end, days: 14, words: words).isEmpty)
        XCTAssertLessThan(Date().timeIntervalSince(began), 2)
    }

    func testLeapDayAndNewYear() {
        for (year, month, day) in [(2028, 2, 28), (2026, 12, 31), (2027, 12, 31)] {
            var diary = Diary(level: .sharp)
            for step in 0...2 {
                diary.catchUp(to: moment(year, month, day, in: zone).addingTimeInterval(Double(step) * 86_400), in: zone, words: words)
                XCTAssertEqual(diary.past.count, step + 1)
            }
        }
        XCTAssertEqual(Moment(moment(2028, 3, 1, in: zone), in: zone).day - Moment(moment(2028, 2, 28, in: zone), in: zone).day, 2)
    }

    func testFlyingEastGivesTheNextWordOnce() {
        let sydney = TimeZone(identifier: "Australia/Sydney")!
        var diary = Diary(level: .sharp)
        let evening = moment(2026, 12, 31, 20, in: zone)
        diary.catchUp(to: evening, in: zone, words: words)
        diary.catchUp(to: evening.addingTimeInterval(60), in: sydney, words: words)
        XCTAssertEqual(diary.past.count, 2)
        XCTAssertEqual(diary.past[1].at.day, diary.past[0].at.day + 1)
        diary.catchUp(to: evening.addingTimeInterval(3600), in: sydney, words: words)
        XCTAssertEqual(diary.past.count, 2)
    }

    /// The days are counted on the ordinary calendar, whatever calendar the iPhone shows.
    func testDaysDoNotDependOnTheCalendarOnShow() {
        let date = moment(2026, 12, 25, in: zone)
        XCTAssertEqual(Moment(date, in: zone).day, 9489)
        for id in ["th_TH@calendar=buddhist", "de_DE", "ar_EG", "ja_JP@calendar=japanese"] {
            XCTAssertFalse(date.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(Locale(identifier: id))).isEmpty)
        }
    }

    #if canImport(AVFoundation)
    /// The voice makes real sound for all 2,058 words.
    @MainActor
    func testEveryWordCanBeHeard() async throws {
        guard let voice = AVSpeechSynthesisVoice(language: "en-US") else { throw XCTSkip("this simulator has no English voice") }
        let speaker = AVSpeechSynthesizer()
        var silent: [String] = []
        for word in words.all {
            let speech = AVSpeechUtterance(string: word.text)
            speech.voice = voice
            let heard = SoundCount()
            let done = expectation(description: word.text)
            speaker.write(speech) { buffer in
                guard let sound = buffer as? AVAudioPCMBuffer else { return }
                if heard.add(Int(sound.frameLength)) { done.fulfill() }
            }
            await fulfillment(of: [done], timeout: 20)
            if heard.total < 1000 { silent.append(word.text) }
        }
        XCTAssertEqual(silent, [])
    }
    #endif
}

/// Adds up the sound of one word. The last piece is empty.
private final class SoundCount: @unchecked Sendable {
    private let lock = NSLock()
    private var isDone = false
    private(set) var total = 0

    /// True once, at the end.
    func add(_ frames: Int) -> Bool {
        lock.withLock {
            total += frames
            guard frames == 0, !isDone else { return false }
            isDone = true
            return true
        }
    }
}
