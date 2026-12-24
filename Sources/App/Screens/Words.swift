import StoreKit
import SwiftUI

struct TodayScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    /// Long enough to read the word, what it means and the example.
    private static let readingTime = Duration.seconds(8)

    var body: some View {
        if let entry = model.current, let word = model.word(entry) {
            Page(glow: .mood(word.mood)) {
                WordBody(word: word)
            } bottom: {
                if model.showsPlusEnded { ended } else if let topic = model.newTopic { new(topic) }
            }
            .animation(.easeInOut(duration: 0.4), value: word)
            // Leaving this screen or the app starts the reading time again.
            .task(id: model.mayOfferPlus && phase == .active) { await offerPlus() }
            .task(id: Speaker.shared.finished) { await askForRating() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(entry.at.longDay).font(.sora(15, .semibold)).fixedSize()
                }
                .plain()
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { model.path.append(.past) } label: { Image(systemName: "clock.arrow.circlepath") }
                        .accessibilityLabel("Past words")
                    Button { model.path.append(.settings) } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
        }
    }

    private func offerPlus() async {
        guard model.mayOfferPlus, phase == .active else { return }
        await model.purchases.loadPrices()
        try? await Task.sleep(for: Self.readingTime)
        while Speaker.shared.isSpeaking, !Task.isCancelled { try? await Task.sleep(for: .seconds(1)) }
        guard !Task.isCancelled, model.mayOfferPlus, model.purchases.shelf == .ready else { return }
        model.showsPaywall = true
    }

    private func askForRating() async {
        guard Speaker.shared.finished > 0, model.mayAskForRating else { return }
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled, phase == .active, model.mayAskForRating else { return }
        model.askedForRating()
        requestReview()
    }

    /// Once for each new topic, for people with Plus, until they answer it.
    private func new(_ topic: Topic) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("New topic: \(topic.name)").font(.sora(19, .bold))
            Text("\(model.words.topics[topic]?.count ?? 0) new words. Add it to your topics?")
                .font(.sora(15.5)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button("Add it") { withAnimation { model.choose(topics: model.topics.union([topic])); model.sawNewTopic() } }
                    .buttonStyle(PillButton(kind: .violet, height: 50))
                Button("Not now") { withAnimation { model.sawNewTopic() } }.buttonStyle(PillButton(kind: .lilac, height: 50))
            }
            .padding(.top, 8)
        }
        .foregroundStyle(Color.ink)
        .padding(22).background(.white, in: .rect(cornerRadius: 30))
        .padding(.horizontal, -12)
    }

    private var ended: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plus has ended").font(.sora(19, .bold))
            Text("You are back to one free word a day. Your topics and past words are saved if you return.")
                .font(.sora(15.5)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button("Got it") { withAnimation { model.dismissPlusEnded() } }.buttonStyle(PillButton(kind: .violet, height: 50))
                Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton(kind: .lilac, height: 50))
            }
            .padding(.top, 8)
        }
        .foregroundStyle(Color.ink)
        .padding(22).background(.white, in: .rect(cornerRadius: 30))
        .padding(.horizontal, -12)
    }
}

private extension ToolbarContent {
    /// Newer iPhones put a glass shape behind bar items. The date is only text, so it goes without.
    @ToolbarContentBuilder func plain() -> some ToolbarContent {
        #if compiler(>=6.2)
        if #available(iOS 26, *) { sharedBackgroundVisibility(.hidden) } else { self }
        #else
        self
        #endif
    }
}

struct PastWordScreen: View {
    let entry: Diary.Entry
    @Environment(AppModel.self) private var model

    var body: some View {
        if let word = model.word(entry) {
            Page(glow: .mood(word.mood), title: "\(entry.at.longDay)") { WordBody(word: word) }
        }
    }
}

struct PastScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let history = model.history
        let busyDays = Set(Dictionary(grouping: history, by: \.at.day).filter { $0.value.count > 1 }.keys)
        Page(title: "Past words") {
            LazyVStack(spacing: 0) {
                ForEach(history, id: \.self) { row($0, isBusyDay: busyDays.contains($0.at.day)) }
            }
            .padding(.top, 8)
        } bottom: {
            if !model.isPlus {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your last 7 days stay free.").font(.sora(17, .bold))
                    Text("Plus keeps every word you have met.").font(.sora(15.5))
                    Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton(height: 54)).padding(.top, 12)
                }
                .padding(.vertical, 8)
            }
        }
    }

    private func row(_ entry: Diary.Entry, isBusyDay: Bool) -> some View {
        let word = model.word(entry), glow = Glow.mood(word?.mood ?? "")
        return Button { model.path.append(.word(entry)) } label: {
            HStack(spacing: 12) {
                BigWord(text: word?.text ?? "", size: 31, weight: .light)
                Spacer(minLength: 0)
                Text(when(entry, isBusyDay: isBusyDay)).font(.sora(14.5, .semibold)).fixedSize()
            }
            .padding(.horizontal, 28).frame(minHeight: 68)
            .background {
                LinearGradient(stops: [.init(color: Color(hex: glow.top), location: 0), .init(color: Color(hex: glow.side), location: 0.52), .init(color: Color(hex: glow.base), location: 1)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    /// "Today", "Thu 24", and the hour when a day has more than one word.
    private func when(_ entry: Diary.Entry, isBusyDay: Bool) -> String {
        let date = entry.at.date(), today = Moment(Clock.now).day
        let day = entry.at.day == today ? String(localized: "Today")
            : entry.at.day > today - 7 ? "\(date.formatted(.dateTime.weekday(.abbreviated))) \(date.formatted(.dateTime.day()))"
            : date.formatted(.dateTime.month(.abbreviated).day())
        guard isBusyDay, entry.at.minute > 0 else { return day }
        // "7 PM", but "19:00": a bare 19 doesn't say it is a time.
        let hasHalves = [.oneToTwelve, .zeroToEleven].contains(Locale.current.hourCycle)
        return "\(day), \(date.formatted(hasHalves ? .dateTime.hour() : .dateTime.hour().minute()))"
    }
}
