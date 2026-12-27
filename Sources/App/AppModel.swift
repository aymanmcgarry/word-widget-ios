import Foundation
import Observation
#if canImport(WidgetKit)
import WidgetKit
#endif

enum Route: Hashable {
    case level, firstWord, lockGuide, homeGuide, past, word(Diary.Entry), settings, evening, favorites, favorite(Word), topics, topic(Topic), help, about, licenses, privacy, plusStatus
}

@MainActor
@Observable
final class AppModel {
    let words = WordList.bundled
    let purchases = Purchases()
    private(set) var diary: Diary?
    /// The word on show. The widgets show the same one.
    private(set) var current: Diary.Entry?
    /// Kept here, and not asked for by the screens, so that an open page changes its dates at midnight.
    private(set) var today = Moment(Clock.now).day
    /// True from the first open until the guides are done, so the screens behind don't change under the reader.
    var isSettingUp: Bool
    /// Setup was left halfway last time: it carries on from the first word, without asking for the level again.
    let isResuming: Bool
    var path: [Route] = []
    /// Opens a screen once, also when the button gets two quick taps.
    func go(to route: Route) { if path.last != route { path.append(route) } }
    var showsPaywall = false {
        didSet { if showsPaywall { sawPrices() } }
    }
    /// The prices have been on screen, so they never come up by themselves again.
    private var hasSeenPrices: Bool
    /// True once the prices have been up since the app was started.
    private var hadPricesUp = false
    /// The day Apple's rating request was last asked for.
    private var ratingDay: Int?
    private(set) var showsPlusEnded: Bool
    /// The widgets hide the meaning in the evening and ask for it.
    var asksInTheEvening: Bool {
        didSet {
            guard !isPretending, asksInTheEvening != oldValue else { return }
            store.asksInTheEvening = asksInTheEvening
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    /// The topic that came with the last monthly update.
    @ObservationIgnored var newestTopic = Topic.monthly.last
    /// The last monthly topic this person has been told about.
    private var seenTopic: String?

    @ObservationIgnored private let store: DiaryStore
    @ObservationIgnored private var isPretending = false

    init(store: DiaryStore = .shared) {
        self.store = store
        store.keepUnreadable()
        let saved = store.load()
        diary = saved
        asksInTheEvening = store.asksInTheEvening
        isSettingUp = saved == nil || store.defaults.bool(forKey: "setupUnfinished")
        isResuming = saved != nil && store.defaults.bool(forKey: "setupUnfinished")
        showsPlusEnded = store.defaults.bool(forKey: "plusEndedNotice")
        hasSeenPrices = store.defaults.bool(forKey: "seenPrices")
        seenTopic = store.defaults.string(forKey: "seenTopic")
        ratingDay = store.defaults.object(forKey: "ratingDay") as? Int
        purchases.onChange = { [weak self] in self?.apply($0) }
        catchUp()
    }

    // MARK: Reading

    var isPlus: Bool { diary?.isPlus(at: Clock.now) ?? false }
    var level: Level { diary?.level ?? .sharp }
    var topics: Set<Topic> { diary?.topics ?? [] }
    var history: [Diary.Entry] { diary?.history(at: Clock.now) ?? [] }
    /// The newest topic, until a person with Plus has seen it. With no topic picked, all of them are on already.
    var newTopic: Topic? {
        guard isPlus, !topics.isEmpty, let topic = newestTopic, topic.rawValue != seenTopic, !topics.contains(topic) else { return nil }
        return topic
    }
    /// Once ever, the prices come up by themselves: on somebody's second day or later, over the word they came to read.
    /// Never in setup, on another screen, beside a notice, or for people who have or had Plus.
    var mayOfferPlus: Bool {
        guard !isPretending, !hasSeenPrices, !isSettingUp, !showsPaywall, !showsPlusEnded, path.isEmpty, let diary, diary.plusEnds == nil,
              let first = diary.past.first, let current else { return false }
        return current.at.day > first.at.day
    }
    /// After hearing a word to the end, from the second week on, and then not again for four months.
    /// Never beside a notice or the prices. Apple decides whether it really shows.
    var mayAskForRating: Bool {
        guard !isPretending, !isSettingUp, !showsPaywall, !hadPricesUp, !mayOfferPlus, !showsPlusEnded, newTopic == nil, path.isEmpty,
              let first = diary?.past.first else { return false }
        let today = Moment(Clock.now).day
        return today - first.at.day >= 7 && today - (ratingDay ?? -1000) >= 120
    }
    func word(_ entry: Diary.Entry) -> Word? { words.word(entry.word) }
    /// The last one saved comes first.
    var favorites: [Word] { (diary?.favorites ?? []).reversed().compactMap(words.word) }
    func isFavorite(_ word: Word) -> Bool { diary?.favorites.contains(word.id) ?? false }

    // MARK: Changing

    func choose(level: Level) {
        if diary == nil {
            diary = Diary(level: level)
            if !isPretending { store.defaults.set(true, forKey: "setupUnfinished") }
        }
        change { $0.setLevel(level, at: Clock.now, words: words) }
        // Somebody who already owns Plus on another phone gets it here too.
        if purchases.status.end != nil { apply(purchases.status) }
    }

    func choose(topics: Set<Topic>) { change { $0.setTopics(topics, at: Clock.now, words: words) } }

    func toggleFavorite(_ word: Word) { change { $0.toggleFavorite(word.id) } }

    /// Everything this app has written down about somebody, apart from their choices.
    func deleteWords() {
        change { $0.forgetWords(at: Clock.now, words: words) }
        if !isPretending { store.forgetUnreadable() }
    }

    private func sawPrices() {
        hasSeenPrices = true
        hadPricesUp = true
        if !isPretending { store.defaults.set(true, forKey: "seenPrices") }
    }

    func askedForRating() {
        ratingDay = Moment(Clock.now).day
        if !isPretending { store.defaults.set(ratingDay, forKey: "ratingDay") }
    }

    func sawNewTopic() {
        guard let topic = newestTopic, topic.rawValue != seenTopic else { return }
        seenTopic = topic.rawValue
        if !isPretending { store.defaults.set(seenTopic, forKey: "seenTopic") }
    }

    func finishSetup() {
        isSettingUp = false
        path = []
        store.defaults.removeObject(forKey: "setupUnfinished")
    }

    func dismissPlusEnded() {
        showsPlusEnded = false
        store.defaults.set(false, forKey: "plusEndedNotice")
    }

    /// On opening the app, at midnight, and when the next word is due.
    func catchUp() { change { $0.catchUp(to: Clock.now, words: words) } }

    func opened() async {
        catchUp()
        guard !isPretending else { return }
        purchases.start()
        await purchases.refresh()
    }

    /// Waits for each new word while the app is open, and for the end of a plan: Apple sends no news when one runs out.
    func keepUp() async {
        while !Task.isCancelled {
            guard (try? await Task.sleep(for: .seconds(secondsToNextLook))) != nil else { return }
            catchUp()
            // In a task of its own: what Apple says starts keepUp again, and a question cut short could look like a plan that is over.
            if !isPretending, purchases.status.isOn { await Task { await purchases.refresh() }.value }
        }
    }

    /// One second after the next word is due, the day changes or the plan ends, and at least every ten minutes, in case the clock is changed.
    var secondsToNextLook: Double {
        guard let diary else { return 1 }
        let now = Clock.now
        let next = diary.entries(through: now.addingTimeInterval(3600), words: words).first { $0.at > Moment(now) }
        let waits = [next?.at.date(), Moment(day: Moment(now).day + 1).date(), purchases.status.isOn ? purchases.status.end : nil].compactMap { $0?.timeIntervalSince(now) }
        return (waits.filter { $0 > 0 } + [600]).min()! + 1
    }

    /// A tap on a widget. It opens the word the widget was showing, and it also means the widget has been added, so setup is over.
    func open(_ url: URL) {
        guard url.scheme == AppInfo.scheme, let diary else { return }
        showsPaywall = false
        finishSetup()
        catchUp()
        if let entry = AppInfo.entry(for: url, in: diary.past), entry != current { path = [.word(entry)] }
    }

    func refreshWidgets() {
        catchUp()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func apply(_ status: PlusStatus) {
        let had = store.defaults.bool(forKey: "hadPlus"), has = status.isOn
        if had != has { store.defaults.set(has, forKey: "hadPlus") }
        if had && !has {
            showsPlusEnded = true
            store.defaults.set(true, forKey: "plusEndedNotice")
        } else if has { dismissPlusEnded() }
        change { $0.setPlus(from: status.start, to: status.end, at: Clock.now, words: words) }
    }

    private func change(_ edit: (inout Diary) -> Void) {
        guard var new = diary else { return }
        edit(&new)
        diary = new
        today = Moment(Clock.now).day
        if !isPretending, new != store.load() {
            store.save(new)
            WidgetCenter.shared.reloadAllTimelines()
        }
        let showing = Diary.showing(new.past, at: Moment(Clock.now))
        if showing != current { current = showing }
    }

    #if DEBUG
    func pretend(_ diary: Diary?, status: PlusStatus = PlusStatus(), ended: Bool = false) {
        isPretending = true
        self.diary = diary
        isSettingUp = diary == nil
        showsPlusEnded = ended
        purchases.pretend(status)
        catchUp()
    }
    #endif
}
