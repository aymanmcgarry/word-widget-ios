import Foundation

/// The language the app is shown in, which is not always the iPhone's.
enum AppLanguage {
    static let isArabic = Bundle.main.preferredLocalizations.first == "ar"
    /// Letters that must keep their own space: Japanese signs, and Arabic, where they join up.
    static let keepsLetterSpace = isArabic || Bundle.main.preferredLocalizations.first == "ja"
}
