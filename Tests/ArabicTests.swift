import UIKit
import XCTest
@testable import Duskword

/// Which languages are in this version, and how Arabic counts.
@MainActor
final class ArabicTests: XCTestCase {
    private var arabic: Bundle? { Bundle.main.path(forResource: "ar", ofType: "lproj").flatMap(Bundle.init(path:)) }

    /// Version 1 is English only. The step "arabic" builds the other version and says so.
    func testLanguagesAreInTheRightVersion() {
        let isOther = ProcessInfo.processInfo.environment["ARABIC"] != nil
        XCTAssertEqual(arabic != nil, isOther)
        for file in ["meanings-ar", "meanings-es-MX", "meanings-pt-BR"] {
            XCTAssertEqual(Bundle.main.url(forResource: file, withExtension: "json") != nil, isOther, file)
        }
        XCTAssertEqual(UIFont(name: "ReadexPro-Medium", size: 17) != nil, isOther, "the Arabic letters")
    }

    func testEveryPluralForm() throws {
        guard let arabic else { throw XCTSkip("the English version has no Arabic") }
        let locale = Locale(identifier: "ar_AE")
        func on(_ count: Int) -> String { String(localized: "\(count) on", bundle: arabic, locale: locale) }
        XCTAssertEqual([0, 1, 2, 3, 11, 100].map { on($0).filter { !$0.isNumber }.trimmingCharacters(in: .whitespaces) },
                       ["لا شيء", "موضوع واحد", "موضوعان", "مواضيع", "موضوعًا", "موضوع"])
        XCTAssertTrue(on(3).contains("3"))
        XCTAssertTrue(String(localized: "\(3) on", bundle: arabic, locale: Locale(identifier: "ar_SA")).contains("٣"))
        for count in [0, 1, 2, 3, 11, 100] {
            let plus = String(localized: "\(count) \("الطعام") words come with Plus.", bundle: arabic, locale: locale)
            XCTAssertTrue(plus.contains("الطعام") && plus.contains("كلم"), plus)
            XCTAssertFalse(plus.contains("%"), plus)
            XCTAssertEqual(plus.contains("\(count)"), count > 2, plus)
        }
    }
}
