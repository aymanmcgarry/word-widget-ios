import StoreKit
import SwiftUI

/// The only screen that asks for money: four lights cross the sky, one for each word of the day.
struct PlusScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var plan = PlusStatus.Plan.yearly
    @State private var isBusy = false
    @State private var message: String?
    @State private var showsNotCharged: Bool
    @State private var showsPrivacy = false

    init(showsNotCharged: Bool = false, plan: PlusStatus.Plan = .yearly) {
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
                                .frame(width: 42, height: 42).background(.white.opacity(0.18), in: .circle)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Close")
                    }
                    .padding(.horizontal, 28).padding(.top, isShort ? 12 : 26)
                    Spacer(minLength: 0)
                    Sky(height: isShort ? 130 : 200)
                    Spacer(minLength: 0)
                    Text("4 words a day, 8 topics,\nand every past word").font(.sora(16.5)).lineSpacing(4).multilineTextAlignment(.center)
                    Spacer(minLength: isShort ? 10 : 18)
                    prices.padding(.horizontal, 20)
                    Spacer(minLength: isShort ? 12 : 22)
                    VStack(spacing: 12) {
                        buyButton
                        Text(terms).font(.sora(12.5)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 28) {
                            Button("Restore", action: restore).disabled(isBusy)
                            Link("Terms", destination: AppInfo.terms)
                            Button("Privacy") { showsPrivacy = true }
                        }
                        .font(.sora(13)).buttonStyle(.plain).frame(minHeight: 36)
                    }
                    .padding(.horizontal, 28)
                }
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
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
            price("Yearly", shop.yearlyPrice, .yearly)
            price("One time", shop.oncePrice, .once)
        }
        .padding(8).glass()
    }

    private func price(_ name: String, _ amount: String, _ item: PlusStatus.Plan) -> some View {
        let isOn = plan == item
        return Button { plan = item } label: {
            HStack {
                Text(name)
                Spacer()
                Text(amount.isEmpty ? "…" : amount)
            }
            .font(.sora(17, isOn ? .bold : .semibold))
            .padding(.horizontal, 20).frame(minHeight: 54)
            .foregroundStyle(isOn ? Color.ink : .white)
            .background { if isOn { RoundedRectangle(cornerRadius: 23).fill(.white) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(item == .yearly ? "yearly" : "once")
    }

    @ViewBuilder private var buyButton: some View {
        if shop.shelf == .failed {
            Button("Prices didn’t load. Try again") { Task { await shop.loadPrices() } }.buttonStyle(DarkButton())
        } else {
            Button(action: buy) {
                if isBusy || shop.shelf == .loading { ProgressView().tint(.white) } else { Text("Get Plus") }
            }
            .buttonStyle(DarkButton())
            .disabled(isBusy || shop.shelf != .ready)
            .accessibilityLabel("Get Plus")
        }
    }

    private var terms: String {
        if shop.shelf != .ready { return "Your free word a day carries on either way." }
        return plan == .yearly ? "\(shop.yearlyPrice) charged today, then yearly until you cancel."
            : "\(shop.oncePrice) charged today, once. Nothing renews.\nThis buys a license to use the Plus words, under the Terms below."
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
        if model.path.last != .topics { model.path.append(.topics) }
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

/// Four lights on an arc, from 7 in the morning to 7 at night.
private struct Sky: View {
    let height: CGFloat
    private let lights = [(48.0, "7 AM", "nascent"), (144, "11 AM", "incisive"), (246, "3 PM", "languid"), (342, "7 PM", "halcyon")]

    var body: some View {
        GeometryReader { space in
            let wide = space.size.width / 390, tall = height / 200
            Path { path in
                path.move(to: CGPoint(x: -20 * wide, y: 150 * tall))
                path.addQuadCurve(to: CGPoint(x: 410 * wide, y: 150 * tall), control: CGPoint(x: 195 * wide, y: -50 * tall))
            }
            .stroke(.white.opacity(0.55), lineWidth: 1.5)
            ForEach(lights, id: \.1) { x, time, word in
                let t = (x + 20) / 430, y = ((1 - t) * (1 - t) + t * t) * 150 - 2 * t * (1 - t) * 50
                Circle().fill(.white).frame(width: 18, height: 18)
                    .background { Circle().fill(.white.opacity(0.25)).frame(width: 34, height: 34) }
                    .position(x: x * wide, y: y * tall)
                VStack(spacing: 3) {
                    Text(word).font(.soraFixed(17, .semibold))
                    Text(time).font(.soraFixed(13))
                }
                .fixedSize()
                .position(x: x * wide, y: y * tall + 46)
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A new word at 7 AM, 11 AM, 3 PM and 7 PM")
    }
}

/// For somebody who has Plus: what is on, and how to change it.
struct PlusStatusScreen: View {
    @Environment(AppModel.self) private var model
    @State private var managesPlan = false
    @State private var isBusy = false
    @State private var message: String?

    private var status: PlusStatus { model.purchases.status }
    private var until: String { status.end?.formatted(.dateTime.month(.wide).day().year()) ?? "" }

    private var about: String {
        if status.paysTwice { return "You paid once, so Plus is yours for good. Your yearly plan is still on, though. Cancel it so you don’t pay again." }
        if status.plan == .once { return "You paid once, so Plus is yours for good. Nothing renews." }
        return status.renews ? "Your yearly plan renews on \(until)." : "Your yearly plan is canceled. Plus stays on until \(until)."
    }

    var body: some View {
        Page(title: "Plus") {
            VStack(alignment: .leading, spacing: 20) {
                Heading("Plus is on")
                Text(about).font(.sora(17)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(["New words at 7 AM, 11 AM, 3 PM and 7 PM", "8 topics to pick from", "Every past word, kept"], id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).accessibilityHidden(true)
                            Text(line).font(.sora(17)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(22).frame(maxWidth: .infinity, alignment: .leading).glass()
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            if status.plan == .yearly || status.paysTwice {
                Button(status.paysTwice ? "Cancel the yearly plan" : "Change or cancel") { managesPlan = true }.buttonStyle(PillButton())
            }
            if status.plan == .yearly, !model.purchases.oncePrice.isEmpty {
                Button("Pay \(model.purchases.oncePrice) once instead") { buyOnce() }.buttonStyle(PillButton(kind: .outline)).padding(.top, 8).disabled(isBusy)
                HStack(spacing: 6) {
                    Text("Buys a license to use the Plus words.")
                    Link("Terms", destination: AppInfo.terms).underline()
                }
                .font(.sora(12.5)).frame(minHeight: 36)
            }
        }
        .task { await model.purchases.loadPrices() }
        .manageSubscriptionsSheet(isPresented: $managesPlan)
        .onChange(of: managesPlan) { _, isOpen in if !isOpen { Task { await model.purchases.refresh() } } }
        .message($message)
    }

    private func buyOnce() {
        guard !isBusy else { return }
        isBusy = true
        Task {
            switch await model.purchases.buy(.once) {
            case .bought, .cancelled: break // The text above now says to cancel the yearly plan.
            case .waiting: message = "This is waiting for approval. Keep your yearly plan until it’s approved."
            case .notCharged: message = "Nothing was charged. Your yearly plan carries on."
            case .unconfirmed: message = "Apple couldn’t confirm this purchase yet. Tap Restore purchase in Settings in a minute."
            }
            isBusy = false
        }
    }
}
