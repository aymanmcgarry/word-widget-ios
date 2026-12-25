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

    /// Sora has no Arabic letters. Readex Pro has the same open shapes and weights, and comes with the Arabic version only.
    private static func name(_ weight: Sora, english: Bool) -> String {
        AppLanguage.isArabic && !english ? weight.shown.rawValue.replacingOccurrences(of: "Sora", with: "ReadexPro") : weight.shown.rawValue
    }

    /// Grows with the reader's text size.
    static func sora(_ size: CGFloat, _ weight: Sora = .medium, english: Bool = false) -> Font {
        .custom(name(weight, english: english), size: size, relativeTo: size > 28 ? .largeTitle : size > 19 ? .title3 : .body)
    }

    /// Stays the same size. For widgets, which cannot grow.
    static func soraFixed(_ size: CGFloat, _ weight: Sora = .medium, english: Bool = false) -> Font { .custom(name(weight, english: english), fixedSize: size) }
}

/// The language the app is shown in, which is not always the iPhone's.
enum AppLanguage {
    static let isArabic = Bundle.main.preferredLocalizations.first == "ar"
    /// Letters that must keep their own space: Japanese signs, and Arabic, where they join up.
    static let keepsLetterSpace = isArabic || Bundle.main.preferredLocalizations.first == "ja"
}

extension View {
    /// Pulls large letters closer together. Some languages can't have that.
    func tight(_ amount: CGFloat) -> some View { tracking(AppLanguage.keepsLetterSpace ? 0 : -amount) }

    /// English words and sentences read from left to right, on a screen that reads from right to left too.
    func english() -> some View { environment(\.layoutDirection, .leftToRight) }

    /// Drawn light and color. Where people read from right to left it is turned around with the text, so that the text keeps the same colors behind it.
    func turnsAround() -> some View { english().flipsForRightToLeftLayoutDirection(true) }
}

extension Word {
    /// "LOO-min-us · adjective". Sora has no phonetic signs, so /ˈlumɪnəs/ takes the iPhone's own letters.
    func sound(size: CGFloat, fixed: Bool = false) -> some View {
        let isPhonetic = say.hasPrefix("/")
        // Invisible marks keep the slashes around the signs in Arabic.
        return Text("\(AppLanguage.isArabic ? "\u{2066}\(say)\u{2069}" : say) · \(part.name)")
            .font(isPhonetic ? fixed ? .system(size: size + 1, weight: .medium) : .system(.body, weight: .medium) : fixed ? .soraFixed(size, .medium) : .sora(size, .medium))
    }
}

/// A word in large thin letters. Long words shrink to stay on one line.
struct BigWord: View {
    let text: String, size: CGFloat
    var weight: Font.Sora = .extraLight
    var fixed = false
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        // The words are English in every version. The names of the topics are not.
        let isArabic = text.unicodeScalars.contains { (0x600...0x6FF).contains($0.value) }
        Text(text)
            .font(fixed ? .soraFixed(size, weight, english: !isArabic) : .sora(size, weight, english: !isArabic))
            .tracking(isArabic ? 0 : -0.05 * size)
            .environment(\.layoutDirection, isArabic ? direction : .leftToRight)
            .lineLimit(1)
            .minimumScaleFactor(0.3)
    }
}
