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
        // The next monthly topic goes here.
        }
    }
}

struct TopicsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var picked: Set<Topic>?

    private var on: Set<Topic> { picked ?? model.topics }
    var body: some View {
        Page(title: "Topics") {
            VStack(alignment: .leading, spacing: 20) {
                Heading(model.topicsHeading, size: 31)
                grid(Topic.onShow())
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Text(model.topicsNote(picked: on)).font(.sora(15.5)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 10)
            if model.isPlus {
                Button("Done") { save(); dismiss() }.buttonStyle(PillButton())
            } else {
                Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())
            }
        }
        .onAppear { model.sawNewTopic() }
        .onDisappear(perform: save)
        // Already on the way out: somebody can close the app from there before it is in the background.
        .onChange(of: phase) { _, new in if new != .active { save() } }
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

    private func tile(_ topic: Topic) -> some View {
        let isOn = model.isPlus && on.contains(topic), isNew = topic == model.newestTopic
        return Button {
            if model.isPlus { picked = on.symmetricDifference([topic]) } else { model.go(to: .topic(topic)) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(topic.name).font(.sora(23, .medium)).tight(0.8).lineLimit(1).minimumScaleFactor(0.6)
                if isNew { Text("New").font(.sora(13, .semibold)) }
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
        .accessibilityLabel(Text(model.tileLabel(topic)))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

struct TopicScreen: View {
    let topic: Topic
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(glow: topic.glow) {
            VStack(alignment: .leading, spacing: 28) {
                BigWord(text: topic.name, size: 72).padding(.leading, 8).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(model.samples(of: topic).enumerated()), id: \.element) { index, word in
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
            Text(model.promise(of: topic)).font(.sora(16, .semibold))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 12)
            Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())
        }
    }
}
