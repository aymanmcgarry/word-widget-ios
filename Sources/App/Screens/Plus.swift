import StoreKit
import SwiftUI

/// The only screen that asks for money: four lights cross the sky, one for each word of the day.
struct PlusScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var plan = PlusStatus.Plan.monthly
    @State private var isBusy = false
    @State private var message: LocalizedStringResource?
    @State private var showsNotCharged: Bool
    @State private var showsPrivacy = false

    init(showsNotCharged: Bool = false, plan: PlusStatus.Plan = .monthly) {
        _showsNotCharged = State(initialValue: showsNotCharged)
        _plan = State(initialValue: plan)
    }

    private var shop: Purchases { model.purchases }

    var body: some View {
        GeometryReader { space in
            let isShort = space.size.height < 700
            ScrollView {
                VStack(spacing: 0) {
                    HStack(alignment: .top) {
                        Heading("New words from\ndawn to dusk", size: isShort ? 32 : 38)
                        Spacer(minLength: 0)
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                                .frame(width: 44, height: 44).background(.white.opacity(0.18), in: .circle)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Close")
                    }
                    .clearOfWindowButtons()
                    .padding(.horizontal, 28).padding(.top, isShort ? 12 : 26)
                    Spacer(minLength: 0)
                    Sky(height: isShort ? 130 : 200)
                    Spacer(minLength: 0)
                    VStack(spacing: 8) {
                        Lines("Meet 4 words a day, 3 of them from\ntopics you pick, and keep every one").font(.sora(16.5)).lineSpacing(4)
                        Lines("And a new topic of 30 words\nin every monthly update").font(.sora(16.5, .bold)).lineSpacing(4)
                    }
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 28)
                    Spacer(minLength: isShort ? 10 : 18)
                    prices.padding(.horizontal, 20)
                    Spacer(minLength: isShort ? 12 : 22)
                    VStack(spacing: 12) {
                        buyButton
                        Text(terms).font(.sora(12.5)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            Button("Restore", action: restore).disabled(isBusy)
                            Link("Terms", destination: AppInfo.terms)
                            Button("Privacy") { showsPrivacy = true }
                        }
                        .buttonStyle(FootButton())
                    }
                    .padding(.horizontal, 28)
                }
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityHidden(showsNotCharged)
        .foregroundStyle(.white)
        .background { GlowView(glow: .mood("A"), shaded: true).ignoresSafeArea() }
        .overlay { if showsNotCharged { notCharged } }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .task { await shop.loadPrices() }
        // A purchase that had to wait, for a parent or for the bank, went through while this was open.
        .onChange(of: shop.status.plan) { old, new in if old == nil, new != nil, !isBusy { finish() } }
        .message($message)
        .sheet(isPresented: $showsPrivacy) { NavigationStack { PrivacyScreen(isSheet: true) } }
        .interactiveDismissDisabled(isBusy)
    }

    private var prices: some View {
        VStack(spacing: 0) {
            price("Monthly", "a month", .monthly)
            price("Yearly", "a year", .yearly)
        }
        .padding(8).glass()
    }

    private func price(_ name: LocalizedStringResource, _ period: LocalizedStringResource, _ item: PlusStatus.Plan) -> some View {
        let isOn = plan == item, isLarge = textSize.isAccessibilitySize
        // Side by side, or below each other when the text is very large. The price always shows whole.
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout())
        return Button { plan = item } label: {
            layout {
                Text(name)
                if !isLarge { Spacer() }
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(shop.prices[item] ?? "…").font(.sora(25, .bold)).tight(0.6).lineLimit(1).minimumScaleFactor(0.6).layoutPriority(1)
                    Text(period).font(.sora(14.5))
                }
            }
            .font(.sora(17, isOn ? .bold : .semibold))
            .padding(.horizontal, 20).padding(.vertical, isLarge ? 8 : 0).frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .foregroundStyle(isOn ? Color.ink : .white)
            .background { if isOn { RoundedRectangle(cornerRadius: 23).fill(.white) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(item.rawValue)
    }

    @ViewBuilder private var buyButton: some View {
        if shop.shelf == .failed {
            Button("Prices didn’t load. Try again") { Task { await shop.loadPrices() } }.buttonStyle(DarkButton())
        } else {
            Button(action: buy) {
                if isBusy || shop.shelf == .loading { ProgressView().tint(.white) } else { Text(subscribe) }
            }
            .buttonStyle(DarkButton())
            .disabled(isBusy || shop.shelf != .ready)
            .accessibilityLabel(Text(subscribe))
            .accessibilityIdentifier("subscribe")
        }
    }

    private var subscribe: LocalizedStringResource {
        guard let price = shop.prices[plan] else { return "Subscribe" }
        return plan == .monthly ? "Subscribe for \(price) a month" : "Subscribe for \(price) a year"
    }

    private var terms: LocalizedStringResource {
        if shop.shelf != .ready { return "Your free word a day carries on either way." }
        let price = shop.prices[plan] ?? ""
        return plan == .monthly ? "\(price) charged today. Renews every month at \(price) until you cancel, any time, in Settings."
            : "\(price) charged today. Renews every year at \(price) until you cancel, any time, in Settings."
    }

    private var notCharged: some View {
        ZStack {
            Color(hex: 0x100228).opacity(0.7).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 12) {
                Heading("Nothing was charged", size: 26, weight: .medium)
                Text("The App Store did not complete the payment. Your free word a day carries on.").font(.sora(16)).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Try again") { showsNotCharged = false; buy() }.buttonStyle(PillButton(kind: .violet, height: 52)).padding(.top, 8)
                Button("Not now") { showsNotCharged = false }.buttonStyle(QuietButton())
            }
            .foregroundStyle(Color.ink)
            .padding(26).background(.white, in: .rect(cornerRadius: 30)).padding(28)
        }
        .accessibilityAddTraits(.isModal)
    }

    private func buy() {
        guard !isBusy else { return }
        isBusy = true
        Task {
            switch await shop.buy(plan) {
            case .bought: finish()
            case .cancelled: break
            case .waiting: message = "This is waiting for approval. Plus turns on by itself as soon as it’s approved."
            case .notCharged: showsNotCharged = true
            case .unconfirmed: message = "Apple couldn’t confirm this purchase, so Plus is not on yet. Tap Restore in a minute."
            }
            isBusy = false
        }
    }

    private func restore() {
        guard !isBusy else { return }
        isBusy = true
        Task {
            if await shop.restore() { finish() } else { message = "No purchase was found for this Apple Account." }
            isBusy = false
        }
    }

    /// Straight on to picking topics, now unlocked.
    private func finish() {
        if case .topic = model.path.last { model.path.removeLast() }
        model.go(to: .topics)
        dismiss()
    }
}

private struct DarkButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.sora(18, .bold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54).background(Color(hex: 0x1A0B4A), in: .capsule)
            .contentShape(.capsule).scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// Small text, but as easy to hit as any other button.
private struct FootButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.sora(13)).padding(.horizontal, 10).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Four lights on an arc, from 7 in the morning to 7 at night.
private struct Sky: View {
    let height: CGFloat
    /// The day starts on the right where people read from right to left.
    @Environment(\.layoutDirection) private var direction
    private let lights: [(Double, LocalizedStringResource, String)] = [(48, "7 AM", "nascent"), (144, "11 AM", "incisive"), (246, "3 PM", "languid"), (342, "7 PM", "halcyon")]

    var body: some View {
        GeometryReader { space in
            let wide = space.size.width / 390, tall = height / 200
            Path { path in
                path.move(to: CGPoint(x: -20 * wide, y: 150 * tall))
                path.addQuadCurve(to: CGPoint(x: 410 * wide, y: 150 * tall), control: CGPoint(x: 195 * wide, y: -50 * tall))
            }
            .stroke(.white.opacity(0.55), lineWidth: 1.5)
            ForEach(lights, id: \.0) { place, time, word in
                let x = direction == .rightToLeft ? 390 - place : place
                let t = (x + 20) / 430, y = ((1 - t) * (1 - t) + t * t) * 150 - 2 * t * (1 - t) * 50
                Circle().fill(.white).frame(width: 18, height: 18)
                    .background { Circle().fill(.white.opacity(0.25)).frame(width: 34, height: 34) }
                    .position(x: x * wide, y: y * tall)
                VStack(spacing: 3) {
                    Text(word).font(.soraFixed(17, .semibold, english: true))
                    Text(time).font(.soraFixed(13))
                }
                .fixedSize()
                .position(x: x * wide, y: y * tall + 46)
            }
        }
        // The places above are counted from the left.
        .english()
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A new word at 7 AM, 11 AM, 3 PM and 7 PM")
    }
}

/// For somebody who has Plus: what is on, and how to change it.
struct PlusStatusScreen: View {
    @Environment(AppModel.self) private var model
    @State private var managesPlan = false

    private var status: PlusStatus { model.purchases.status }

    private var about: LocalizedStringResource {
        // "March 10" stays on one line.
        let until = status.end?.formatted(.dateTime.month(.wide).day().year()).replacing(" ", with: String(UnicodeScalar(UInt8(0xA0))), maxReplacements: 1) ?? ""
        // Whole sentences, because other languages order the words differently.
        switch (status.plan, status.next, status.renews) {
        case (.monthly, .yearly, _): return "Your monthly plan changes to yearly on \(until)."
        case (.yearly, .monthly, _): return "Your yearly plan changes to monthly on \(until)."
        case (.yearly, _, true): return "Your yearly plan renews on \(until)."
        case (.yearly, _, false): return "Your yearly plan is canceled. Plus stays on until \(until)."
        case (_, _, true): return "Your monthly plan renews on \(until)."
        case (_, _, false): return "Your monthly plan is canceled. Plus stays on until \(until)."
        }
    }

    private var parts: [String] {
        [String(localized: "New words at 7 AM, 11 AM, 3 PM and 7 PM"), String(localized: "\(Topic.allCases.count) topics to pick from"),
         String(localized: "A new topic in every monthly update"), String(localized: "Every past word, kept")]
    }

    var body: some View {
        Page(title: "Plus") {
            VStack(alignment: .leading, spacing: 20) {
                Heading("Plus is on")
                Text(about).font(.sora(17)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(parts, id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).accessibilityHidden(true)
                            // "3 PM" stays on one line.
                            Text(line.replacingOccurrences(of: " AM", with: "\u{A0}AM").replacingOccurrences(of: " PM", with: "\u{A0}PM")).font(.sora(17)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(22).frame(maxWidth: .infinity, alignment: .leading).glass()
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Button("Change or cancel") { managesPlan = true }.buttonStyle(PillButton())
        }
        // Apple's own page: it switches between monthly and yearly, and cancels.
        .manageSubscriptionsSheet(isPresented: $managesPlan)
        .onChange(of: managesPlan) { _, isOpen in if !isOpen { Task { await model.purchases.refresh() } } }
    }
}
