import SwiftUI
import WidgetKit

@main
struct DuskwordApp: App {
    @State private var model: AppModel

    init() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "reset") {
            UserDefaults(suiteName: AppInfo.group)?.removePersistentDomain(forName: AppInfo.group)
        }
        // For pictures of the widget by "day" or by "night". A simulator can't change its clock.
        UserDefaults(suiteName: AppInfo.group)?.set(UserDefaults.standard.string(forKey: "pictureTime"), forKey: "pictureTime")
        WidgetCenter.shared.reloadAllTimelines()
        let model = AppModel()
        // As if this month's update had just brought this topic.
        if let topic = UserDefaults.standard.string(forKey: "topicOfTheMonth").flatMap(Topic.init) { model.newestTopic = topic }
        Demo.prepare(model)
        _model = State(initialValue: model)
        #else
        _model = State(initialValue: AppModel())
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if let step = Demo.step { Demo(step: step) } else { RootView() }
                #else
                RootView()
                #endif
            }
            .environment(model)
            .preferredColorScheme(.dark)
            .tint(.white)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            Group {
                if !model.isSettingUp { TodayScreen() } else if model.isResuming { FirstWordScreen() } else { WelcomeScreen() }
            }
                .navigationDestination(for: Route.self) { $0.screen }
        }
        // A new stack once setup is done. Changing the first screen of a stack while it goes back to it can leave out the bar with
        // the date and Settings on iOS 27.
        .id(model.isSettingUp)
        .fullScreenCover(isPresented: $model.showsPaywall) { PlusScreen() }
        .task { await model.opened() }
        .task(id: model.purchases.status) { await model.keepUp() }
        .onChange(of: phase) { _, new in if new == .active { Task { await model.opened() } } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in model.catchUp() }
        .onOpenURL { model.open($0) }
    }
}

extension Route {
    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .level: LevelScreen()
        case .firstWord: FirstWordScreen()
        case .lockGuide: GuideScreen(place: .lock)
        case .homeGuide: GuideScreen(place: .home)
        case .past: PastScreen()
        case .word(let entry): PastWordScreen(entry: entry)
        case .settings: SettingsScreen()
        case .evening: EveningScreen()
        case .favorites: FavoritesScreen()
        case .favorite(let word): Page(glow: .mood(word.mood)) { WordBody(word: word) }
        case .topics: TopicsScreen()
        case .topic(let topic): TopicScreen(topic: topic)
        case .help: HelpScreen()
        case .about: AboutScreen()
        case .licenses: LicensesScreen()
        case .privacy: PrivacyScreen()
        case .plusStatus: PlusStatusScreen()
        }
    }
}
