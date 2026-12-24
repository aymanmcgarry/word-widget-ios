import XCTest
@testable import Duskword

final class DiaryTests: XCTestCase {
    private let words = WordList.bundled
    private var total: Int { 2058 + Topic.monthly.reduce(0) { $0 + (words.topics[$1]?.count ?? 0) } }
    private let zone = TimeZone(identifier: "America/Chicago")!

    private func at(_ day: Int, _ hour: Int = 9, _ minute: Int = 0) -> Date { Moment(day: day, minute: hour * 60 + minute).date(in: zone) }
    private func diary(_ level: Level = .sharp, day: Int = 100, hour: Int = 9) -> Diary {
        var diary = Diary(level: level)
        diary.catchUp(to: at(day, hour), in: zone, words: words)
        return diary
    }
    private func showing(_ diary: Diary, _ date: Date) -> String? {
        Diary.showing(diary.entries(through: date, in: zone, words: words), at: Moment(date, in: zone))?.word
    }

    func testWordListIsWhole() {
        XCTAssertEqual(words.count, total)
        XCTAssertGreaterThanOrEqual(total, 2058)
        for level in Level.allCases { XCTAssertEqual(words.levels[level]?.count, 366) }
        for topic in Topic.lasting { XCTAssertEqual(words.topics[topic]?.count, 120) }
        // 30 words is what Plus promises for every month.
        for topic in Topic.monthly { XCTAssertGreaterThanOrEqual(words.topics[topic]?.count ?? 0, 30, topic.rawValue) }
        XCTAssertEqual(Topic.lasting + Topic.monthly, Topic.allCases)
        for word in words.all {
            XCTAssertFalse(word.say.isEmpty || word.meaning.isEmpty || word.example.isEmpty, word.text)
            XCTAssertNotNil(Glow.moods[word.mood], word.text)
        }
        for sample in ["candid", "luminous", "susurrus"] { XCTAssertNotNil(words.word(sample)) }
    }

    func testFirstWordShowsRightAwayAtAnyHour() {
        XCTAssertEqual(showing(diary(hour: 3), at(100, 3)), "luminous")
        XCTAssertEqual(showing(diary(hour: 23), at(100, 23)), "luminous")
        XCTAssertEqual(diary().past.count, 1)
    }

    func testFreeWordChangesAtMidnight() {
        let diary = diary()
        XCTAssertEqual(showing(diary, at(100, 23, 59)), "luminous")
        XCTAssertEqual(showing(diary, at(101, 0, 0)), "ebullient")
        XCTAssertEqual(showing(diary, at(101, 23, 59)), "ebullient")
        XCTAssertEqual(showing(diary, at(102, 0, 0)), "lofty")
    }

    func testWidgetLeftAloneAgreesWithTheAppOpenedLater() {
        let start = diary()
        let ahead = start.entries(through: at(130), in: zone, words: words)
        var daily = start
        for day in 101...130 { daily.catchUp(to: at(day), in: zone, words: words) }
        XCTAssertEqual(ahead, daily.past)
        XCTAssertEqual(ahead.count, 31)
    }

    func testNothingRepeatsUntilEveryWordIsUsed() {
        var diary = diary()
        diary.catchUp(to: at(100 + 2057), in: zone, words: words)
        XCTAssertEqual(Set(diary.past.map(\.word)).count, 2058)
        XCTAssertTrue(diary.past.prefix(366).allSatisfy { entry in words.levels[.sharp]!.contains { $0.id == entry.word } })
        diary.catchUp(to: at(100 + 2058), in: zone, words: words)
        XCTAssertEqual(diary.past.last?.word, "luminous")
    }

    func testPlusGivesFourWordsAtTheRightHours() {
        var diary = diary(hour: 8)
        diary.setPlus(from: at(100, 8), to: .distantFuture, at: at(100, 8), in: zone, words: words)
        XCTAssertEqual(diary.past.count, 1, "today's free word stays, and the next ones are still to come")
        let day = diary.entries(through: at(101, 23), in: zone, words: words)
        XCTAssertEqual(day.map(\.at.minute), [0, 660, 900, 1140, 420, 660, 900, 1140])
        XCTAssertEqual(Set(day.filter { $0.at.day == 101 && $0.slot > 0 }.map(\.topic)), [.work, .food, .nature])
        XCTAssertEqual(showing(diary, at(101, 6, 59)), day[3].word, "last night's word stays until 7 AM")
        XCTAssertEqual(showing(diary, at(101, 7)), "ebullient")
    }

    func testBuyingInTheEveningShowsNewWordsStraightAway() {
        var diary = diary()
        diary.setPlus(from: at(100, 20), to: .distantFuture, at: at(100, 20), in: zone, words: words)
        XCTAssertEqual(diary.past.count, 4)
        XCTAssertNotEqual(showing(diary, at(100, 20)), "luminous")
    }

    func testPlusWordsLastFourMonthsThenComeFromElsewhere() {
        var diary = diary()
        diary.setPlus(from: at(100), to: .distantFuture, at: at(100), in: zone, words: words)
        diary.catchUp(to: at(219, 23), in: zone, words: words)
        let picked: Set<Topic?> = [.work, .food, .nature]
        XCTAssertTrue(diary.past.filter { $0.slot > 0 }.allSatisfy { picked.contains($0.topic) })
        diary.catchUp(to: at(100 + 600, 23), in: zone, words: words)
        XCTAssertEqual(diary.past.count, 601 * 4)
        XCTAssertEqual(Set(diary.past.prefix(2058).map(\.word)).count, 2058, "no repeats until all are used")
    }

    // In version 1 there is no monthly topic yet. Linux also runs these with the next one added.

    func testMonthlyWordsComeOnlyWithPlus() {
        var free = diary(), plus = free
        free.catchUp(to: at(100 + 2100), in: zone, words: words)
        XCTAssertTrue(free.past.allSatisfy { $0.topic.map(Topic.lasting.contains) ?? true }, "the free word never comes from a monthly topic")
        plus.setPlus(from: at(100), to: .distantFuture, at: at(100), in: zone, words: words)
        plus.setTopics([], at: at(100), in: zone, words: words)
        plus.catchUp(to: at(107, 23), in: zone, words: words)
        for topic in Topic.monthly { XCTAssertTrue(plus.past.contains { $0.topic == topic }, "a new topic shows up in its first week") }
    }

    func testAMonthlyTopicOnItsOwnLastsTenDaysThenOthersFillIn() {
        for topic in Topic.monthly {
            var diary = diary()
            diary.setPlus(from: at(100), to: .distantFuture, at: at(100), in: zone, words: words)
            diary.setTopics([topic], at: at(100), in: zone, words: words)
            diary.catchUp(to: at(160, 23), in: zone, words: words)
            let extra = diary.past.filter { $0.slot > 0 }
            XCTAssertTrue(extra.prefix(words.topics[topic]!.count).allSatisfy { $0.topic == topic })
            XCTAssertEqual(Set(diary.past.map(\.word)).count, diary.past.count, "no repeats")
        }
    }

    func testNoRepeatsWithMonthlyTopicsUntilAllAreUsed() {
        var diary = diary(day: 9650)
        diary.setPlus(from: at(9650), to: .distantFuture, at: at(9650), in: zone, words: words)
        diary.catchUp(to: at(9650 + 700, 23), in: zone, words: words)
        let extra = diary.past.filter { $0.slot > 0 }.map(\.word)
        XCTAssertEqual(Set(extra.prefix(1500)).count, 1500)
        XCTAssertEqual(diary.past.count, 701 * 4)
    }

    func testChangingTopicsOnlySwapsWordsFromTopicsTurnedOff() {
        var diary = diary()
        diary.setPlus(from: at(100, 20), to: .distantFuture, at: at(100, 20), in: zone, words: words)
        let before = diary.past
        diary.setTopics([.food, .arts], at: at(100, 20), in: zone, words: words)
        XCTAssertEqual(diary.past.count, 4)
        for (old, new) in zip(before, diary.past) where old.slot > 0 {
            if old.topic == .food { XCTAssertEqual(old, new) } else { XCTAssertTrue([.food, .arts].contains(new.topic)) }
        }
        diary.setTopics([], at: at(100, 20), in: zone, words: words)
        diary.catchUp(to: at(108, 23), in: zone, words: words)
        XCTAssertEqual(Set(diary.past.compactMap(\.topic)), Set(Topic.allCases), "no topic picked means all of them")
    }

    func testChangingLevelChangesTodayAndBack() {
        var diary = diary()
        diary.setLevel(.rare, at: at(100), in: zone, words: words)
        XCTAssertEqual(diary.past.map(\.word), ["susurrus"])
        diary.setLevel(.sharp, at: at(100), in: zone, words: words)
        XCTAssertEqual(diary.past.map(\.word), ["luminous"])
    }

    func testPlusEndingGoesBackToOneWordAndKeepsEverything() {
        var diary = diary()
        diary.setPlus(from: at(100), to: at(110, 12), at: at(100), in: zone, words: words)
        diary.catchUp(to: at(115), in: zone, words: words)
        let counts = Dictionary(grouping: diary.past, by: \.at.day).mapValues(\.count)
        XCTAssertEqual(counts[109], 4)
        XCTAssertEqual(counts[110], 2)
        XCTAssertEqual(counts[111], 1)
        XCTAssertEqual(diary.past.last?.at.minute, 0)
        XCTAssertEqual(diary.topics, [.work, .food, .nature])
        XCTAssertEqual(diary.history(at: at(115), in: zone).map(\.at.day).min(), 109)
        diary.setPlus(from: at(115, 10), to: .distantFuture, at: at(115, 10), in: zone, words: words)
        XCTAssertEqual(diary.history(at: at(115, 10), in: zone).last?.at.day, 100)
        XCTAssertEqual(diary.past.filter { $0.at.day == 112 }.count, 1, "days without Plus stay as they were")
    }

    func testRenewalWhileTheAppWasClosedKeepsFourWords() {
        var diary = diary()
        diary.setPlus(from: at(100), to: at(110, 12), at: at(100), in: zone, words: words)
        diary.setPlus(from: at(110, 12), to: at(475, 12), at: at(114), in: zone, words: words)
        XCTAssertEqual(diary.past.filter { $0.at.day == 112 }.count, 4)
    }

    func testFreeHistoryIsSevenDays() {
        var diary = diary()
        diary.catchUp(to: at(120), in: zone, words: words)
        let history = diary.history(at: at(120), in: zone)
        XCTAssertEqual(history.map(\.at.day), [120, 119, 118, 117, 116, 115, 114])
    }

    func testFlyingWestDoesNotSkipOrRepeat() {
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!, now = at(101, 12) // already day 102 in Tokyo
        var diary = diary()
        diary.catchUp(to: now, in: tokyo, words: words)
        XCTAssertEqual(diary.past.map(\.at.day), [100, 101, 102])
        diary.catchUp(to: now, in: zone, words: words)
        XCTAssertEqual(diary.past.count, 3)
        XCTAssertEqual(showing(diary, now), "ebullient")
        XCTAssertEqual(showing(diary, at(102)), "lofty")
    }

    func testClocksChanging() {
        // March 14, 2027, 2:30 AM does not exist in Chicago. November 1, 2026 has two 1:30 AMs.
        let spring = Moment(DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: zone, year: 2027, month: 3, day: 14, hour: 12).date!, in: zone)
        XCTAssertEqual(Moment(Moment(day: spring.day, minute: 420).date(in: zone), in: zone), Moment(day: spring.day, minute: 420))
        for step in 0..<800 {
            let moment = Moment(day: 9300 + step, minute: 0)
            XCTAssertEqual(Moment(moment.date(in: zone), in: zone), moment)
        }
    }

    func testSavingAndReading() throws {
        let defaults = UserDefaults(suiteName: "test")!
        defer { defaults.removePersistentDomain(forName: "test") }
        let store = DiaryStore(defaults: defaults)
        XCTAssertNil(store.load())
        var diary = diary()
        diary.setPlus(from: at(100), to: .distantFuture, at: at(100, 20), in: zone, words: words)
        store.save(diary)
        XCTAssertEqual(store.load(), diary)
    }

    func testWidgetTimes() {
        let now = Date(), moment = Moment(now)
        var diary = Diary(level: .sharp)
        diary.catchUp(to: now, words: words)
        let times = WordTime.list(diary, from: now, days: 14, asks: false, words: words)
        XCTAssertEqual(times.count, 15)
        XCTAssertEqual(times.first?.word?.text, "luminous")
        XCTAssertEqual(times[1].date, Moment(day: moment.day + 1).date())
        XCTAssertEqual(times.map(\.date), times.map(\.date).sorted())
        XCTAssertEqual(Set(times.compactMap { $0.word?.id }).count, 15)
    }

    func testTheMeaningHidesFromEightUntilMidnight() {
        let times = WordTime.list(diary(), from: at(100), days: 2, in: zone, words: words)
        XCTAssertEqual(times.map(\.date), [at(100), at(100, 20), at(101, 0), at(101, 20), at(102, 0)])
        XCTAssertEqual(times.map(\.asks), [false, true, false, true, false])
        XCTAssertEqual(times.compactMap(\.word?.text), ["luminous", "luminous", "ebullient", "ebullient", "lofty"], "it asks about the word of that day")
        XCTAssertEqual(WordTime.list(diary(), from: at(100, 22), days: 0, in: zone, words: words).map(\.asks), [true])
        XCTAssertFalse(WordTime.list(diary(), from: at(100), days: 14, asks: false, in: zone, words: words).contains(where: \.asks))
    }

    func testWithPlusTheQuestionIsAboutTheLastWordOfTheDay() {
        var diary = diary()
        diary.setPlus(from: at(100), to: .distantFuture, at: at(100), in: zone, words: words)
        let times = WordTime.list(diary, from: at(101, 8), days: 1, in: zone, words: words)
        XCTAssertEqual(times.map(\.date), [at(101, 8), at(101, 11), at(101, 15), at(101, 19), at(101, 20), at(102, 0), at(102, 7)])
        XCTAssertEqual(times.map(\.asks), [false, false, false, false, true, false, false])
        XCTAssertEqual(times[3].word, times[4].word)
        XCTAssertEqual(times[4].word, times[5].word, "after midnight the meaning is back until the next word at 7")
    }

    func testTheEveningQuestionIsOnUntilTurnedOff() {
        let defaults = UserDefaults(suiteName: "evening")!
        defer { defaults.removePersistentDomain(forName: "evening") }
        let store = DiaryStore(defaults: defaults)
        XCTAssertTrue(store.asksInTheEvening)
        store.asksInTheEvening = false
        XCTAssertFalse(DiaryStore(defaults: defaults).asksInTheEvening)
    }

    func testAYearOfPlusIsQuick() {
        var diary = diary()
        diary.setPlus(from: at(100), to: .distantFuture, at: at(100), in: zone, words: words)
        diary.catchUp(to: at(100 + 1000, 23), in: zone, words: words)
        measure { _ = diary.entries(through: at(100 + 1014), in: zone, words: words) }
    }
}
