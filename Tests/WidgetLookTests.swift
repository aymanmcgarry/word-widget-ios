import SwiftUI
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
}
