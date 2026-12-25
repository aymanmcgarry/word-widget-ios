import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }

    /// The dark plum used for text on white.
    static let ink = Color(hex: 0x3A0A5A)
}

/// The colored light behind a word: a flat base with three soft lights on it.
struct GlowView: View {
    let glow: Glow
    /// A soft shade at the top, so that small text in the top bar stays readable.
    var shaded = false

    var body: some View {
        GeometryReader { space in
            let size = space.size
            ZStack {
                Color(hex: glow.base)
                light(glow.low, x: 0.20, y: 0.78, wide: 0.858, tall: 0.396, in: size)
                light(glow.side, x: 0.95, y: 0.34, wide: 0.704, tall: 0.384, in: size)
                light(glow.top, x: 0.15, y: 0.08, wide: 0.744, tall: 0.434, in: size)
                if shaded {
                    LinearGradient(colors: [.black.opacity(0.30), .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 180)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .turnsAround()
        // The lights are drawn wider than the view. Without this, a tile would catch taps meant for the next one.
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func light(_ hex: UInt32, x: CGFloat, y: CGFloat, wide: CGFloat, tall: CGFloat, in size: CGSize) -> some View {
        EllipticalGradient(colors: [Color(hex: hex), Color(hex: hex).opacity(0)], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
            .frame(width: size.width * wide * 2, height: size.height * tall * 2)
            .position(x: size.width * x, y: size.height * y)
    }
}
