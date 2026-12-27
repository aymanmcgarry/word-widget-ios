import Observation
import XCTest
@testable import Duskword

/// Every test is async, because XCTest on Linux can't run others on the main actor.
@MainActor
final class ModelTests: XCTestCase {
    private var defaults: UserDefaults!
    private let us = Locale(identifier: "en_US")

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "model")
        defaults.removePersistentDomain(forName: "model")
    }

    override func tearDown() async throws { Clock.pinned = nil }

    private func open() -> AppModel { AppModel(store: DiaryStore(defaults: defaults)) }
    private func at(_ day: Int, _ hour: Int = 10) -> Date { Moment(day: day, minute: hour * 60).date() }

    // MARK: What free leaves out

    /// 30 days of words: free shows the last 7 days, Plus all of them, and after Plus it is 7 again.
    func testPastWordsOnFreeWithPlusAndAfterIt() async {
        Clock.pinned = at(9500)
        let model = open()
        model.choose(level: .sharp)
        Clock.pinned = at(9529)
        model.catchUp()
        XCTAssertEqual(model.diary?.past.count, 30)
        XCTAssertEqual(model.history.map(\.at.day), Array((9523...9529).reversed()))

        model.purchases.onChange(PlusStatus(plan: .monthly, start: at(9529), end: at(9559), renews: true))
        XCTAssertEqual(model.history.map(\.at.day), Array((9500...9529).reversed()))
        XCTAssertEqual(model.history.last?.word, "luminous")
        XCTAssertEqual(open().history, model.history)

        Clock.pinned = at(9560)
        model.purchases.onChange(PlusStatus(start: at(9529), end: at(9559)))
        XCTAssertEqual(Set(model.history.map(\.at.day)), Set(9554...9560))
        XCTAssertEqual(model.history.count, 5 * 4 + 1 + 1, "five full days, the morning Plus ended, and one free word")
        XCTAssertEqual(open().history, model.history)
    }

    func testWhatSettingsSaysOnFreeAndWithPlus() async {
        Clock.pinned = at(9538)
        let model = open()
        model.choose(level: .sharp)
        func values() -> [String] { [model.topicsValue, model.wordsADayValue, model.plusValue(in: us)].map { String(localized: $0) } }
        XCTAssertEqual(values(), ["Plus", "1, or 4 with Plus", "See what it adds"])
        func pay(_ status: PlusStatus) { model.purchases.pretend(status); model.purchases.onChange(status) }
        pay(PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: true))
        XCTAssertEqual(values(), ["3 on", "4", "On, renews Mar 10"])
        model.choose(topics: [])
        pay(PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: false))
        XCTAssertEqual(values(), ["All", "4", "On, ends Mar 10"])
        pay(PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: true, paymentFailed: true))
        XCTAssertEqual(values(), ["All", "4", "On"], "no date, because nobody knows it")
        pay(PlusStatus(start: at(9500), end: at(9537)))
        XCTAssertEqual(values(), ["Plus", "1, or 4 with Plus", "See what it adds"])
    }

    // MARK: What is said about paying

    func testTheSentenceOnThePlusPage() async {
        let end = at(9564), date = "March\u{A0}10, 2027"
        func says(_ status: PlusStatus) -> String? { status.sentence(in: us).map { String(localized: $0) } }
        for (plan, other) in [(PlusStatus.Plan.monthly, PlusStatus.Plan.yearly), (.yearly, .monthly)] {
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true)), "Your \(plan) plan renews on \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: false)), "Your \(plan) plan is canceled. Plus stays on until \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true, next: other)), "Your \(plan) plan changes to \(other) on \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true, paymentFailed: true)), "Your last payment didn’t go through. Plus stays on while Apple tries again.")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: false, paymentFailed: true)), "Your \(plan) plan is canceled. Plus stays on until \(date).")
        }
        XCTAssertNil(says(PlusStatus(end: end)), "a plan that is over gets no date in the future")
    }

    func testButtonAndTermsNameThePriceAndHowOftenItIsPaid() async {
        XCTAssertEqual(PlusStatus.Plan.allCases.map { String(localized: $0.button(price: "$1")) }, ["Subscribe for $1 a month", "Subscribe for $1 a year"])
        XCTAssertEqual(PlusStatus.Plan.allCases.map { String(localized: $0.terms(price: "$1")) },
                       ["$1 charged today. Renews every month at $1 until you cancel, any time, in Settings.", "$1 charged today. Renews every year at $1 until you cancel, any time, in Settings."])
        for plan in PlusStatus.Plan.allCases {
            XCTAssertEqual(String(localized: plan.button(price: nil)), "Subscribe")
            XCTAssertEqual(String(localized: plan.terms(price: nil)), "Your free word a day carries on either way.")
        }
        XCTAssertEqual(PlusStatus.Plan.allCases.map(\.id), ["duskword.plus.monthly", "duskword.plus.yearly"])
    }

    func testWhatIsSaidAfterBuyingAndRestoring() async {
        func says(_ outcome: BuyOutcome) -> String? { outcome.message.map { String(localized: $0) } }
        XCTAssertEqual(says(.waiting), "This is waiting for approval. Plus turns on by itself as soon as it’s approved.")
        XCTAssertEqual(says(.unconfirmed), "Apple couldn’t confirm this purchase, so Plus is not on yet. Tap Restore in a minute.")
        XCTAssertEqual([.bought, .cancelled, .notCharged].map(says), [nil, nil, nil])
        for plan in PlusStatus.Plan.allCases { XCTAssertEqual(String(localized: PlusStatus(plan: plan, end: at(9564)).restoreAnswer), "Plus is on.") }
        for nothing in [PlusStatus(), PlusStatus(start: at(9500), end: at(9530))] {
            XCTAssertEqual(String(localized: nothing.restoreAnswer), "No purchase was found for this Apple Account.", "also when a plan has ended")
        }
    }

    func testThePlusPageKnowsWhenThePlanIsOver() async {
        Clock.pinned = at(9538)
        let model = open()
        model.choose(level: .sharp)
        func says() -> [String?] { [String(localized: model.plusHeading), model.plusSentence(in: us).map { String(localized: $0) }] }
        let paid = PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: true)
        model.purchases.pretend(paid)
        model.purchases.onChange(paid)
        XCTAssertEqual(says(), ["Plus is on", "Your monthly plan renews on March\u{A0}10, 2027."])
        Clock.pinned = at(9565)
        XCTAssertEqual(says(), ["Plus has ended", "You are back to one free word a day. Your topics and past words are saved if you return."])
        XCTAssertEqual(PlusStatus.parts, ["New words at 7\u{A0}AM, 11\u{A0}AM, 3\u{A0}PM and 7\u{A0}PM", "\(8 + Topic.monthly.count) topics to pick from", "A new topic in every monthly update", "Every past word, kept"])
    }

    /// What Apple lists, and what that means. These are the cases that its pretend store can't show on every iOS.
    func testWhatApplesListMeans() async {
        let now = at(9538), later = at(9564), before = at(9510)
        typealias Purchase = PlusStatus.Purchase
        func status(_ purchases: Purchase...) -> PlusStatus { .from(purchases, now: now) }
        XCTAssertEqual(status(), PlusStatus())
        XCTAssertFalse(PlusStatus().renews)
        for (plan, other) in [(PlusStatus.Plan.monthly, PlusStatus.Plan.yearly), (.yearly, .monthly)] {
            let paid = Purchase(plan: plan, date: before, end: later, state: .subscribed, nextPlan: plan)
            XCTAssertEqual(status(paid), PlusStatus(plan: plan, start: before, end: later, renews: true))
            func changed(_ change: (inout Purchase) -> Void) -> Purchase { var new = paid; change(&new); return new }

            XCTAssertEqual(status(changed { $0.state = nil; $0.nextPlan = nil }), PlusStatus(plan: plan, start: before, end: later, renews: true), "without internet, whoever paid keeps Plus")
            XCTAssertEqual(status(changed { $0.willRenew = false }), PlusStatus(plan: plan, start: before, end: later, renews: false))
            XCTAssertEqual(status(changed { $0.nextPlan = other }), PlusStatus(plan: plan, start: before, end: later, renews: true, next: other))
            XCTAssertEqual(status(changed { $0.nextPlan = other; $0.willRenew = false }).next, nil, "nothing follows a canceled plan")

            // Paying failed: some days of grace, then it is over although iOS 27 still lists it with a date a month away.
            XCTAssertEqual(status(changed { $0.state = .graceDays; $0.end = at(9537) }),
                           PlusStatus(plan: plan, start: before, end: now.addingTimeInterval(86_400), renews: true, paymentFailed: true))
            XCTAssertEqual(status(changed { $0.state = .retryingPayment }), PlusStatus(start: before, end: now))
            XCTAssertEqual(status(changed { $0.state = .retryingPayment; $0.end = at(9537) }), PlusStatus(start: before, end: at(9537)))

            XCTAssertEqual(status(changed { $0.state = .refused }), PlusStatus(), "a parent said no: it never began, so it hasn't ended either")
            XCTAssertEqual(status(changed { $0.isListed = false; $0.state = .expired; $0.end = at(9530) }), PlusStatus(start: before, end: at(9530)))
            XCTAssertEqual(status(changed { $0.isListed = false; $0.state = .expired }), PlusStatus(start: before, end: now), "over before its date changed")
            XCTAssertEqual(status(changed { $0.refunded = at(9520); $0.state = .revoked }), PlusStatus(start: before, end: at(9520)))
            XCTAssertEqual(status(changed { $0.isListed = false; $0.end = nil }), PlusStatus())
            XCTAssertEqual(status(changed { $0.end = nil }).end, now.addingTimeInterval(86_400))
            XCTAssertEqual(status(changed { $0.end = now }).end, now.addingTimeInterval(86_400))

            // Swapped for the other one, which counts.
            let newer = Purchase(plan: other, date: at(9530), end: at(9900), state: .subscribed)
            XCTAssertEqual(status(changed { $0.isSwapped = true }, newer).plan, other)
            XCTAssertEqual(status(changed { $0.isSwapped = true; $0.isListed = false }), PlusStatus())
            // Both there: the one that began last, but not one that is still to come.
            XCTAssertEqual(status(paid, newer).plan, other)
            XCTAssertEqual(status(newer, paid).plan, other)
            XCTAssertEqual(status(paid, Purchase(plan: other, date: later, end: at(9900))).plan, plan)
            XCTAssertEqual(status(Purchase(plan: other, date: now, end: at(9900)), paid).plan, other)
            XCTAssertEqual(status(Purchase(plan: other, date: later, end: at(9900))).plan, other)
            // Two that are over: the one that ended last.
            func over(_ plan: PlusStatus.Plan, _ end: Int) -> Purchase { Purchase(plan: plan, date: before, end: at(end), isListed: false, state: .expired) }
            XCTAssertEqual(status(over(plan, 9530), over(other, 9520)).end, at(9530))
            XCTAssertEqual(status(over(plan, 9520), over(other, 9530)).end, at(9530))
            XCTAssertEqual(status(over(plan, 9520), newer).plan, other)
        }
        XCTAssertEqual((0...6).map { Purchase.State(rawValue: $0) }, [.refused, .subscribed, .expired, .retryingPayment, .graceDays, .revoked, nil])
    }

    // MARK: Topics and counts

    /// Free sees three words of each topic, the first three, and how many there are.
    func testATopicShowsThreeWordsAndCountsAll() async throws {
        let file = try JSONDecoder().decode([String: [Word]].self, from: Data(contentsOf: Self.wordsFile))
        let model = open()
        for topic in Topic.allCases {
            let all = try XCTUnwrap(file[topic.rawValue])
            XCTAssertEqual(model.samples(of: topic), Array(all[..<3]), topic.rawValue)
            let name = topic == .exams ? "exam" : topic.name.lowercased()
            XCTAssertEqual(String(localized: model.promise(of: topic)), "\(all.count) \(name) words come with Plus.")
            XCTAssertEqual(String(localized: model.news(of: topic)), "\(all.count) new words. Add it to your topics?")
        }
        XCTAssertEqual(String(localized: model.promise(of: .food)), "120 food words come with Plus.")
        let count = Set(file.values.joined().map(\.text)).count
        XCTAssertEqual(count, 2058 + Topic.monthly.reduce(0) { $0 + (file[$1.rawValue]?.count ?? 0) })
        XCTAssertEqual(String(localized: model.aboutHeading), "\(count / 1000),\(String(format: "%03d", count % 1000)) real words,\neach one checked")
    }

    static let wordsFile = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/words.json")

    func testNamesAndAddresses() async {
        XCTAssertEqual([Word.Part.adjective, .noun, .verb, .adverb].map(\.name), ["adjective", "noun", "verb", "adverb"])
        XCTAssertEqual(Level.allCases.map(\.name), ["Familiar", "Sharp", "Rare"])
        XCTAssertEqual(Level.allCases.map(\.about), ["Words you half know", "Words worth using more", "Words few people use"])
        XCTAssertEqual(Topic.lasting.map(\.name), ["Work", "People", "Feelings", "Debate", "Food", "Nature", "Arts", "Exams"])
        XCTAssertEqual(AppInfo.name, "Duskword")
        XCTAssertEqual(AppInfo.group, "group.app.duskword", "a new name would lose what everybody has saved")
        XCTAssertEqual([AppInfo.terms, AppInfo.privacy, AppInfo.support].map(\.absoluteString),
                       ["https://jobcatcherapp.com/terms", "https://jobcatcherapp.com/privacy/duskword", "https://jobcatcherapp.com/support/duskword"])
        XCTAssertEqual([AppInfo.reportMistake, AppInfo.feedback].map(\.absoluteString),
                       ["mailto:inquiries@jobcatcherapp.com?subject=Mistake%20in%20a%20Duskword%20word", "mailto:inquiries@jobcatcherapp.com?subject=Duskword%20feedback"])
        let entries = [(9500, 0), (9501, 0), (9501, 1)].map { Diary.Entry(at: Moment(day: $0.0), slot: $0.1, word: "luminous") }
        XCTAssertEqual(AppInfo.link(to: nil).absoluteString, "duskword://today")
        XCTAssertEqual(entries.map { AppInfo.entry(for: AppInfo.link(to: $0), in: entries) }, entries)
        for other in ["duskword://today", "duskword://word/9500", "duskword://word/9500/1", "duskword://word/9500/0/0"] { XCTAssertNil(AppInfo.entry(for: URL(string: other)!, in: entries), other) }
    }

    func testTopicsSaysWhatIsFreeAndWhatIsNew() async {
        Clock.pinned = at(9538)
        let model = open()
        model.newestTopic = .arts
        model.choose(level: .sharp)
        func says(_ picked: Set<Topic>) -> [String] { [model.topicsHeading, model.topicsNote(picked: picked), model.tileLabel(.arts), model.tileLabel(.food)].map { String(localized: $0) } }
        XCTAssertEqual(says([.food]), ["Choose what your\nwords are about", "Tap a topic to see 3 of its words first.", "Arts, new, comes with Plus", "Food, comes with Plus"])
        model.purchases.onChange(PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: true))
        XCTAssertEqual(says([.food]), ["Pick your topics", "Your level word still comes every morning. The other 3 come from these topics.", "Arts, new", "Food"])
        XCTAssertEqual(says([])[1], "With no topic picked, the other 3 words come from all of them.")
        XCTAssertEqual(Topic.onShow(monthly: [.work, .food]).prefix(3), [.food, .work, .work], "the newest one first")
        XCTAssertEqual(Topic.onShow(), Topic.monthly.reversed() + [.work, .people, .feelings, .debate, .food, .nature, .arts, .exams])
    }

    // MARK: Dates

    /// The rows of Past words: a day with more than one word says the hour.
    func testRowsOfPastWords() async {
        Clock.pinned = at(9538, 8)
        let model = open()
        model.choose(level: .sharp)
        Clock.pinned = at(9539, 12)
        model.purchases.onChange(PlusStatus(plan: .monthly, start: at(9539, 8), end: at(9564), renews: true))
        let rows = model.pastRows(in: us)
        XCTAssertEqual(rows.map { $0.when.replacingOccurrences(of: "\u{202F}", with: " ") }, ["Today, 11 AM", "Today", "Fri 12"], "the free word came at midnight, so it has no hour")
        XCTAssertEqual(rows.map(\.entry), model.history)
        Clock.pinned = at(9540, 8)
        model.catchUp()
        XCTAssertEqual(model.pastRows(in: us).first?.when, "Today", "one word so far, so no hour")
        XCTAssertEqual(WordTime.evening(in: us).replacingOccurrences(of: "\u{202F}", with: " "), "8:00 PM")
        XCTAssertEqual(WordTime.evening(in: Locale(identifier: "de_DE")), "20:00")
        let entry = Diary.Entry(at: Moment(day: 9538, minute: 1140), slot: 3, word: "luminous")
        XCTAssertTrue(entry.when(today: 9538, isBusyDay: true, in: Locale(identifier: "de_DE")).hasSuffix(", 19:00"))
    }

    func testDatesOfPastWords() async {
        // Day 9496 is Friday, January 1, 2027.
        func says(_ day: Int, _ hour: Int = 0, busy: Bool = false) -> String {
            Diary.Entry(at: Moment(day: day, minute: hour * 60), slot: 0, word: "luminous").when(today: 9496, isBusyDay: busy, in: us).replacingOccurrences(of: "\u{202F}", with: " ")
        }
        XCTAssertEqual([9496, 9495, 9490].map { says($0) }, ["Today", "Thu 31", "Sat 26"])
        XCTAssertEqual([9489, 9465, 9464].map { says($0) }, ["Dec 25", "Dec 1", "Nov 30"], "a week ago, and across a month")
        XCTAssertEqual([9167, 9166, 9131].map { says($0) }, ["Feb 6", "Feb 5, 2026", "Jan 1, 2026"], "across a year")
        XCTAssertEqual([says(9496, 19, busy: true), says(9495, 7, busy: true), says(9489, 11, busy: true)], ["Today, 7 PM", "Thu 31, 7 AM", "Dec 25, 11 AM"])
        XCTAssertEqual([says(9496, 19), says(9496, 0, busy: true), says(9131, 15, busy: true)], ["Today", "Today", "Jan 1, 2026"])
        XCTAssertEqual(Moment(day: 9496, minute: 5).longDay(in: us), "Friday, January 1")
        XCTAssertEqual(Moment(day: 9495, minute: 1439).longDay(in: us), "Thursday, December 31")
    }

    // MARK: Saving

    func testExportFavoritesAndTheRowsInSettings() async {
        Clock.pinned = at(9538)
        let model = open()
        XCTAssertEqual(model.export(), "")
        model.choose(level: .sharp)
        let word = model.words.word("luminous")!
        func says() -> [String?] { [model.favoritesValue, model.eveningValue, model.heartLabel(word)].map { $0.map { String(localized: $0) } } }
        XCTAssertEqual(says(), [nil, "On", "Add luminous to favorites"])
        model.toggleFavorite(word)
        model.asksInTheEvening = false
        XCTAssertEqual(says(), ["1", "Off", "Remove luminous from favorites"])
        XCTAssertEqual(word.shared, "luminous: Giving off soft, steady light.\nThe harbor was luminous under the moon.")
        XCTAssertEqual(model.export(), "\u{FEFF}\"Date\",\"Time\",\"Word\",\"Meaning\",\"Example\",\"Favorite\"\r\n\"2027-02-12\",\"00:00\",\"luminous\",\"Giving off soft, steady light.\",\"The harbor was luminous under the moon.\",\"♥\"\r\n")
    }

    /// Every choice, changed away from how it starts and read by a new model, and then changed back.
    func testEveryChoiceIsStillThereNextTime() async {
        Clock.pinned = at(9500)
        let model = open()
        model.choose(level: .rare)
        model.finishSetup()
        let paid = PlusStatus(plan: .yearly, start: at(9500), end: at(9865), renews: true)
        model.purchases.onChange(paid)
        model.choose(topics: [.arts, .exams])
        model.toggleFavorite(model.words.word("luminous")!)
        model.toggleFavorite(model.words.word("susurrus")!)
        model.asksInTheEvening = false

        let again = open()
        XCTAssertFalse(again.isSettingUp)
        XCTAssertFalse(again.isResuming)
        XCTAssertEqual(again.level, .rare)
        XCTAssertEqual(again.topics, [.arts, .exams])
        XCTAssertEqual(again.favorites.map(\.text), ["susurrus", "luminous"])
        XCTAssertFalse(again.asksInTheEvening)
        XCTAssertTrue(again.isPlus)
        XCTAssertFalse(again.showsPlusEnded)

        again.choose(level: .familiar)
        again.choose(topics: [])
        again.toggleFavorite(again.words.word("susurrus")!)
        again.asksInTheEvening = true
        let third = open()
        XCTAssertEqual(third.level, .familiar)
        XCTAssertEqual(third.topics, [])
        XCTAssertEqual(third.favorites.map(\.text), ["luminous"])
        XCTAssertTrue(third.asksInTheEvening)

        // It also remembers that there was a plan, to say so once when it is over.
        third.purchases.onChange(PlusStatus(start: at(9500), end: at(9500)))
        XCTAssertTrue(open().showsPlusEnded)
        third.deleteWords()
        let last = open()
        XCTAssertEqual(last.favorites, [])
        XCTAssertEqual(last.history.count, 1)
        XCTAssertEqual(last.level, .familiar)
    }

    // MARK: The rest

    func testNewPersonStartsAtSetupAndIsRememberedAfter() async {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(model.isSettingUp)
        XCTAssertNil(model.current)
        model.choose(level: .rare)
        XCTAssertEqual(model.current?.word, "susurrus")
        model.finishSetup()
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertFalse(again.isSettingUp)
        XCTAssertEqual(again.current?.word, "susurrus")
        XCTAssertEqual(again.level, .rare)
    }

    func testSetupLeftHalfwayCarriesOn() async {
        AppModel(store: DiaryStore(defaults: defaults)).choose(level: .rare)
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(again.isSettingUp)
        XCTAssertTrue(again.isResuming)
        XCTAssertEqual(again.path, [])
        XCTAssertEqual(again.current?.word, "susurrus")
    }

    func testNothingIsClaimedBeforeTheFirstWord() async {
        let model = open(), word = model.words.word("luminous")!
        XCTAssertFalse(model.isPlus)
        XCTAssertFalse(model.isFavorite(word))
        XCTAssertFalse(model.mayOfferPlus)
        XCTAssertFalse(model.mayAskForRating)
        XCTAssertEqual(model.secondsToNextLook, 1)
    }

    /// Plus from another phone is there before the first word is.
    func testSomebodyWhoOwnsPlusGetsItInSetup() async {
        Clock.pinned = at(9538, 12)
        let model = open()
        model.purchases.pretend(PlusStatus(plan: .monthly, start: at(9500), end: at(9564), renews: true))
        model.choose(level: .sharp)
        XCTAssertTrue(model.isPlus)
        XCTAssertEqual(model.history.count, 2, "the words of 7 and 11")
        let free = open()
        defaults.removePersistentDomain(forName: "model")
        let other = open()
        other.choose(level: .sharp)
        XCTAssertFalse(other.isPlus)
        XCTAssertTrue(free.isPlus)
    }

    /// The next look at the clock: a second after the next word, or in ten minutes.
    func testTheAppWakesUpForTheNextWord() async {
        Clock.pinned = at(9538, 8)
        let model = open()
        model.choose(level: .sharp)
        func wait(_ hour: Int, _ minute: Int) -> Double {
            Clock.pinned = Moment(day: 9539, minute: hour * 60 + minute).date()
            model.catchUp()
            return model.secondsToNextLook
        }
        XCTAssertEqual(wait(6, 55), 601, "free words only come at midnight")
        XCTAssertEqual(wait(23, 58), 121)
        Clock.pinned = at(9539, 6)
        model.purchases.onChange(PlusStatus(plan: .monthly, start: at(9539, 6), end: at(9564), renews: true))
        XCTAssertEqual([wait(6, 55), wait(7, 0), wait(10, 51), wait(10, 50), wait(10, 49), wait(18, 59), wait(19, 0)], [601, 601, 541, 601, 601, 61, 601])

        Clock.pinned = at(9540, 11).addingTimeInterval(-0.1)
        model.catchUp()
        XCTAssertEqual(model.current?.at.minute, 420)
        let task = Task { await model.keepUp() }
        await Task.yield()
        Clock.pinned = at(9540, 11)
        for _ in 0..<50 where model.current?.at.minute == 420 { try? await Task.sleep(for: .milliseconds(100)) }
        XCTAssertEqual(model.current?.at.minute, 660, "the word changes while somebody looks at it")
        task.cancel()
        await task.value
    }

    /// The app also wakes up when a plan ends, and not for one that is over.
    func testTheAppWakesUpWhenThePlanEnds() async {
        Clock.pinned = at(9540, 8)
        let model = open()
        model.choose(level: .sharp)
        func wait(_ plan: PlusStatus.Plan?, endsIn seconds: Double) -> Double {
            model.purchases.pretend(PlusStatus(plan: plan, start: at(9500), end: Clock.now.addingTimeInterval(seconds)))
            return model.secondsToNextLook
        }
        XCTAssertEqual([wait(.monthly, endsIn: 90), wait(.yearly, endsIn: 700), wait(.monthly, endsIn: 0), wait(.monthly, endsIn: -5), wait(nil, endsIn: 90)], [91, 601, 601, 601, 601])
    }

    #if !canImport(StoreKit)
    /// The plan runs out while the app is open, and the note that it has ended doesn't wait for the next visit.
    func testAPlanThatEndsWhileTheAppIsOpen() async {
        Clock.pinned = at(9538)
        let model = open(), end = at(9540, 9)
        model.choose(level: .sharp)
        let paid = PlusStatus(plan: .monthly, start: at(9538), end: end)
        model.purchases.pretend(paid)
        model.purchases.onChange(paid)
        Clock.pinned = end.addingTimeInterval(-0.1)
        model.catchUp()
        model.purchases.whileAsking = { model.purchases.pretend(PlusStatus(start: paid.start, end: end)) }
        let task = Task { await model.keepUp() }
        await Task.yield()
        XCTAssertEqual(model.purchases.asked, [])
        XCTAssertFalse(model.showsPlusEnded)
        Clock.pinned = end
        for _ in 0..<50 where !model.showsPlusEnded { try? await Task.sleep(for: .milliseconds(100)) }
        XCTAssertTrue(model.showsPlusEnded)
        XCTAssertFalse(model.purchases.status.isOn)
        XCTAssertEqual(model.purchases.asked, ["refresh"])
        task.cancel()
        await task.value
        XCTAssertEqual(model.purchases.asked, ["refresh"], "stopping asks nothing")
    }

    #if DEBUG
    /// The made-up plan in the pictures is not checked with Apple.
    func testPretendingAsksNothing() async {
        Clock.pinned = at(9540, 24).addingTimeInterval(-0.1)
        var diary = Diary(level: .sharp)
        diary.setLevel(.sharp, at: Clock.now, words: .bundled)
        let model = open()
        model.pretend(diary, status: PlusStatus(plan: .monthly, start: at(9500), end: at(9564)))
        let first = model.current?.at.day, task = Task { await model.keepUp() }
        await Task.yield()
        Clock.pinned = at(9540, 24)
        for _ in 0..<50 where model.current?.at.day == first { try? await Task.sleep(for: .milliseconds(100)) }
        XCTAssertNotEqual(model.current?.at.day, first)
        try? await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(model.purchases.asked, [])
        task.cancel()
        await task.value
    }
    #endif

    /// Nobody on free needs Apple to be asked again and again.
    func testNothingIsAskedOnFree() async {
        Clock.pinned = at(9540, 24).addingTimeInterval(-0.1)
        let model = open()
        model.choose(level: .sharp)
        let first = model.current?.at.day, task = Task { await model.keepUp() }
        await Task.yield()
        Clock.pinned = at(9540, 24)
        for _ in 0..<50 where model.current?.at.day == first { try? await Task.sleep(for: .milliseconds(100)) }
        XCTAssertNotEqual(model.current?.at.day, first)
        XCTAssertEqual(model.purchases.asked, [])
        task.cancel()
        await task.value
    }
    #endif

    /// With Plus no word comes at midnight. A page that is open still has to hear that yesterday is not today any more.
    func testAnOpenPageHearsThatTheDayChanged() async {
        Clock.pinned = at(9540, 20)
        let model = open()
        model.choose(level: .sharp)
        model.purchases.onChange(PlusStatus(plan: .yearly, start: at(9540, 6), end: at(9900), renews: true))
        Clock.pinned = at(9541, 0).addingTimeInterval(-30)
        model.catchUp()
        XCTAssertEqual(model.secondsToNextLook, 31, accuracy: 0.01)
        let rows = model.pastRows(in: us)
        XCTAssertEqual(Set(rows.map { $0.when.prefix(5) }), ["Today"])
        final class Heard: @unchecked Sendable { var it = false }
        let heard = Heard()
        withObservationTracking { _ = model.pastRows(in: us) } onChange: { heard.it = true }
        Clock.pinned = at(9541, 0)
        XCTAssertEqual(model.pastRows(in: us), rows, "nothing changes before the app has looked")
        model.catchUp()
        XCTAssertTrue(heard.it)
        XCTAssertEqual(model.history.count, rows.count, "no new word yet")
        XCTAssertEqual(model.pastRows(in: us).map(\.when), rows.map { $0.when.replacingOccurrences(of: "Today", with: "Sun 14") })
    }

    /// Links from elsewhere do nothing.
    func testOnlyTheAppsOwnLinksOpenAWord() async throws {
        Clock.pinned = at(9538)
        let model = open()
        model.choose(level: .sharp)
        Clock.pinned = at(9539)
        for (link, opens) in [("https://word/9538/0", false), ("duskword://word/9538/0", true)] {
            model.showsPaywall = true
            model.isSettingUp = true
            model.open(try XCTUnwrap(URL(string: link)))
            XCTAssertEqual([model.showsPaywall, model.isSettingUp, model.path.isEmpty], [!opens, !opens, !opens], link)
        }
    }

    /// A save that can't be read is kept for a later version, until somebody deletes their words.
    func testADamagedSaveIsPutAside() async {
        let damaged = Data("not a diary".utf8)
        defaults.set(damaged, forKey: "diary")
        let model = open()
        model.choose(level: .rare)
        XCTAssertEqual(defaults.data(forKey: "diaryUnreadable"), damaged)
        XCTAssertEqual(open().level, .rare)
        model.deleteWords()
        XCTAssertNil(defaults.data(forKey: "diaryUnreadable"))
    }

    #if DEBUG
    /// The made-up history for pictures never reaches what is saved.
    func testPretendingSavesNothing() async throws {
        let mine = open()
        mine.choose(level: .rare)
        mine.finishSetup()
        defaults.set(Data([1]), forKey: "diaryUnreadable")
        let before = defaults.dictionaryRepresentation() as NSDictionary
        let model = open()
        model.newestTopic = .arts
        model.pretend(Diary(level: .sharp), status: PlusStatus(plan: .monthly, start: at(9500), end: .distantFuture))
        model.choose(topics: [.exams])
        model.toggleFavorite(try XCTUnwrap(model.words.word("luminous")))
        model.asksInTheEvening = false
        model.showsPaywall = true
        model.askedForRating()
        model.sawNewTopic()
        model.deleteWords()
        XCTAssertEqual(defaults.dictionaryRepresentation() as NSDictionary, before)
        model.pretend(nil)
        model.choose(level: .sharp)
        XCTAssertEqual(defaults.dictionaryRepresentation() as NSDictionary, before)
        XCTAssertEqual(open().level, .rare)
        #if !canImport(StoreKit)
        await model.opened()
        XCTAssertEqual(model.purchases.asked, [])
        #endif
    }
    #endif

    #if !canImport(WidgetKit)
    /// The widgets draw themselves again when something changed that they show, and only then. iOS allows so many a day.
    func testWidgetsHearAboutChanges() async {
        Clock.pinned = at(9538)
        let model = open()
        func reloads(_ change: () -> Void) -> Int {
            let before = WidgetCenter.shared.reloads
            change()
            return WidgetCenter.shared.reloads - before
        }
        XCTAssertEqual(reloads { model.choose(level: .sharp) }, 1)
        XCTAssertEqual(reloads { model.choose(level: .sharp) }, 0)
        XCTAssertEqual(reloads { model.catchUp() }, 0)
        XCTAssertEqual(reloads { model.asksInTheEvening = false }, 1)
        XCTAssertEqual(reloads { model.asksInTheEvening = false }, 0)
        Clock.pinned = at(9539)
        XCTAssertEqual(reloads { model.catchUp() }, 1)
        XCTAssertEqual(reloads { model.refreshWidgets() }, 1)
        Clock.pinned = at(9540)
        XCTAssertEqual(reloads { model.refreshWidgets() }, 2)
        XCTAssertEqual(model.current?.at.day, 9540)
    }

    /// Opening the app shows today's word and asks Apple about the plan.
    func testOpeningTheApp() async {
        Clock.pinned = at(9538)
        let model = open()
        model.choose(level: .sharp)
        Clock.pinned = at(9539)
        var shown: Int?
        model.purchases.whileAsking = { shown = model.current?.at.day }
        await model.opened()
        XCTAssertEqual(shown, 9539, "without waiting for Apple")
        XCTAssertEqual(model.purchases.asked, ["start", "refresh"])
    }
    #endif

    func testTwoQuickTapsOpenAScreenOnce() async {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.go(to: .lockGuide); model.go(to: .homeGuide); model.go(to: .homeGuide)
        XCTAssertEqual(model.path, [.lockGuide, .homeGuide])
    }

    func testAWidgetTapOpensTheWordItShowed() async throws {
        defer { Clock.pinned = nil }
        Clock.pinned = Moment(day: 9500, minute: 600).date()
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        let first = try XCTUnwrap(model.current)
        model.open(AppInfo.link(to: first))
        XCTAssertFalse(model.isSettingUp, "whoever taps the widget has added it")
        XCTAssertEqual(model.path, [])
        Clock.pinned = Moment(day: 9501, minute: 5).date()
        model.showsPaywall = true
        model.open(AppInfo.link(to: first))
        XCTAssertFalse(model.showsPaywall)
        XCTAssertEqual(model.path, [.word(first)], "a widget that is still on yesterday's word opens that word")
        model.open(AppInfo.link(to: model.current))
        XCTAssertEqual(model.path, [])
        model.open(URL(string: "duskword://word/12/9")!)
        XCTAssertEqual(model.path, [], "a link to nothing opens today's word")
    }

    func testANewTopicIsAnnouncedOnceToPeopleWithPlus() async {
        defer { Clock.pinned = nil }
        Clock.pinned = Moment(day: 9500, minute: 600).date()
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.newestTopic = .arts
        model.choose(level: .sharp)
        XCTAssertNil(model.newTopic, "nothing is said to somebody on free")
        model.purchases.onChange(PlusStatus(plan: .monthly, start: Clock.now, end: Clock.now.addingTimeInterval(90 * 86_400), renews: true))
        XCTAssertEqual(model.newTopic, .arts)
        model.sawNewTopic()
        XCTAssertNil(model.newTopic)
        let later = AppModel(store: DiaryStore(defaults: defaults))
        later.newestTopic = .arts
        XCTAssertNil(later.newTopic, "it stays answered")
        model.newestTopic = .exams
        XCTAssertEqual(model.newTopic, .exams)
        model.choose(topics: model.topics.union([.exams]))
        XCTAssertNil(model.newTopic)
        model.choose(topics: [])
        XCTAssertNil(model.newTopic, "with no topic picked, the new one is on already")
    }

    func testWhenThePricesMayComeUpByThemselves() async {
        defer { Clock.pinned = nil }
        Clock.pinned = Moment(day: 9500, minute: 600).date()
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        XCTAssertFalse(model.mayOfferPlus, "not in setup")
        model.finishSetup()
        XCTAssertFalse(model.mayOfferPlus, "not on the first day")
        Clock.pinned = Moment(day: 9501, minute: 600).date()
        model.catchUp()
        XCTAssertTrue(model.mayOfferPlus)
        model.path = [.settings]
        XCTAssertFalse(model.mayOfferPlus, "not over another screen")
        model.path = []
        model.showsPaywall = true
        model.showsPaywall = false
        XCTAssertFalse(model.mayOfferPlus, "once only")
        XCTAssertFalse(AppModel(store: DiaryStore(defaults: defaults)).mayOfferPlus, "once ever")
    }

    func testWhenApplesRatingRequestMayBeAskedFor() async {
        defer { Clock.pinned = nil }
        func open(day: Int) -> AppModel {
            Clock.pinned = Moment(day: day, minute: 600).date()
            return AppModel(store: DiaryStore(defaults: defaults))
        }
        let first = open(day: 9500)
        first.choose(level: .sharp)
        first.finishSetup()
        XCTAssertFalse(first.mayAskForRating, "not on the first day")
        XCTAssertFalse(open(day: 9507).mayAskForRating, "the prices have not been up yet, and they go first")
        let week = open(day: 9507)
        week.showsPaywall = true
        week.showsPaywall = false
        XCTAssertFalse(week.mayAskForRating, "not in the same visit as the prices")
        XCTAssertFalse(open(day: 9506).mayAskForRating, "not in the first week")
        XCTAssertTrue(open(day: 9507).mayAskForRating, "a week after the first word")
        let later = open(day: 9508)
        XCTAssertTrue(later.mayAskForRating)
        later.path = [.settings]
        XCTAssertFalse(later.mayAskForRating, "not on another screen")
        later.path = []
        later.askedForRating()
        XCTAssertFalse(later.mayAskForRating)
        XCTAssertFalse(open(day: 9627).mayAskForRating, "not again for four months")
        XCTAssertTrue(open(day: 9628).mayAskForRating)
    }

    func testPricesNeverComeUpForPeopleWhoHaveOrHadPlus() async {
        defer { Clock.pinned = nil }
        Clock.pinned = Moment(day: 9500, minute: 600).date()
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        model.finishSetup()
        model.purchases.onChange(PlusStatus(plan: .monthly, start: Clock.now, end: Clock.now.addingTimeInterval(5 * 86_400), renews: true))
        Clock.pinned = Moment(day: 9502, minute: 600).date()
        model.catchUp()
        XCTAssertFalse(model.mayOfferPlus)
        model.purchases.onChange(PlusStatus(start: Clock.now.addingTimeInterval(-86_400), end: Clock.now.addingTimeInterval(-60)))
        model.dismissPlusEnded()
        XCTAssertFalse(model.mayOfferPlus)
    }

    /// Apple is asked each time the app opens, and mostly nothing has changed.
    func testAskingAppleAgainChangesNothing() async {
        Clock.pinned = at(9538)
        let model = open(), paid = PlusStatus(plan: .monthly, start: at(9538), end: at(9564), renews: true), over = PlusStatus(start: at(9538), end: at(9564))
        model.choose(level: .sharp)
        for _ in 0..<2 { model.purchases.onChange(PlusStatus()) }
        XCTAssertFalse(model.showsPlusEnded, "it never began")
        for _ in 0..<2 { model.purchases.onChange(paid) }
        XCTAssertFalse(model.showsPlusEnded, "it is on")
        XCTAssertFalse(open().showsPlusEnded)
        Clock.pinned = at(9565)
        for _ in 0..<2 {
            model.purchases.onChange(over)
            XCTAssertTrue(model.showsPlusEnded, "until somebody has read it")
        }
        model.purchases.onChange(PlusStatus(plan: .monthly, start: at(9565), end: at(9590), renews: true))
        XCTAssertFalse(model.showsPlusEnded, "or has bought it again")
        XCTAssertFalse(open().showsPlusEnded)
        model.purchases.onChange(PlusStatus(start: at(9565), end: at(9566)))
        model.dismissPlusEnded()
        model.purchases.onChange(PlusStatus(start: at(9565), end: at(9566)))
        XCTAssertFalse(model.showsPlusEnded, "once is enough")
    }

    /// The app is closed while the prices are up: they have been seen.
    func testPricesCountAsSeenOnceTheyAreUp() async {
        Clock.pinned = at(9500)
        let model = open()
        model.choose(level: .sharp)
        model.finishSetup()
        Clock.pinned = at(9502)
        XCTAssertTrue(open().mayOfferPlus)
        open().showsPaywall = false
        XCTAssertTrue(open().mayOfferPlus)
        open().showsPaywall = true
        XCTAssertFalse(open().mayOfferPlus)
    }

    func testPlusEndedNoticeShowsOnceAndStaysUntilDismissed() async {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.choose(level: .sharp)
        model.purchases.onChange(PlusStatus(plan: .yearly, start: .now, end: .now.addingTimeInterval(1000), renews: true))
        XCTAssertTrue(model.isPlus)
        XCTAssertFalse(model.showsPlusEnded)
        model.purchases.onChange(PlusStatus(end: .now.addingTimeInterval(-10)))
        XCTAssertFalse(model.isPlus)
        XCTAssertTrue(model.showsPlusEnded)
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(again.showsPlusEnded)
        again.dismissPlusEnded()
        XCTAssertFalse(again.showsPlusEnded)
        XCTAssertFalse(AppModel(store: DiaryStore(defaults: defaults)).showsPlusEnded)
    }
}
