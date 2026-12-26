import SwiftUI

struct WelcomeScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(glow: .mood("A")) {
            VStack(alignment: .leading, spacing: 22) {
                Spacer(minLength: 60)
                Heading("A word\nto carry\ntoday", size: 62, weight: .extraLight)
                Text("One new word a day, lit in a color that fits it. In the evening your widget asks if you still know it. Free, no ads, no account.")
                    .font(.sora(17)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 40).frame(maxHeight: 150)
            }
            .padding(.horizontal, 28)
        } bottom: {
            Button("Choose a level") { model.path = [.level] }.buttonStyle(PillButton())
        }
    }
}

struct LevelScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var picked: Level?

    /// One real word from each level.
    static let samples: [Level: String] = [.familiar: "candid", .sharp: "luminous", .rare: "susurrus"]
    private var level: Level { picked ?? model.level }

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 16) {
                Heading("Pick a level for\nyour words", size: 34).padding(.bottom, 10)
                ForEach(Level.allCases) { LevelCard(item: $0, isOn: $0 == level, picked: $picked) }
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Button(model.isSettingUp ? "Show my first word" : "Use this level") {
                model.choose(level: level)
                if model.isSettingUp { model.go(to: .firstWord) } else { dismiss() }
            }
            .buttonStyle(PillButton())
        }
    }
}

private struct LevelCard: View {
    let item: Level, isOn: Bool
    @Binding var picked: Level?
    @Environment(AppModel.self) private var model
    @Environment(\.pageHeight) private var height

    var body: some View {
        let sample = model.words.word(LevelScreen.samples[item]!), isShort = height < 560
        return Button { picked = item } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.sora(20, .bold))
                        Text(item.about).font(.sora(14.5))
                    }
                    Spacer()
                    if isOn {
                        Image(systemName: "checkmark").font(.system(size: 15, weight: .heavy)).foregroundStyle(Color.ink)
                            .frame(width: 32, height: 32).background(.white, in: .circle)
                    } else {
                        Circle().strokeBorder(.white, lineWidth: 2).frame(width: 30, height: 30)
                    }
                }
                Spacer(minLength: isShort ? 4 : 10)
                BigWord(text: sample?.text ?? "", size: isShort ? 32 : 40, weight: .light)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 18).padding(.vertical, isShort ? 12 : 18).frame(maxWidth: .infinity, minHeight: isShort ? 116 : 142, alignment: .leading)
            .background { GlowView(glow: .mood(sample?.mood ?? "")) }
            .clipShape(.rect(cornerRadius: 28))
            .contentShape([.interaction, .accessibility], .rect(cornerRadius: 28))
            .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(isOn ? 1 : 0.28), lineWidth: isOn ? 3 : 1) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name). \(item.about). For example, \(sample?.text ?? "")")
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("level-\(item.rawValue)")
    }
}

struct FirstWordScreen: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let word = model.current.flatMap(model.word) {
            Page(glow: .mood(word.mood), title: "Your first word") {
                WordBody(word: word)
            } bottom: {
                Button("Put it on my iPhone") { model.go(to: .lockGuide) }.buttonStyle(PillButton())
                Button("Not now") { model.finishSetup() }.buttonStyle(QuietButton())
            }
        }
    }
}

/// Apple does not let an app add its own widget, so these show how.
struct GuideScreen: View {
    enum Place { case lock, home }
    let place: Place
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var steps: [LocalizedStringResource] {
        place == .lock
            ? ["Touch and hold your Lock Screen, then tap Customize", "Tap Add Widgets, then \(AppInfo.name)", "Tap the word, then Done"]
            : ["Touch and hold an empty spot, tap Edit, then Add Widget", "Search for \(AppInfo.name)", "Pick a size, then tap Add Widget"]
    }

    var body: some View {
        Page {
            GuideBody(place: place, steps: steps)
        } bottom: {
            Button(model.isSettingUp ? "I’ve added it" : "Done") { next() }.buttonStyle(PillButton())
            if model.isSettingUp {
                Button(place == .lock ? "Skip to Home Screen" : "Not now") { next() }.buttonStyle(QuietButton())
            }
        }
    }

    private func next() {
        if !model.isSettingUp { dismiss() } else if place == .lock { model.go(to: .homeGuide) } else { model.finishSetup() }
    }
}

private struct GuideBody: View {
    let place: GuideScreen.Place, steps: [LocalizedStringResource]
    @Environment(AppModel.self) private var model
    @Environment(\.pageHeight) private var height
    private var scale: CGFloat { height < 500 ? 0.68 : 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 24 * scale) {
            Heading(place == .lock ? "Put it on your\nLock Screen" : "Add it to your\nHome Screen")
            Group { if place == .lock { lockPicture } else { homePicture } }
                .frame(height: 222 * scale).frame(maxWidth: .infinity)
                .clipShape(.rect(cornerRadius: 26))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        NumberDot(number: index + 1)
                        Text(step).font(.sora(17)).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, 28).padding(.vertical, 12)
    }

    private var word: Word? { model.current.flatMap(model.word) }

    private var lockPicture: some View {
        ZStack {
            GlowView(glow: Glow(0x00B8A9, 0x1565FF, 0x7A2BE0, 0x0D2F9A))
            VStack(spacing: 0) {
                Text(Clock.now.formatted(.dateTime.weekday(.wide).month(.wide).day())).font(.system(size: 14, weight: .semibold))
                Text(Moment(day: 0, minute: 581).date(), format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute()).font(.system(size: 62, weight: .semibold)).padding(.bottom, 6)
                if let word {
                    LockFace(word: word).padding(.horizontal, 10).padding(.vertical, 6).frame(width: 188, height: 74)
                        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.white, lineWidth: 3) }
                }
            }
            .scaleEffect(scale)
        }
    }

    private var homePicture: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xFFC2A1), Color(hex: 0xF58FB6), Color(hex: 0x8E9BFF)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 20) {
                if let word {
                    HomeFace(word: word, size: .medium).padding(16)
                        .background { GlowView(glow: .mood(word.mood)) }
                        .frame(height: 142).clipShape(.rect(cornerRadius: 22))
                }
                HStack {
                    ForEach([0x1E7BFF, 0xF2F3F7, 0x3D4150, 0x27B36A] as [UInt32], id: \.self) { color in
                        RoundedRectangle(cornerRadius: 14).fill(Color(hex: color)).frame(width: 56, height: 56)
                        if color != 0x27B36A { Spacer() }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 22)
            .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
            .scaleEffect(scale, anchor: .top)
        }
    }
}
