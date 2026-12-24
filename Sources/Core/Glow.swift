import Foundation

/// The four colors of light behind a word. White text has to be readable on all of them:
/// `python3 scripts/check_glows.py` measures it, so run that after changing a color.
struct Glow: Equatable, Sendable {
    /// 0xRRGGBB. `top` is top left, `side` is on the right, `low` is bottom left, `base` fills the rest.
    let top: UInt32, side: UInt32, low: UInt32, base: UInt32

    init(_ top: UInt32, _ side: UInt32, _ low: UInt32, _ base: UInt32) {
        self.top = top; self.side = side; self.low = low; self.base = base
    }

    /// Settings, guides and other quiet screens.
    static let night = Glow(0x7A2394, 0xB0286F, 0x3A1FB8, 0x1D0B4F)

    /// Each word in words.json names one of these moods by letter.
    static let moods: [String: Glow] = [
        "A": Glow(0xF2662B, 0xE0218A, 0x5B2BFF, 0x4A1296), // warm light, joy
        "B": Glow(0xE8356C, 0xE0561F, 0xB01F86, 0x7A1466), // energy, cheer
        "C": Glow(0xFF4438, 0xC4123F, 0x5A0A5A, 0x3A0630), // anger, conflict
        "D": Glow(0xD0740F, 0xE0402A, 0x9E1F5A, 0x5A0F3A), // heat, food, spice
        "E": Glow(0xC4860A, 0xC05A14, 0x9A2A5E, 0x4A1038), // wealth, praise
        "F": Glow(0x599B24, 0x008F70, 0x0B5C8A, 0x04263A), // growth, plants
        "G": Glow(0x3FA35B, 0x00806B, 0x0B5C8A, 0x04263A), // calm water, whispers
        "H": Glow(0x2F86EE, 0x2456F0, 0x6A35E0, 0x122487), // high, clear, open
        "I": Glow(0x0F9DBD, 0x0A5BD0, 0x123A9E, 0x071C5A), // depth, seriousness
        "J": Glow(0x5B3FE0, 0x3A2AA8, 0x7A1F9E, 0x140A45), // night, mystery
        "K": Glow(0xA44FE6, 0xD94A8E, 0x4B2BFF, 0x3A1896), // dreams, things that fade
        "L": Glow(0xF0368C, 0xC81E5A, 0x8A1FB0, 0x5A0A5A), // love, desire
        "M": Glow(0x8A3A9E, 0x5A2A78, 0x40309C, 0x240F48), // sorrow, gloom
        "N": Glow(0x5A78B8, 0x3E5A9A, 0x4A4690, 0x1A2450), // plain, formal, cold
        "O": Glow(0xA87F0C, 0x1E8C5A, 0x0B6684, 0x053243), // earth, wandering
        "P": Glow(0xE8608A, 0xB84A9A, 0x7242C0, 0x4A1F6E), // tenderness
        "Q": Glow(0x0099BC, 0x1F6FE8, 0x4B3BE0, 0x0A2A78), // quickness, thought
        "R": Glow(0xD0502A, 0x9A2430, 0x6A1A48, 0x3A0C20), // stubbornness, harshness
        "S": Glow(0x8A980A, 0x2E9A4A, 0x0A6A70, 0x0A3030), // sharpness, spring
        "T": Glow(0x0FA08A, 0x6A3AD0, 0x2A3AB0, 0x1A1058), // strange, tricky
        "U": Glow(0x3A4AF0, 0xC0249A, 0x5A1FD0, 0x1E0F78), // boldness, power
        "V": Glow(0xD0702A, 0x0E8480, 0x1A4A8A, 0x12283A), // craft
        "W": Glow(0xBE801A, 0xA01F4A, 0x6A1450, 0x3A0A2A), // grandeur, show
        "X": Glow(0xDC6A24, 0xD6336C, 0x3B1BD6, 0x2A0B6B), // new ideas, links
    ]

    static func mood(_ letter: String) -> Glow { moods[letter] ?? night }
}
