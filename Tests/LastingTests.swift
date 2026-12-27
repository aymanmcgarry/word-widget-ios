#if canImport(AVFoundation)
import AVFoundation
#endif
import XCTest
@testable import Duskword

/// Years of use, odd dates, damaged files and every spoken word.
final class LastingTests: XCTestCase {
    private let words = WordList.bundled
    private let zone = TimeZone(identifier: "America/Chicago")!

    private func moment(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9, in zone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// The widget reads what the app saved: the evening switch, and where Plus begins and ends.
    func testTheWidgetFollowsWhatWasSavedAndPaid() {
        func at(_ day: Int, _ hour: Int = 9) -> Date { Moment(day: day, minute: hour * 60).date(in: zone) }
        let defaults = UserDefaults(suiteName: "widget")!
        defer { defaults.removePersistentDomain(forName: "widget") }
        let store = DiaryStore(defaults: defaults)
        func times(from start: Date? = nil, to end: Date? = nil) -> [WordTime] {
            WordTime.list(in: store, plusFrom: start, to: end, from: at(100), days: 4, in: zone, words: words)
        }
        XCTAssertEqual(times(), [WordTime(date: at(100), word: nil)], "nothing before a level is picked")
        var diary = Diary(level: .sharp)
        diary.catchUp(to: at(100), in: zone, words: words)
        store.save(diary)
        XCTAssertEqual(times().filter(\.asks).map(\.date), [at(100, 20), at(101, 20), at(102, 20), at(103, 20)])
        store.asksInTheEvening = false
        XCTAssertEqual(times().map(\.date), [at(100), at(101, 0), at(102, 0), at(103, 0), at(104, 0)], "free: one word a day")
        XCTAssertEqual(times(from: at(100), to: at(102, 12)).map(\.date),
                       [at(100), at(100, 11), at(100, 15), at(100, 19), at(101, 7), at(101, 11), at(101, 15), at(101, 19), at(102, 7), at(102, 11), at(103, 0), at(104, 0)],
                       "after the end it is back to one a day by itself")
        XCTAssertEqual(store.load(), diary, "the widget changes nothing")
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

    /// Saves written by each version, word for word. Never change one: add the new version's below it.
    func testSavesFromEveryVersionOpen() throws {
        let saves = [
            // Before saves had a number.
            #"{"level":"rare","topics":["food","arts"],"plusEnds":835000000,"past":[{"at":{"day":9500,"minute":0},"slot":0,"word":"susurrus"},{"at":{"day":9500,"minute":660},"slot":1,"word":"piquant","topic":"food"}]}"#,
            #"{"version":1,"level":"rare","topics":["food","arts"],"plusEnds":835000000,"past":[{"at":{"day":9500,"minute":0},"slot":0,"word":"susurrus"},{"at":{"day":9500,"minute":660},"slot":1,"word":"piquant","topic":"food"}],"favorites":["piquant","susurrus"]}"#,
        ]
        XCTAssertEqual(saves.count, Diary.version + 1, "add a save written by the newest version")
        for save in saves {
            let diary = try JSONDecoder().decode(Diary.self, from: Data(save.utf8))
            XCTAssertEqual(diary.version, Diary.version)
            XCTAssertEqual(diary.level, .rare)
            XCTAssertEqual(diary.topics, [.food, .arts])
            XCTAssertEqual(diary.plusEnds, Date(timeIntervalSinceReferenceDate: 835_000_000))
            XCTAssertEqual(diary.past, [Diary.Entry(at: Moment(day: 9500), slot: 0, word: "susurrus"),
                                        Diary.Entry(at: Moment(day: 9500, minute: 660), slot: 1, word: "piquant", topic: .food)])
            XCTAssertEqual(diary.favorites, save.contains("version") ? ["piquant", "susurrus"] : [])
            for entry in diary.past { XCTAssertNotNil(words.word(entry.word), "a word that has been handed out never leaves the list") }
            let written = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(diary)) as? [String: Any])
            XCTAssertEqual(written["version"] as? Int, Diary.version)
        }
        // A save from a later version, say after going back to an older one, keeps all its words.
        let later = #"{"version":9,"level":"rare","mood":"new","past":[{"at":{"day":9500,"minute":0},"slot":1,"word":"susurrus","topic":"space"}]}"#
        XCTAssertEqual(try JSONDecoder().decode(Diary.self, from: Data(later.utf8)).past, [Diary.Entry(at: Moment(day: 9500), slot: 1, word: "susurrus")])
    }

    func testExportHasEveryWordAlsoOnFree() {
        var diary = Diary(level: .sharp)
        for day in 100..<110 { diary.catchUp(to: Moment(day: day, minute: 540).date(in: zone), in: zone, words: words) }
        let now = Moment(day: 109, minute: 540).date(in: zone)
        XCTAssertEqual(diary.history(at: now, in: zone).count, 7)
        let lines = diary.table(columns: ["Date", "Time", "Word", "Meaning", "Example", "Favorite"], at: now, in: zone, words: words).components(separatedBy: "\r\n")
        XCTAssertEqual(lines.count, 12, "the names, ten words, and nothing after the last line")
        XCTAssertEqual(lines[0], "\u{FEFF}\"Date\",\"Time\",\"Word\",\"Meaning\",\"Example\",\"Favorite\"")
        XCTAssertTrue(lines[1].hasPrefix("\"2001-04-11\",\"00:00\",\"luminous\",\"Giving off soft, steady light.\","), lines[1])
    }

    func testFavoritesStayWhenTheWordIsOldOrThePlanEnds() throws {
        func day(_ number: Int) -> Date { Moment(day: number, minute: 1200).date(in: zone) }
        var diary = Diary(level: .sharp)
        diary.setPlus(from: day(100), to: day(103), at: day(100), in: zone, words: words)
        let extra = try XCTUnwrap(diary.past.last { $0.slot > 0 }?.word)
        diary.toggleFavorite("luminous")
        diary.toggleFavorite(extra)
        diary.catchUp(to: day(130), in: zone, words: words)
        XCTAssertFalse(diary.history(at: day(130), in: zone).contains { $0.word == "luminous" })
        XCTAssertEqual(diary.favorites, ["luminous", extra])
        XCTAssertEqual(try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary)), diary)
        func lines() -> [String] { diary.table(columns: ["Date"], at: day(130), in: zone, words: words).components(separatedBy: "\r\n") }
        XCTAssertEqual(lines().filter { $0.hasSuffix(",\"♥\"") }.count, 2)
        diary.toggleFavorite(extra)
        XCTAssertEqual(diary.favorites, ["luminous"])
        // A word saved while trying another level isn't among the past words, and still gets exported.
        diary.toggleFavorite("susurrus")
        XCTAssertTrue(lines().dropLast().last?.hasPrefix("\"\",\"\",\"susurrus\"") ?? false)
    }

    func testDeletingWordsStartsThemAgainAndKeepsTheChoices() {
        let now = Moment(day: 109, minute: 1000).date(in: zone)
        var diary = Diary(level: .rare)
        diary.setPlus(from: now.addingTimeInterval(-9 * 86_400), to: .distantFuture, at: now.addingTimeInterval(-9 * 86_400), in: zone, words: words)
        diary.setTopics([.food], at: now, in: zone, words: words)
        XCTAssertGreaterThan(diary.past.count, 30)
        diary.toggleFavorite("piquant")
        diary.forgetWords(at: now, in: zone, words: words)
        XCTAssertEqual(diary.favorites, [])
        XCTAssertEqual(diary.past.map(\.word).first, "susurrus")
        XCTAssertEqual(Set(diary.past.map(\.at.day)), [109])
        XCTAssertEqual(diary.level, .rare)
        XCTAssertEqual(diary.topics, [.food])
        XCTAssertTrue(diary.isPlus(at: now))
    }

    /// Three days of failed saves, then a save that works again: the same words as if nothing had happened.
    func testAFullPhoneLosesNothingThatShows() {
        func day(_ number: Int) -> Date { Moment(day: number, minute: 540).date(in: zone) }
        var saved = Diary(level: .familiar)
        saved.catchUp(to: day(200), in: zone, words: words)
        var running = saved
        for number in 201...203 { running.catchUp(to: day(number), in: zone, words: words) }
        saved.catchUp(to: day(203), in: zone, words: words)
        XCTAssertEqual(saved, running)
    }

    func testLearnersGetTheirOwnMeaningsAndSounds() throws {
        let json = Data(#"{"sharp":[{"w":"terse","p":"a","s":"turs","m":"Using few words.","e":"A terse reply.","g":"A"},{"w":"quell","p":"v","s":"kwel","m":"To calm.","e":"Quell a riot.","g":"B"}]}"#.utf8)
        let list = try WordList(json: json, meanings: ["terse": "Breve."], sounds: ["terse": "/tɝs/"])
        XCTAssertEqual(list.word("terse"), Word(text: "terse", part: .adjective, say: "/tɝs/", meaning: "Breve.", example: "A terse reply.", mood: "A"))
        XCTAssertEqual(list.word("quell")?.meaning, "To calm.", "a missing translation falls back to English")
    }

    func testRubbishInTheSaveStartsAfresh() {
        let defaults = UserDefaults(suiteName: "rubbish")!
        defer { defaults.removePersistentDomain(forName: "rubbish") }
        defaults.set(Data("{\"level\":\"ra".utf8), forKey: "diary")
        let store = DiaryStore(defaults: defaults)
        XCTAssertNil(store.load())
        store.keepUnreadable()
        store.save(Diary(level: .rare))
        store.keepUnreadable()
        XCTAssertEqual(defaults.data(forKey: "diaryUnreadable"), Data("{\"level\":\"ra".utf8), "what can't be read is put aside, not lost")
        store.forgetUnreadable()
        XCTAssertNil(defaults.data(forKey: "diaryUnreadable"))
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
    /// The voice makes real sound for every word.
    @MainActor
    func testEveryWordCanBeHeard() async throws {
        guard let voice = AVSpeechSynthesisVoice(language: "en-US") else { throw XCTSkip("this simulator has no English voice") }
        func silent(_ words: [String]) async -> [String] {
            let speaker = AVSpeechSynthesizer()
            var silent: [String] = []
            for word in words {
                let speech = AVSpeechUtterance(string: word)
                speech.voice = voice
                let heard = SoundCount()
                let done = XCTestExpectation(description: word)
                speaker.write(speech) { buffer in
                    guard let sound = buffer as? AVAudioPCMBuffer else { return }
                    if heard.add(Int(sound.frameLength)) { done.fulfill() }
                }
                _ = await XCTWaiter().fulfillment(of: [done], timeout: 20)
                if heard.total < 1000 { silent.append(word) }
            }
            return silent
        }
        // On a slow Mac the voice sometimes stops answering for a word or two, never twice for the same one.
        let first = await silent(words.all.map(\.text))
        XCTAssertLessThan(first.count, 20)
        let second = await silent(first)
        XCTAssertEqual(second, [])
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
