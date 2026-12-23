import SwiftUI

/// Where Jerry was in the last picture.
final class JerrySpot {
    var area = CGRect.null
}

/// What a scene draws on: the strip at one moment in time.
struct SceneStage {
    static let height: CGFloat = 110
    /// Where Jerry's feet and the trees touch the ground.
    static let ground: CGFloat = 98
    /// The size of one of Jerry's pixels.
    static let pixel: CGFloat = 3

    let context: GraphicsContext
    let size: CGSize
    /// Seconds since the scene began. It moves in steps of 1/12.
    let time: Double
    /// How much higher Jerry is than the scene wants, because he noticed a click.
    var hop: CGFloat = 0
    /// Remembers where Jerry is, so that a click can find him.
    var spot: JerrySpot?

    /// Every Jerry goes through here. Takes and returns the top left corner of his frame.
    func placeJerry(at corner: CGPoint) -> CGPoint {
        let place = CGPoint(x: corner.x, y: corner.y - hop)
        spot?.area = CGRect(origin: place, size: CGSize(width: 28 * Self.pixel, height: 28 * Self.pixel))
        return place
    }

    /// Jerry with his feet on the ground. `x` is his middle, `lift` how far he is in the air.
    func jerry(_ frame: PixelGrid, x: CGFloat, lift: CGFloat = 0) {
        let width = CGFloat(frame.columns) * Self.pixel, height = CGFloat(frame.lines.count) * Self.pixel
        let corner = placeJerry(at: CGPoint(x: x - width / 2, y: Self.ground - height - lift))
        var above = context
        // The outline must not cut a hole in the ground.
        above.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: Self.ground)))
        // The same sky as behind him, measured in his own pixels.
        let sky = Landscape.sky(top: -corner.y / Self.pixel, height: Self.height / Self.pixel)
        frame.draw(in: above, at: corner, pixel: Self.pixel, outline: sky)
    }

    /// Goes through the frames again and again, `seconds` each.
    func frame(of frames: [PixelGrid], every seconds: Double) -> PixelGrid {
        // The tiny extra keeps rounding from showing a frame one step too long.
        frames[Int(time / seconds + 0.001) % frames.count]
    }
}
