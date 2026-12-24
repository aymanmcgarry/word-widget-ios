import SwiftUI
import UniformTypeIdentifiers

struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var message: LocalizedStringResource?
    @State private var isRestoring = false
    @State private var isDeleting = false

    private var plusValue: LocalizedStringResource {
        let status = model.purchases.status
        guard model.isPlus else { return "See what it adds" }
        guard let end = status.end else { return "On" }
        let day = end.formatted(.dateTime.month(.abbreviated).day())
        return status.renews ? "On, renews \(day)" : "On, ends \(day)"
    }

    private var topicsValue: LocalizedStringResource {
        guard model.isPlus else { return "Plus" }
        return model.topics.isEmpty ? "All" : "\(model.topics.count) on"
    }

    var body: some View {
        Page(title: "Settings") {
            VStack(spacing: 20) {
                section("My words") {
                    row("Level", "\(model.level.name)") { model.path.append(.level) }
                    row("Topics", topicsValue, isLocked: !model.isPlus) { model.path.append(.topics) }
                    row("Words a day", model.isPlus ? "4" : "1, or 4 with Plus", isLocked: !model.isPlus) { openPlus() }
                }
                section("Widgets") {
                    Toggle(isOn: Bindable(model).asksInTheEvening) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Evening question").font(.sora(16.5))
                            Text("From \(evening) your widgets hide the meaning and ask if you remember it.").font(.sora(14.5))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .tint(Color(hex: 0x7A2BE0))
                    .padding(.horizontal, 18).padding(.vertical, 12).background(.white.opacity(0.14))
                    .accessibilityIdentifier("Evening question")
                    row("Add to Lock Screen") { model.path.append(.lockGuide) }
                    row("Add to Home Screen") { model.path.append(.homeGuide) }
                    row("Widget not showing?") { model.path.append(.help) }
                }
                section("My data") {
                    ShareLink(item: WordsFile(model: model), preview: SharePreview(Text("My words"))) { label("Export my words") }
                        .buttonStyle(.plain).accessibilityIdentifier("Export my words")
                    row("Delete past words") { isDeleting = true }
                }
                section("\(AppInfo.name)") {
                    row("Plus", plusValue) { openPlus() }
                    row("Restore purchase", isRestoring ? "Checking" : nil) { restore() }
                    row("About the words") { model.path.append(.about) }
                    row("Help and contact") { openURL(AppInfo.support) }
                    row("Send feedback") { openURL(AppInfo.feedback) { if !$0 { message = .noMail } } }
                    row("Privacy") { model.path.append(.privacy) }
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        }
        .message($message)
        .alert("Delete past words?", isPresented: $isDeleting) {
            Button("Delete", role: .destructive) { model.deleteWords() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("They can’t be brought back, and your words start again from the first one. Your level, topics and Plus stay as they are.")
        }
    }

    /// "8:00 PM", or "20:00" where people count to 24.
    private var evening: String { Moment(day: 0, minute: WordTime.eveningMinute).date().formatted(date: .omitted, time: .shortened) }

    private func openPlus() {
        if model.isPlus { model.path.append(.plusStatus) } else { model.showsPaywall = true }
    }

    private func restore() {
        guard !isRestoring else { return }
        isRestoring = true
        Task {
            message = await model.purchases.restore() ? "Plus is on." : "No purchase was found for this Apple Account."
            isRestoring = false
        }
    }

    private func section(_ title: LocalizedStringResource, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.sora(14.5, .semibold)).padding(.leading, 18).accessibilityAddTraits(.isHeader)
            VStack(spacing: 1) { rows() }
                .clipShape(.rect(cornerRadius: 24))
                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.28), lineWidth: 1) }
        }
    }

    private func row(_ title: LocalizedStringResource, _ value: LocalizedStringResource? = nil, isLocked: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { label(title, value, isLocked: isLocked) }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(title.key)
    }

    private func label(_ title: LocalizedStringResource, _ value: LocalizedStringResource? = nil, isLocked: Bool = false) -> some View {
        let gold = Color(hex: 0xFFD59E)
        return HStack(spacing: 8) {
            Text(title).font(.sora(16.5))
            Spacer(minLength: 8)
            if let value {
                Text(value).font(.sora(14.5, isLocked ? .semibold : .medium)).multilineTextAlignment(.trailing)
                    .foregroundStyle(isLocked ? gold : .white)
            }
            Image(systemName: isLocked ? "lock.fill" : "chevron.right").font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isLocked ? gold : .white).accessibilityHidden(true)
        }
        .padding(.horizontal, 18).padding(.vertical, 8).frame(minHeight: 54)
        .background(.white.opacity(0.14))
        .contentShape(.rect)
    }
}

private extension LocalizedStringResource {
    static var noMail: Self { "This iPhone has no mail app set up. Write to \(AppInfo.email) instead." }
}

/// The words somebody has met, written out when they pick where to send them.
private struct WordsFile: Transferable {
    let diary: Diary?, words: WordList

    @MainActor init(model: AppModel) { (diary, words) = (model.diary, model.words) }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { file in
            let columns = [String(localized: "Date"), String(localized: "Time"), String(localized: "Word"), String(localized: "Meaning"), String(localized: "Example")]
            return Data((file.diary?.table(columns: columns, at: Clock.now, words: file.words) ?? "").utf8)
        }
        .suggestedFileName("Duskword.csv")
    }
}

struct HelpScreen: View {
    @Environment(AppModel.self) private var model
    @State private var message: LocalizedStringResource?
    private let fixes: [(LocalizedStringResource, LocalizedStringResource)] = [
        ("Open \(AppInfo.name) once", "A new widget needs the app to have been opened first."),
        ("Not in the list of apps?", "Restart your iPhone, then look for \(AppInfo.name) again."),
        ("Yesterday’s word still there?", "Changes can run a few minutes late. Open the app to refresh it now."),
    ]

    var body: some View {
        Page(title: "Widget not showing?") {
            VStack(alignment: .leading, spacing: 22) {
                Heading("Three quick fixes", size: 33).padding(.bottom, 6)
                ForEach(Array(fixes.enumerated()), id: \.offset) { index, fix in
                    HStack(alignment: .top, spacing: 14) {
                        NumberDot(number: index + 1)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(fix.0).font(.sora(18, .bold)).padding(.top, 4)
                            Text(fix.1).font(.sora(15.5)).lineSpacing(3)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Button("Refresh my widgets") {
                model.refreshWidgets()
                message = "Done. Your widgets will show today’s word in a moment."
            }
            .buttonStyle(PillButton()).padding(.bottom, 8)
            Button("Show me how to add one") { model.path.append(.lockGuide) }.buttonStyle(PillButton(kind: .outline))
        }
        .message($message)
    }
}

struct AboutScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var message: LocalizedStringResource?
    private let facts: [(LocalizedStringResource, LocalizedStringResource)] = [
        ("No made-up words", "Every word is in Open English WordNet, a public dictionary database."),
        ("Written plainly", "We rewrite each meaning in short, clear English and write every example."),
        ("Said aloud", "Your iPhone’s own voice reads the word, even with no internet."),
        ("Credits", "Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary."),
    ]

    var body: some View {
        Page(title: "About the words") {
            VStack(alignment: .leading, spacing: 22) {
                Heading("\(model.words.count.formatted()) real words,\neach one checked", size: 31).padding(.horizontal, 8)
                FactCard(facts: facts)
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        } bottom: {
            Button("Report a mistake") { openURL(AppInfo.reportMistake) { if !$0 { message = .noMail } } }.buttonStyle(PillButton())
            Button("Read the licenses") { model.path.append(.licenses) }.buttonStyle(QuietButton())
        }
        .message($message)
    }
}

struct FactCard: View {
    let facts: [(LocalizedStringResource, LocalizedStringResource)]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(facts.enumerated()), id: \.offset) { index, fact in
                if index > 0 { Rectangle().fill(.white.opacity(0.28)).frame(height: 1) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(fact.0).font(.sora(17.5, .bold))
                    Text(fact.1).font(.sora(15)).lineSpacing(3)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 15)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 22).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
        .glass()
    }
}

struct PrivacyScreen: View {
    var isSheet = false
    @Environment(\.dismiss) private var dismiss
    private let facts: [(LocalizedStringResource, LocalizedStringResource)] = [
        ("Nothing is collected", "\(AppInfo.name) has no server, no account, no ads and no tracking."),
        ("What stays on your iPhone", "Your level, your topics and the words you have met. You can export or delete them in Settings, and deleting the app deletes them too."),
        ("Payments", "Apple handles them. The app only learns whether Plus is on. It never sees your name or card."),
    ]

    var body: some View {
        Page(title: "Privacy") {
            FactCard(facts: facts).padding(.horizontal, 20).padding(.vertical, 12)
        } bottom: {
            Link("Read the full policy", destination: AppInfo.privacy).buttonStyle(QuietButton())
            if isSheet { Button("Done") { dismiss() }.buttonStyle(PillButton()) }
        }
    }
}

struct LicensesScreen: View {
    private let text = Bundle.main.url(forResource: "Licenses", withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""

    var body: some View {
        Page(title: "Licenses") {
            Text(text).font(.system(size: 14)).textSelection(.enabled).padding(.horizontal, 28).padding(.vertical, 12)
        }
    }
}
