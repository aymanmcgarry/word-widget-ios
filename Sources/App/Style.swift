import SwiftUI

/// The dark-edged glass panel that text sits on.
struct Glass: ViewModifier {
    var radius: CGFloat = 30
    func body(content: Content) -> some View {
        content
            .background(.white.opacity(0.14), in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.white.opacity(0.28), lineWidth: 1) }
    }
}

extension View {
    func glass(_ radius: CGFloat = 30) -> some View { modifier(Glass(radius: radius)) }
}

struct PillButton: ButtonStyle {
    enum Kind { case white, outline, violet, lilac }
    var kind: Kind = .white
    var height: CGFloat = 56
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sora(18, .bold)).multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(kind == .white || kind == .lilac ? Color.ink : .white)
            .background(back, in: .capsule)
            .overlay { if kind == .outline { Capsule().strokeBorder(.white.opacity(0.4), lineWidth: 1) } }
            .contentShape(.capsule)
            .opacity(isEnabled ? 1 : 0.6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }

    private var back: Color {
        switch kind {
        case .white: .white
        case .outline: .white.opacity(0.14)
        case .violet: Color(hex: 0x5B1FD0)
        case .lilac: Color(hex: 0xEADFFF)
        }
    }
}

/// A plain text button with a full-size touch area.
struct QuietButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.sora(16, .semibold)).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    /// On an iPad the app can sit in a window, whose own buttons cover the top corner. Bars make room by themselves, other headers need this.
    @ViewBuilder func clearOfWindowButtons() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) { containerCornerOffset(.leading, sizeToFit: true) } else { self }
        #else
        self
        #endif
    }
}

/// Two buttons in a row, or one above the other when large text needs the room.
struct SideBySide<Buttons: View>: View {
    @ViewBuilder let buttons: Buttons
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        // The buttons share the width equally, so a long word can be cut off although both would fit.
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        layout { buttons }
    }
}

/// Text with line breaks that suit normal sizes. With very large text it breaks where it has to.
struct Lines: View {
    let text: LocalizedStringResource
    @Environment(\.dynamicTypeSize) private var size

    init(_ text: LocalizedStringResource) { self.text = text }

    var body: some View {
        let words = String(localized: text)
        Text(verbatim: size.isAccessibilitySize ? words.replacingOccurrences(of: "\n", with: " ") : words)
    }
}

struct Heading: View {
    let text: LocalizedStringResource
    var size: CGFloat = 32
    var weight: Font.Sora = .light

    init(_ text: LocalizedStringResource, size: CGFloat = 32, weight: Font.Sora = .light) { self.text = text; self.size = size; self.weight = weight }

    var body: some View {
        Lines(text).font(.sora(size, weight)).tight(0.045 * size).lineSpacing(AppLanguage.isArabic ? 0 : -0.04 * size)
            .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
    }
}

/// White number in a circle, then the step.
struct NumberDot: View {
    let number: Int
    var body: some View {
        Text("\(number)").font(.soraFixed(16, .bold)).foregroundStyle(Color.ink)
            .frame(width: 32, height: 32).background(.white, in: .circle)
    }
}

extension EnvironmentValues {
    /// The room between the top bar and the buttons. On the smallest iPhone some pages draw their pictures smaller, so that nothing hides below.
    @Entry var pageHeight: CGFloat = 600
}

/// A screen: colored light behind, content that scrolls only when it has to, buttons held at the bottom.
struct Page<Content: View, Bottom: View>: View {
    var glow: Glow = .night
    var title: LocalizedStringResource?
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { space in
                ScrollView {
                    content
                        .environment(\.pageHeight, space.size.height)
                        .frame(maxWidth: .infinity, minHeight: space.size.height, alignment: .topLeading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            // On a small iPhone the content stops above the buttons, so that no text ends up on top of other text.
            if Bottom.self != EmptyView.self {
                VStack(spacing: 4) { bottom }.padding(.horizontal, 28).padding(.top, 10).padding(.bottom, 12)
            }
        }
        .foregroundStyle(.white)
        .background { GlowView(glow: glow, shaded: true).ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let title {
                ToolbarItem(placement: .principal) { Text(title).font(.sora(18, .semibold)).accessibilityAddTraits(.isHeader) }
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

extension Page where Bottom == EmptyView {
    init(glow: Glow = .night, title: LocalizedStringResource? = nil, @ViewBuilder content: () -> Content) {
        self.init(glow: glow, title: title, content: content, bottom: { EmptyView() })
    }
}

/// "LOO-min-us · adjective" with the speaker in front.
struct SayRow: View {
    let word: Word
    var body: some View {
        HStack(spacing: 10) {
            Button { Speaker.shared.say(word.text) } label: {
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44).background(.white.opacity(0.2), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hear \(word.text)")
            word.sound(size: 17).minimumScaleFactor(0.8)
                .accessibilityLabel(word.part.name)
        }
    }
}

/// Keep the word, or send it to somebody.
struct KeepRow: View {
    let word: Word
    @Environment(AppModel.self) private var model

    var body: some View {
        let isKept = model.isFavorite(word)
        HStack(spacing: 10) {
            Button { model.toggleFavorite(word) } label: { circle(isKept ? "heart.fill" : "heart") }
                .accessibilityLabel(isKept ? "Remove \(word.text) from favorites" : "Add \(word.text) to favorites")
                .sensoryFeedback(.selection, trigger: isKept)
            ShareLink(item: "\(word.text): \(word.meaning)\n\(word.example)") { circle("square.and.arrow.up") }
                .accessibilityLabel("Share \(word.text)")
        }
        .buttonStyle(.plain)
    }

    private func circle(_ picture: String) -> some View {
        Image(systemName: picture).font(.system(size: 17, weight: .semibold))
            .frame(width: 44, height: 44).background(.white.opacity(0.2), in: .circle)
    }
}

/// The big word, how to say it, and what it means.
struct WordBody: View {
    let word: Word
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 24)
            BigWord(text: word.text, size: 74).padding(.leading, 8).accessibilityAddTraits(.isHeader)
            SayRow(word: word).padding(.leading, 8).padding(.top, 14)
            VStack(alignment: .leading, spacing: 12) {
                Text(word.meaning).font(.sora(24, .semibold)).tight(0.4).lineLimit(1)
                Text(word.example).font(.sora(16.5, .medium, english: true)).lineSpacing(4).english()
                KeepRow(word: word).padding(.top, 6)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .glass()
            .padding(.top, 64)
            Spacer(minLength: 16).frame(maxHeight: 90)
        }
        .padding(.horizontal, 20)
        .textSelection(.enabled)
    }
}

extension Moment {
    /// "Friday, December 25"
    var longDay: String { date().formatted(.dateTime.weekday(.wide).month(.wide).day()) }
}

extension View {
    func message(_ text: Binding<LocalizedStringResource?>) -> some View {
        alert(Text(text.wrappedValue ?? ""), isPresented: Binding(get: { text.wrappedValue != nil }, set: { if !$0 { text.wrappedValue = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}
