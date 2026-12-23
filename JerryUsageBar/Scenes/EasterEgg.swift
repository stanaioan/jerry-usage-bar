/// A small secret: five quick clicks on Jerry in the strip play the pump scene, once.
/// This counts the clicks and the pictures, and `PumpScene` draws them.
struct EasterEgg {
    private static let clicksNeeded = 5
    /// The time from the first to the last click, in seconds.
    private static let timeLimit = 3.0
    /// After a click Jerry hops a little, to show that he noticed. One height for each picture.
    private static let hops = [3.0, 6, 3]

    /// The picture of the pump scene to show now. Nil while it is not playing.
    private(set) var scenePicture: Int?
    private var hopPicture: Int?
    private var clicks: [Double] = []

    var isPlaying: Bool { scenePicture != nil }
    var hop: Double { hopPicture.map { Self.hops[$0] } ?? 0 }

    /// A click on Jerry. `time` is in seconds, from a clock that only goes forward.
    mutating func click(at time: Double) {
        guard !isPlaying else { return }
        clicks = clicks.filter { time - $0 <= Self.timeLimit } + [time]
        if clicks.count == Self.clicksNeeded {
            self = EasterEgg(scenePicture: 0)
        } else {
            hopPicture = 0
        }
    }

    /// Goes on by one picture. The scene is over after `length` pictures.
    mutating func nextPicture(of length: Int) {
        hopPicture = hopPicture.map { $0 + 1 }.flatMap { $0 < Self.hops.count ? $0 : nil }
        scenePicture = scenePicture.map { $0 + 1 }.flatMap { $0 < length ? $0 : nil }
    }
}
