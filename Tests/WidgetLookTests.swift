import SwiftUI
import WidgetKit
import XCTest
@testable import Duskword

/// With a clear or tinted Home Screen, iOS paints everything inside a widget in one color, so a painted
/// background would turn into a blank square. The glow is the widget's container background, which iOS
/// takes away by itself. The faces must therefore stay see-through.
@MainActor
final class WidgetLookTests: XCTestCase {
    func testFacesPaintNoBackground() throws {
        let word = try XCTUnwrap(WordList.bundled.word("luminous"))
        for (name, face) in [("small", AnyView(HomeFace(word: word, size: .small))), ("medium", AnyView(HomeFace(word: word, size: .medium))),
                             ("large", AnyView(HomeFace(word: word, size: .large))), ("lock", AnyView(LockFace(word: word))),
                             ("small, evening", AnyView(HomeFace(word: word, size: .small, asks: true))), ("large, evening", AnyView(HomeFace(word: word, size: .large, asks: true))),
                             ("lock, evening", AnyView(LockFace(word: word, asks: true)))] {
            let image = try XCTUnwrap(ImageRenderer(content: face.frame(width: 320, height: 160)).cgImage)
            var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
            let context = try XCTUnwrap(CGContext(data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            let painted = stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] > 0 }.count
            XCTAssertGreaterThan(painted, 0, "\(name): the letters are there")
            XCTAssertLessThan(painted, pixels.count / 4 / 2, "\(name): most of the face is see-through")
        }
    }

    /// What the widget hands to the iPhone: two weeks of words with every evening question, and a new look within a day.
    func testTheWidgetHasTwoWeeksReady() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "widget"))
        defaults.removePersistentDomain(forName: "widget")
        let store = DiaryStore(defaults: defaults), now = Moment(day: 9538, minute: 9 * 60).date()
        let before = await WordProvider.timeline(at: now, in: store, plus: PlusStatus())
        XCTAssertEqual(before.entries, [WordTime(date: now, word: nil)], "no level yet")

        var diary = Diary(level: .sharp)
        diary.catchUp(to: now, words: .bundled)
        store.save(diary)
        let free = await WordProvider.timeline(at: now, in: store, plus: PlusStatus())
        XCTAssertEqual(free.policy, .after(now.addingTimeInterval(20 * 3600)))
        XCTAssertEqual(free.entries.first?.date, now)
        XCTAssertEqual(free.entries.first?.word?.text, "luminous")
        XCTAssertEqual(free.entries.filter(\.asks).map(\.date), (0..<14).map { Moment(day: 9538 + $0, minute: 20 * 60).date() })
        XCTAssertEqual(Set(free.entries.compactMap(\.word?.text)).count, 15, "today and 14 days")

        let plus = await WordProvider.timeline(at: now, in: store, plus: PlusStatus(plan: .monthly, start: now, end: now.addingTimeInterval(30 * 86_400), renews: true))
        XCTAssertGreaterThan(Set(plus.entries.compactMap(\.word?.text)).count, 50, "four a day")

        let shown = await WordProvider.snapshot(at: Moment(day: 9538, minute: 21 * 60).date(), isPreview: false, in: store, plus: PlusStatus())
        XCTAssertEqual(shown.word?.text, "luminous")
        XCTAssertTrue(shown.asks)
        let offered = await WordProvider.snapshot(at: Moment(day: 9538, minute: 21 * 60).date(), isPreview: true, in: store, plus: PlusStatus())
        XCTAssertFalse(offered.asks)
    }

    func testEverySizeGetsItsOwnFace() throws {
        let word = try XCTUnwrap(WordList.bundled.word("luminous"))
        XCTAssertEqual([.systemSmall, .systemMedium, .systemLarge].map(WordWidgetView.size), [.small, .medium, .large])
        XCTAssertEqual(String(localized: WordWidgetView.line(word, asks: false)), "luminous: \(word.meaning)")
        XCTAssertEqual(String(localized: WordWidgetView.line(word, asks: true)), "luminous: what does it mean?")
    }
}
