import SwiftUI
import WidgetKit

/// The Home Screen widget at each size. The app's guides draw these too, so they always match.
struct HomeFace: View {
    enum Size { case small, medium, large }
    let word: Word, size: Size
    /// The evening question: the sentence stays as a hint, the meaning goes.
    var asks = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            BigWord(text: word.text, size: size == .small ? 29 : size == .medium ? 46 : 56, weight: size == .large ? .extraLight : .light, fixed: true)
                .widgetAccentable()
            if size == .large {
                word.sound(size: 14, fixed: true).lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.top, 6)
            }
            Group { if asks { Text("What does it mean?") } else { Text(word.meaning) } }
                .font(.soraFixed(size == .large ? 20 : size == .medium ? 15 : 14, size == .large || asks ? .semibold : .medium))
                .lineLimit(asks ? 1 : size == .small ? 4 : 2).minimumScaleFactor(0.75)
                .padding(.top, size == .large ? 22 : 5)
            if size == .large || asks {
                Text(word.example)
                    .font(.soraFixed(size == .small ? 13 : 15, .medium, english: true)).lineLimit(size == .small ? 3 : 2).minimumScaleFactor(0.75).english()
                    .padding(.top, size == .large ? 8 : 3)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .accessibilityElement(children: .combine)
    }
}

/// The Lock Screen widget. The iPhone picks the one color it is drawn in.
struct LockFace: View {
    let word: Word
    var asks = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(word.text).font(.system(size: 19, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6).english().widgetAccentable()
            Group { if asks { Text("What does it mean?") } else { Text(word.meaning) } }
                .font(.system(size: 14, weight: .medium)).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
