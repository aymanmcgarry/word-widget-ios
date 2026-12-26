#if DEBUG
import SwiftUI

/// Opens straight on one screen with made-up history, for pictures: launch with `-demo past`.
/// `-reset` starts the real app as if it had just been installed.
struct Demo: View {
    static var step: String? { UserDefaults.standard.string(forKey: "demo") }
    let step: String
    @Environment(AppModel.self) private var model

    static func prepare(_ model: AppModel) {
        guard let step else { return }
        let plus = ["topicsOn", "pastPlus", "favorites", "settingsPlus", "plusStatus", "switching", "paymentFailed", "newTopic"].contains(step)
        let start = Moment(day: 9538, minute: 420).date() // Friday, February 12, 2027
        Clock.pinned = start.addingTimeInterval(plus ? 12.1 * 3600 : 180)
        if step == "welcome" { return model.pretend(nil) }
        if step == "first" { Clock.pinned = start.addingTimeInterval(-6 * 86_400) }
        var diary = Diary(level: .sharp)
        for back in (0...6).reversed() where step != "first" || back == 6 {
            let day = start.addingTimeInterval(Double(-back) * 86_400 + 60)
            if plus && back == 2 { diary.setPlus(from: day, to: .distantFuture, at: day, words: model.words) }
            diary.catchUp(to: day, words: model.words)
        }
        if step == "favorites" { diary.past.suffix(12).filter { $0.slot != 2 }.forEach { diary.toggleFavorite($0.word) } }
        if step == "newTopic" { model.newestTopic = .arts }
        var status = PlusStatus()
        if plus { status = PlusStatus(plan: .monthly, start: start, end: start.addingTimeInterval(26 * 86_400), renews: true, next: step == "switching" ? .yearly : nil, paymentFailed: step == "paymentFailed") }
        model.pretend(diary, status: status, ended: step == "ended")
        if plus && step != "newTopic" { model.sawNewTopic() }
        if ["first", "level", "lock", "home"].contains(step) { model.isSettingUp = true }
        let routes: [String: Route] = [
            "level": .level, "first": .firstWord, "lock": .lockGuide, "home": .homeGuide, "past": .past, "pastPlus": .past, "favorites": .favorites, "noFavorites": .favorites,
            "settings": .settings, "settingsPlus": .settings, "topics": .topics, "topicsOn": .topics, "topic": .topic(.food),
            "evening": .evening, "help": .help, "about": .about, "licenses": .licenses, "privacy": .privacy, "plusStatus": .plusStatus, "switching": .plusStatus, "paymentFailed": .plusStatus,
        ]
        if let route = routes[step] { model.path = [route] }
    }

    var body: some View {
        switch step {
        case "plus": PlusScreen()
        case "plusYearly": PlusScreen(plan: .yearly)
        case "failed": PlusScreen(showsNotCharged: true)
        case "faces": faces()
        case "facesEvening": faces(asks: true)
        case "glows": glows
        default: RootView()
        }
    }

    private func faces(asks: Bool = false) -> some View {
        let words = ["luminous", "flibbertigibbet", "al dente", "prestidigitation"].compactMap(model.words.word)
        return ScrollView {
            VStack(spacing: 14) {
                card(words[0], .large, asks).frame(width: 338, height: 354)
                HStack(spacing: 22) { card(words[0], .small, asks); card(words[1], .small, asks) }.frame(height: 158)
                card(words[3], .medium, asks).frame(width: 338, height: 158)
                LockFace(word: words[1], asks: asks).frame(width: 160, height: 72)
            }
            .frame(maxWidth: .infinity)
        }
        .background(Color(hex: 0x8E9BFF))
    }

    private func card(_ word: Word, _ size: HomeFace.Size, _ asks: Bool) -> some View {
        HomeFace(word: word, size: size, asks: asks).padding(16).background { GlowView(glow: .mood(word.mood)) }.clipShape(.rect(cornerRadius: 22))
    }

    private var glows: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 4) {
            ForEach(Glow.moods.keys.sorted(), id: \.self) { letter in
                GlowView(glow: .mood(letter)).aspectRatio(0.5, contentMode: .fit).overlay { Text(letter) }
            }
        }
    }
}
#endif
