import SwiftUI

extension Font {
    enum Sora: String {
        case extraLight = "Sora-ExtraLight", light = "Sora-Light", medium = "Sora-Medium", semibold = "Sora-SemiBold", bold = "Sora-Bold"

        /// Thicker for people who turned on Bold Text.
        var shown: Sora {
            guard UIAccessibility.isBoldTextEnabled else { return self }
            switch self {
            case .extraLight, .light: return .medium
            case .medium: return .semibold
            case .semibold, .bold: return .bold
            }
        }
    }

    /// Grows with the reader's text size.
    static func sora(_ size: CGFloat, _ weight: Sora = .medium) -> Font {
        .custom(weight.shown.rawValue, size: size, relativeTo: size > 28 ? .largeTitle : size > 19 ? .title3 : .body)
    }

    /// Stays the same size. For widgets, which cannot grow.
    static func soraFixed(_ size: CGFloat, _ weight: Sora = .medium) -> Font { .custom(weight.shown.rawValue, fixedSize: size) }
}

/// A word in large thin letters. Long words shrink to stay on one line.
struct BigWord: View {
    let text: String, size: CGFloat
    var weight: Font.Sora = .extraLight
    var fixed = false

    var body: some View {
        Text(text)
            .font(fixed ? .soraFixed(size, weight) : .sora(size, weight))
            .tracking(-0.05 * size)
            .lineLimit(1)
            .minimumScaleFactor(0.3)
    }
}
