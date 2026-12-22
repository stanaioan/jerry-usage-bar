import SwiftUI

/// The popover's background: black with small white pixel stars.
/// The stars are always in the same place and do not move.
struct StarrySky: View {
    private struct Star {
        let x, y, pixel, brightness: Double
        let isSparkle: Bool
    }

    /// Made once, for an area larger than the popover ever gets.
    private static let stars: [Star] = {
        var random = SeededRandom(state: 7)
        return (0..<130).map { index in
            // Every star sits on a 2 pt grid, which gives the pixel look.
            Star(
                x: Double(Int.random(in: 0..<200, using: &random) * 2),
                y: Double(Int.random(in: 0..<120, using: &random) * 2),
                pixel: Double.random(in: 0..<1, using: &random) < 0.3 ? 2 : 1,
                brightness: Double.random(in: 0.35...0.95, using: &random),
                isSparkle: index % 16 == 0)
        }
    }()

    var body: some View {
        Canvas { context, _ in
            for star in Self.stars {
                let dot = CGRect(x: star.x, y: star.y, width: star.pixel, height: star.pixel)
                context.fill(Path(dot), with: .color(.white.opacity(star.brightness)))

                // A few bigger ones: a plus sign made of five pixels.
                if star.isSparkle {
                    for (dx, dy) in [(-1.0, 0.0), (1, 0), (0, -1), (0, 1)] {
                        let arm = dot.offsetBy(dx: dx * star.pixel, dy: dy * star.pixel)
                        context.fill(Path(arm), with: .color(.white.opacity(star.brightness * 0.6)))
                    }
                }
            }
        }
        .background(Theme.background)
        .accessibilityHidden(true) // decoration only
    }
}

extension View {
    /// Hides the stars right behind a text, so it stays easy to read.
    func clearOfStars() -> some View {
        background(Theme.background.padding(-3))
    }
}

/// Gives the same "random" numbers every time, so the sky and the landscape never change.
struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
