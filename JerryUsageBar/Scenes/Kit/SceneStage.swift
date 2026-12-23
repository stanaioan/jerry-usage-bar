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

    var context: GraphicsContext
    let size: CGSize
    /// Seconds since the scene began. It moves in steps of 1/12.
    var time: Double
    /// Jerry wears his Santa hat, and it snows in every `landscape`.
    var isHoliday = false
    /// How much higher Jerry is than the scene wants, because he noticed a click.
    var hop: CGFloat = 0
    /// Remembers where Jerry is, so that a click can find him.
    var spot: JerrySpot?

    /// Jerry with his feet on the ground. `x` is his middle, `lift` how far he is in the air.
    func jerry(_ frame: PixelGrid, x: CGFloat, lift: CGFloat = 0) {
        let width = CGFloat(frame.columns) * Self.pixel, height = CGFloat(frame.lines.count) * Self.pixel
        var above = self
        // The outline must not cut a hole in the ground.
        above.context.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: Self.ground)))
        above.jerry(frame, at: CGPoint(x: x - width / 2, y: Self.ground - height - lift))
    }

    /// Every Jerry goes through here. `corner` is the top left corner of his frame.
    func jerry(_ frame: PixelGrid, at corner: CGPoint) {
        let place = CGPoint(x: corner.x.rounded(), y: (corner.y - hop).rounded())
        spot?.area = CGRect(origin: place, size: CGSize(width: 28 * Self.pixel, height: 28 * Self.pixel))
        guard isHoliday, let hat = frame.hat else { return draw(frame, at: place, hasEdge: true) }
        let top = CGPoint(x: place.x + CGFloat(hat.column) * Self.pixel, y: place.y + CGFloat(hat.row) * Self.pixel)
        // The dark edge of the hat goes behind Jerry, or it would cut into his cap.
        draw(hat.picture, at: top, hasEdge: true)
        draw(frame, at: place, hasEdge: true)
        draw(hat.picture, at: top, hasEdge: false)
    }

    /// The edge has the same sky as behind him, measured in his own pixels.
    private func draw(_ picture: PixelGrid, at corner: CGPoint, hasEdge: Bool) {
        let sky = Landscape.sky(top: -corner.y / Self.pixel, height: Self.height / Self.pixel)
        picture.draw(in: context, at: corner, pixel: Self.pixel, outline: hasEdge ? sky : nil)
    }

    /// Goes through the frames again and again, `seconds` each.
    func frame(of frames: [PixelGrid], every seconds: Double) -> PixelGrid {
        // The tiny extra keeps rounding from showing a frame one step too long.
        frames[Int(time / seconds + 0.001) % frames.count]
    }
}
