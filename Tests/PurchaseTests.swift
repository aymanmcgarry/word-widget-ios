import StoreKit
import StoreKitTest
import XCTest
@testable import Duskword

@MainActor
final class PurchaseTests: XCTestCase {
    /// What was bought here stays in the simulator, and the tests that walk through the app start with nothing.
    /// The other way around too: a purchase of an earlier test can take a moment to go.
    override func setUp() async throws { try await forgetPurchases() }
    override func tearDown() async throws { try await forgetPurchases() }

    private func forgetPurchases() async throws {
        _ = try session()
        let shop = Purchases()
        await wait(shop) { shop.status == PlusStatus() }
    }

    private func session() throws -> SKTestSession {
        let store = try SKTestSession(configurationFileNamed: "Duskword")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        return store
    }

    private func wait(_ shop: Purchases, until done: () -> Bool) async {
        for _ in 0..<40 {
            await shop.refresh()
            if done() { return }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    func testBothPricesLoad() async throws {
        _ = try session()
        let shop = Purchases()
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .ready)
        XCTAssertEqual(shop.prices, [.monthly: "$4.99", .yearly: "$14.99"])
        await shop.refresh()
        XCTAssertNil(shop.status.plan)
    }

    func testYearlyTurnsOnThenEnds() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .bought)
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), .now)
        XCTAssertTrue(shop.status.renews)
        try store.expireSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now, "the end date is kept, so past words stay right")
    }

    func testMonthlyTurnsOnAndEndsWhenRefunded() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertEqual(result, .bought)
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertTrue(shop.status.renews)
        try store.refundTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now)
    }

    func testMonthlyThatRunsOutEnds() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        try store.expireSubscription(productIdentifier: PlusStatus.Plan.monthly.id)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        XCTAssertLessThanOrEqual(try XCTUnwrap(shop.status.end), .now)
    }

    /// The plan runs out by itself, and the same one is bought again.
    func testBuyingAgainAfterThePlanEnded() async throws {
        for plan in PlusStatus.Plan.allCases {
            let store = try session(), shop = Purchases()
            store.timeRate = .oneRenewalEveryThirtySeconds
            await shop.loadPrices()
            _ = await shop.buy(plan)
            try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
            for _ in 0..<80 where shop.status.plan != nil {
                try await Task.sleep(for: .seconds(1))
                await shop.refresh()
            }
            XCTAssertNil(shop.status.plan, "\(plan) should have run out")
            store.timeRate = .realTime
            let result = await shop.buy(plan)
            XCTAssertEqual(result, .bought)
            XCTAssertEqual(shop.status.plan, plan)
            XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), .now)
        }
    }

    /// Going up to yearly happens at once, and only one of the two is ever on.
    func testMonthlyToYearlySwitchesRightAway() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        _ = await shop.buy(.yearly)
        await wait(shop) { shop.status.plan == .yearly }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertNil(shop.status.next)
        // Refunding the yearly one ends Plus. The old monthly one does not come back to life.
        let yearly = try XCTUnwrap(store.allTransactions().first { $0.productIdentifier == PlusStatus.Plan.yearly.id })
        try store.refundTransaction(identifier: yearly.identifier)
        await wait(shop) { shop.status.plan == nil }
        XCTAssertNil(shop.status.plan)
        let end = shop.status.end
        await shop.refresh()
        XCTAssertEqual(shop.status.end, end, "the end date stays put")
    }

    /// Going down to monthly waits for the end of the paid year.
    func testYearlyToMonthlyWaitsForTheRenewal() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        _ = await shop.buy(.monthly)
        await wait(shop) { shop.status.next == .monthly }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertEqual(shop.status.next, .monthly)
        try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertNil(shop.status.next)
    }

    func testFailedPaymentSaysSo() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        store.failTransactionsEnabled = true
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .notCharged)
        XCTAssertNil(shop.status.plan)
    }

    func testAskToBuyWaitsThenTurnsOn() async throws {
        let store = try session(), shop = Purchases()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertEqual(result, .waiting)
        await shop.refresh()
        XCTAssertNil(shop.status.plan, "nothing unlocks before a parent says yes")
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
    }

    /// As above, with nobody asking Apple again: the app has to hear of it by itself.
    func testAYesFromAParentIsHeardWithoutAsking() async throws {
        let store = try session(), shop = Purchases()
        shop.start()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        _ = await shop.buy(.monthly)
        try store.approveAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        for _ in 0..<40 where shop.status.plan == nil { try await Task.sleep(for: .milliseconds(250)) }
        XCTAssertEqual(shop.status.plan, .monthly)
    }

    func testAskToBuyRefusedStaysFree() async throws {
        let store = try session(), shop = Purchases()
        store.askToBuyEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.yearly)
        XCTAssertEqual(result, .waiting)
        try store.declineAskToBuyTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        try await Task.sleep(for: .seconds(1))
        await shop.refresh()
        XCTAssertNil(shop.status.plan)
    }

    /// Apple stops the purchase to ask for something, such as new terms, and it goes through later.
    func testInterruptedPurchaseFinishesLaterAndOnce() async throws {
        let store = try session(), shop = Purchases()
        shop.start()
        store.interruptedPurchasesEnabled = true
        await shop.loadPrices()
        let result = await shop.buy(.monthly)
        XCTAssertNotEqual(result, .bought)
        XCTAssertNil(shop.status.plan)
        store.interruptedPurchasesEnabled = false
        try store.resolveIssueForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { shop.status.plan == .monthly }
        XCTAssertEqual(shop.status.plan, .monthly)
        XCTAssertEqual(store.allTransactions().filter { $0.state == .purchased }.count, 1)
    }

    func testYearlyRenews() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        let end = try XCTUnwrap(shop.status.end)
        try store.forceRenewalOfSubscription(productIdentifier: PlusStatus.Plan.yearly.id)
        await wait(shop) { shop.status.end.map { $0 > end } ?? false }
        XCTAssertEqual(shop.status.plan, .yearly)
        XCTAssertGreaterThan(try XCTUnwrap(shop.status.end), end)
    }

    func testCanceledYearlyStaysOnUntilItsEnd() async throws {
        let store = try session(), shop = Purchases()
        await shop.loadPrices()
        _ = await shop.buy(.yearly)
        try store.disableAutoRenewForTransaction(identifier: XCTUnwrap(store.allTransactions().first).identifier)
        await wait(shop) { !shop.status.renews }
        XCTAssertFalse(shop.status.renews)
        XCTAssertEqual(shop.status.plan, .yearly)
    }

    /// The card fails at renewal. With Apple's days of grace Plus stays on, and without them it ends.
    func testFailedCardAtRenewal() async throws {
        for plan in PlusStatus.Plan.allCases {
            for grace in [true, false] {
                let store = try session(), shop = Purchases()
                store.billingGracePeriodIsEnabled = grace
                store.shouldEnterBillingRetryOnRenewal = true
                await shop.loadPrices()
                _ = await shop.buy(plan)
                try store.forceRenewalOfSubscription(productIdentifier: plan.id)
                if !grace { await wait(shop) { shop.status.plan == nil } } else { try await Task.sleep(for: .seconds(1)); await shop.refresh() }
                XCTAssertEqual(shop.status.plan, grace ? plan : nil, "\(plan), grace: \(grace)")
                XCTAssertEqual(shop.status.paymentFailed, grace)
            }
        }
    }

    func testANewInstallFindsAnOldPurchase() async throws {
        _ = try session()
        let before = Purchases()
        await before.loadPrices()
        let nothing = await before.restore()
        XCTAssertFalse(nothing)
        _ = await before.buy(.monthly)
        let defaults = UserDefaults(suiteName: "reinstalled")!
        defaults.removePersistentDomain(forName: "reinstalled")
        let model = AppModel(store: DiaryStore(defaults: defaults))
        let found = await model.purchases.restore()
        XCTAssertTrue(found)
        model.choose(level: .rare)
        XCTAssertTrue(model.isPlus)
    }

    /// Apple's store cannot be reached: people who paid keep Plus, others can try again.
    func testStoreOutOfReach() async throws {
        let store = try session(), paid = Purchases()
        await paid.loadPrices()
        _ = await paid.buy(.monthly)
        try await store.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
        let shop = Purchases()
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .failed)
        await shop.refresh()
        XCTAssertEqual(shop.status.plan, .monthly)
        try await store.setSimulatedError(nil, forAPI: .loadProducts)
        await shop.loadPrices()
        XCTAssertEqual(shop.shelf, .ready)
    }
}

@MainActor
final class ModelTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "model")
        defaults.removePersistentDomain(forName: "model")
    }

    override func tearDown() async throws { Clock.pinned = nil }

    private func open() -> AppModel { AppModel(store: DiaryStore(defaults: defaults)) }
    private func at(_ day: Int, _ hour: Int = 10) -> Date { Moment(day: day, minute: hour * 60).date() }

    // MARK: What free leaves out

    /// 30 days of words: free shows the last 7 days, Plus all of them, and after Plus it is 7 again.
    func testPastWordsOnFreeWithPlusAndAfterIt() {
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

    func testWhatSettingsSaysOnFreeAndWithPlus() {
        Clock.pinned = at(9538)
        let model = open()
        model.choose(level: .sharp)
        func values() -> [String] { [model.topicsValue, model.wordsADayValue, model.plusValue].map { String(localized: $0) } }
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

    func testTheSentenceOnThePlusPage() {
        let end = at(9564), date = "March\u{A0}10, 2027"
        func says(_ status: PlusStatus) -> String? { status.sentence.map { String(localized: $0) } }
        for (plan, other) in [(PlusStatus.Plan.monthly, PlusStatus.Plan.yearly), (.yearly, .monthly)] {
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true)), "Your \(plan) plan renews on \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: false)), "Your \(plan) plan is canceled. Plus stays on until \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true, next: other)), "Your \(plan) plan changes to \(other) on \(date).")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: true, paymentFailed: true)), "Your last payment didn’t go through. Plus stays on while Apple tries again.")
            XCTAssertEqual(says(PlusStatus(plan: plan, end: end, renews: false, paymentFailed: true)), "Your \(plan) plan is canceled. Plus stays on until \(date).")
        }
        XCTAssertNil(says(PlusStatus(end: end)), "a plan that is over gets no date in the future")
    }

    // MARK: Dates

    func testDatesOfPastWords() {
        // Day 9496 is Friday, January 1, 2027.
        func says(_ day: Int, _ hour: Int = 0, busy: Bool = false) -> String {
            Diary.Entry(at: Moment(day: day, minute: hour * 60), slot: 0, word: "luminous").when(today: 9496, isBusyDay: busy).replacingOccurrences(of: "\u{202F}", with: " ")
        }
        XCTAssertEqual([9496, 9495, 9490].map { says($0) }, ["Today", "Thu 31", "Sat 26"])
        XCTAssertEqual([9489, 9465, 9464].map { says($0) }, ["Dec 25", "Dec 1", "Nov 30"], "a week ago, and across a month")
        XCTAssertEqual([9167, 9166, 9131].map { says($0) }, ["Feb 6", "Feb 5, 2026", "Jan 1, 2026"], "across a year")
        XCTAssertEqual([says(9496, 19, busy: true), says(9495, 7, busy: true), says(9489, 11, busy: true)], ["Today, 7 PM", "Thu 31, 7 AM", "Dec 25, 11 AM"])
        XCTAssertEqual([says(9496, 19), says(9496, 0, busy: true), says(9131, 15, busy: true)], ["Today", "Today", "Jan 1, 2026"])
        XCTAssertEqual(Moment(day: 9496, minute: 5).longDay, "Friday, January 1")
        XCTAssertEqual(Moment(day: 9495, minute: 1439).longDay, "Thursday, December 31")
    }

    // MARK: Saving

    /// Every choice, changed away from how it starts and read by a new model, and then changed back.
    func testEveryChoiceIsStillThereNextTime() {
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

    func testNewPersonStartsAtSetupAndIsRememberedAfter() {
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

    func testSetupLeftHalfwayCarriesOn() {
        AppModel(store: DiaryStore(defaults: defaults)).choose(level: .rare)
        let again = AppModel(store: DiaryStore(defaults: defaults))
        XCTAssertTrue(again.isSettingUp)
        XCTAssertTrue(again.isResuming)
        XCTAssertEqual(again.path, [])
        XCTAssertEqual(again.current?.word, "susurrus")
    }

    func testTwoQuickTapsOpenAScreenOnce() {
        let model = AppModel(store: DiaryStore(defaults: defaults))
        model.go(to: .lockGuide); model.go(to: .homeGuide); model.go(to: .homeGuide)
        XCTAssertEqual(model.path, [.lockGuide, .homeGuide])
    }

    func testAWidgetTapOpensTheWordItShowed() throws {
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

    func testANewTopicIsAnnouncedOnceToPeopleWithPlus() {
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

    func testWhenThePricesMayComeUpByThemselves() {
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

    func testWhenApplesRatingRequestMayBeAskedFor() {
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

    func testPricesNeverComeUpForPeopleWhoHaveOrHadPlus() {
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

    func testPlusEndedNoticeShowsOnceAndStaysUntilDismissed() {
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
        XCTAssertFalse(AppModel(store: DiaryStore(defaults: defaults)).showsPlusEnded)
    }
}
