import SwiftUI

/// What the widgets do in the evening, to try at any hour, and the switch that turns it off.
struct EveningScreen: View {
    @Environment(AppModel.self) private var model
    @State private var showsMeaning = false

    /// "8:00 PM", or "20:00" where people count to 24.
    private var time: String { Moment(day: 0, minute: WordTime.eveningMinute).date().formatted(date: .omitted, time: .shortened) }

    var body: some View {
        @Bindable var model = model
        Page(title: "Evening question") {
            VStack(alignment: .leading, spacing: 20) {
                Heading("Do you still\nknow it?")
                Text("From \(time) your widgets hide the meaning and ask if you remember it. At midnight it is back.")
                    .font(.sora(16.5)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                if let word = model.current.flatMap(model.word) {
                    Button { withAnimation(.easeInOut(duration: 0.3)) { showsMeaning.toggle() } } label: {
                        HomeFace(word: word, size: .large, asks: !showsMeaning)
                            .padding(18).frame(height: 300)
                            .background { GlowView(glow: .mood(word.mood)) }
                            .clipShape(.rect(cornerRadius: 26))
                            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.28), lineWidth: 1) }
                            .contentShape(.rect(cornerRadius: 26))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("evening widget")
                    Text(showsMeaning ? "On your iPhone, a tap on the widget opens the word here." : "Try it: tap the widget for the answer.")
                        .font(.sora(14.5)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 12)
        } bottom: {
            Toggle("Ask me in the evening", isOn: $model.asksInTheEvening)
                .font(.sora(16.5)).tint(Color(hex: 0x7A2BE0))
                .padding(.horizontal, 18).frame(minHeight: 58)
                .background(.white.opacity(0.14), in: .rect(cornerRadius: 24))
                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.28), lineWidth: 1) }
        }
    }
}
