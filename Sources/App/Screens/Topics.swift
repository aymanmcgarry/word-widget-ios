import SwiftUI

extension Topic {
    var glow: Glow {
        switch self {
        case .work: .mood("X")
        case .people: Glow(0xD99A1E, 0xD9542E, 0xA0207F, 0x5A0F4A)
        case .feelings: Glow(0xF0609A, 0xC22E9E, 0x6A2BE0, 0x4A1296)
        case .debate: .mood("C")
        case .food: .mood("D")
        case .nature: .mood("F")
        case .arts: .mood("K")
        case .exams: .mood("H")
        case .money: .mood("E")
        case .romance: .mood("L")
        case .weather: .mood("G")
        case .travel: .mood("O")
        case .law: .mood("N")
        case .sea: .mood("I")
        }
    }
}

struct TopicsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var picked: Set<Topic>?

    private var on: Set<Topic> { picked ?? model.topics }
    private var note: LocalizedStringResource {
        if !model.isPlus { return "Tap a topic to see 3 of its words first." }
        return on.isEmpty ? "With no topic picked, the other 3 words come from all of them."
            : "Your level word still comes every morning. The other 3 come from these topics."
    }

    var body: some View {
        Page(title: "Topics") {
            VStack(alignment: .leading, spacing: 20) {
                Heading(model.isPlus ? "Pick your topics" : "Choose what your\nwords are about", size: 31)
                grid(Topic.lasting)
                if !opened.isEmpty || !coming.isEmpty { monthly }
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Text(note).font(.sora(15.5)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 10)
            if model.isPlus {
                Button("Done") { save(); dismiss() }.buttonStyle(PillButton())
            } else {
                Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())
            }
        }
        .onAppear { model.sawNewTopic() }
        .onDisappear(perform: save)
        .onChange(of: phase) { _, new in if new == .background { save() } }
    }

    private var now: Moment { Moment(Clock.now) }
    private var opened: [Topic] { Topic.months.filter { $0.opens <= now }.map(\.topic).reversed() }
    private var coming: [Topic.Opening] { Topic.coming(after: now) }

    /// One new topic a month: what has opened, newest first, and what is on its way.
    private var monthly: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("A new topic every month").font(.sora(20, .bold)).accessibilityAddTraits(.isHeader).padding(.top, 8)
            grid(opened)
            if !coming.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Coming").font(.sora(14.5, .semibold)).padding(.vertical, 12)
                    ForEach(coming, id: \.topic) { item in
                        Rectangle().fill(.white.opacity(0.28)).frame(height: 1)
                        HStack {
                            Text(item.topic.name).font(.sora(17, .semibold))
                            Spacer()
                            Text(item.opens.month).font(.sora(15.5))
                        }
                        .padding(.vertical, 13)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 20).glass(24)
            }
        }
    }

    private func grid(_ topics: [Topic]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
            ForEach(topics) { tile($0) }
        }
    }

    private func save() {
        if let picked, model.isPlus { model.choose(topics: picked) }
        picked = nil
    }

    private func label(_ topic: Topic, isNew: Bool) -> Text {
        switch (isNew, model.isPlus) {
        case (false, true): Text(topic.name)
        case (true, true): Text("\(topic.name), new this month")
        case (false, false): Text("\(topic.name), comes with Plus")
        case (true, false): Text("\(topic.name), new this month, comes with Plus")
        }
    }

    private func tile(_ topic: Topic) -> some View {
        let isOn = model.isPlus && on.contains(topic), isNew = topic == Topic.new(at: now)
        return Button {
            if model.isPlus { picked = on.symmetricDifference([topic]) } else { model.path.append(.topic(topic)) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(topic.name).font(.sora(23, .medium)).tracking(-0.8).lineLimit(1).minimumScaleFactor(0.6)
                if isNew { Text("New this month").font(.sora(13, .semibold)) }
            }
                .padding(.horizontal, 18).frame(maxWidth: .infinity, minHeight: 94, alignment: .leading)
                .background { GlowView(glow: topic.glow) }
                .overlay(alignment: .topTrailing) {
                    if isOn || !model.isPlus {
                        Image(systemName: isOn ? "checkmark" : "lock.fill").font(.system(size: isOn ? 17 : 14, weight: .bold)).padding(14)
                    }
                }
                .clipShape(.rect(cornerRadius: 24))
                .contentShape([.interaction, .accessibility], .rect(cornerRadius: 24))
                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(isOn ? 1 : 0.28), lineWidth: isOn ? 3 : 1) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(topic, isNew: isNew))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

/// Three real words from a topic, before any talk of paying.
struct TopicScreen: View {
    let topic: Topic
    @Environment(AppModel.self) private var model

    var body: some View {
        let words = model.words.topics[topic] ?? []
        Page(glow: topic.glow) {
            VStack(alignment: .leading, spacing: 28) {
                BigWord(text: topic.name, size: 72).padding(.leading, 8).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(words.prefix(3).enumerated()), id: \.element) { index, word in
                        if index > 0 { Rectangle().fill(.white.opacity(0.28)).frame(height: 1) }
                        VStack(alignment: .leading, spacing: 6) {
                            BigWord(text: word.text, size: 32, weight: .light)
                            Text(word.meaning).font(.sora(16)).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 18)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 22).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
                .glass()
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        } bottom: {
            Text("\(words.count) \(topic.inSentence) words come with Plus.").font(.sora(16, .semibold))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 12)
            Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())
        }
    }
}
