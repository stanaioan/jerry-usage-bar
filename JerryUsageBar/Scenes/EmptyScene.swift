import SwiftUI

/// Almost out of fuel: Jerry stops to pant, and a snail overtakes him. That he cannot accept.
/// He drags himself past it with his last strength, his knees give in, and here comes the snail again.
struct EmptyScene: JerryScene {
    /// Everything is counted in pictures, 12 a second, so feet, ground and snail always fit together.
    private static let cycle = 168
    /// When each step begins. Every step takes a little longer than the one before.
    private static let steps = [101, 109, 117, 125, 134, 144, 155]
    /// One step, in Jerry's pixels.
    private static let stride = 8
    /// When a drop of sweat jumps off. All are gone before the cycle ends.
    private static let drops = [12, 23, 34, 45, 56, 69, 82, 112, 128, 147]

    let stillTime = 84.0 / 12

    func draw(on stage: SceneStage) {
        let picture = Int((stage.time * 12).rounded())
        let now = picture % Self.cycle
        let walked = Self.walked(at: now) * Int(SceneStage.pixel)
        let x: CGFloat = 170

        // The snail makes one point per picture. In one cycle Jerry gets exactly as far as the snail does.
        stage.landscape(distance: Double(picture - now + walked))
        // The dark edge around the snail goes behind Jerry, or it would cut a hole into him.
        let snailX = x - 42 + CGFloat(now - walked)
        snail(on: stage, at: now, x: snailX, outline: .color(Theme.background))
        stage.jerry(Self.frame(at: now), x: x + Self.lean(at: now))
        snail(on: stage, at: now, x: snailX)
        sweat(on: stage, at: now, x: x)
    }

    // MARK: Jerry

    private static func frame(at now: Int) -> PixelGrid {
        switch now {
        case ..<2: return EmptyFrames.buckle[0]
        case ..<9: return EmptyFrames.buckle[1]
        case ..<11: return EmptyFrames.buckle[0]
        case ..<60: return EmptyFrames.pant[now / 5 % 2]
        case ..<86: return EmptyFrames.glance[now / 5 % 2]
        case ..<93: return EmptyFrames.surprise
        case ..<97: return EmptyFrames.resolve[0]
        case ..<101: return EmptyFrames.resolve[1]
        default: return walk(at: now)
        }
    }

    /// He walks leaning forward. When his knees give in, he sinks back from there and does not jump.
    private static func lean(at now: Int) -> CGFloat {
        switch now {
        case ..<2: return 2 * SceneStage.pixel
        case ..<4: return SceneStage.pixel
        default: return 0
        }
    }

    /// The front foot reaches out and stays where it lands, then he pulls the rest of himself after it.
    private static func walk(at now: Int) -> PixelGrid {
        let step = steps.lastIndex { $0 <= now } ?? 0, since = now - steps[step]
        // The anger is used up sooner than the way.
        let frames = step < 4 ? EmptyFrames.angryStep : EmptyFrames.tiredStep
        return since < 2 ? frames[since] : frames[2 + pulled(since) / 2]
    }

    /// How far he has pulled himself in a step, in his own pixels.
    private static func pulled(_ since: Int) -> Int { min(stride, max(0, since - 3) * 2) }

    private static func walked(at now: Int) -> Int {
        steps.reduce(0) { $0 + pulled(now - $1) }
    }

    // MARK: Things that are not Jerry

    private func sweat(on stage: SceneStage, at now: Int, x: CGFloat) {
        for (index, start) in Self.drops.enumerated() where (0..<10).contains(now - start) {
            let age = Double(now - start) / 10, side: Double = index % 2 == 0 ? 1 : -1
            let left = (x + side * (28 + age * 20)).rounded(), top = (52 - 34 * age + 60 * age * age).rounded()
            let drop = CGRect(x: left, y: top, width: 3, height: 6)
            stage.context.fill(Path(drop), with: .color(.white.opacity(1 - age * age)))
        }
    }

    /// It crawls a little in front of Jerry, so it passes his feet and not his face.
    private func snail(on stage: SceneStage, at now: Int, x: CGFloat, outline: GraphicsContext.Shading? = nil) {
        let grid = EmptyFrames.snail[now / 6 % 2]
        let corner = CGPoint(x: x - 18, y: 107 - CGFloat(grid.lines.count) * SceneStage.pixel)
        grid.draw(in: stage.context, at: corner, pixel: SceneStage.pixel, outline: outline)
    }
}

extension Scenes {
    static var empty: any JerryScene { EmptyScene() }
}

/// Jerry's poses in this scene, put together from a body and legs, and the snail.
private enum EmptyFrames {
    static let pant = [pose(front(), standing), pose(front(), Array(standing.dropFirst()))]
    /// The same, but he looks at the snail out of the corner of his eye.
    static let glance = [pose(front(eyes: aside), standing), pose(front(eyes: aside), Array(standing.dropFirst()))]
    static let surprise = pose(front(eyes: wide, mouth: small), standing + standing.suffix(1))
    /// He makes himself small before the first step.
    static let resolve = [
        pose(front(eyes: angry, mouth: teeth), standing),
        pose(front(eyes: angry, mouth: teeth), Array(standing.dropFirst())),
    ]
    /// His knees give in.
    static let buckle = [
        pose(front(eyes: shut), ["......DDDD........DDDD......", "......DD............DD......", ".......DDD........DDD......."]),
        pose(front(eyes: shut), [".....DDDDDD......DDDDDD....."]),
    ]
    static let angryStep = step(side(eyes: angry, mouth: ["WKWKWK", "KWKWKW", "GGGGGG"]))
    static let tiredStep = step(side(eyes: aside, mouth: ["GKKKKG", "GKPPKG", "GGKKGG"]))

    // MARK: Parts

    /// Fills up with empty lines, so that he stands on the last of 28.
    private static func pose(_ body: [String], _ legs: [String]) -> PixelGrid {
        let empty = String(repeating: ".", count: 28)
        let air = Array(repeating: empty, count: max(0, 28 - body.count - legs.count))
        return PixelGrid((air + body + legs).joined(separator: "\n"))
    }

    private static let standing = [
        "........DD........DD........",
        "........DD........DD........",
        "........DDD.......DDD.......",
    ]

    /// Two pictures with the front foot in the air. Then it stands, first far in front and at the end
    /// under his body, where he sinks down a little.
    private static func step(_ body: [String]) -> [PixelGrid] {
        [pose(body, legs(reach: 3, rows: 4, isUp: true)), pose(body, legs(reach: 7, rows: 4, isUp: true))]
            + [8, 6, 4, 2].map { pose(body, legs(reach: $0, rows: 4)) }
            + [pose(body, legs(reach: 0, rows: 3))]
    }

    /// The back foot always drags behind. The front one is `reach` pixels ahead of its hip.
    private static func legs(reach: Int, rows: Int, isUp: Bool = false) -> [String] {
        (0..<rows).map { row in
            var line = Array(repeating: Character("."), count: 28)
            func fill(_ x: Int, _ width: Int) {
                for column in x..<min(28, x + width) { line[column] = "D" }
            }
            let last = rows - 1
            fill(9 - row * 6 / last, row == last ? 4 : 3)
            let front = isUp ? row + 1 : row // a lifted leg is one pixel shorter
            if front <= last { fill(16 + reach * front / last, reach > 4 || front == last ? 4 : 3) }
            return String(line)
        }
    }

    private static let tired = ["GGGGGGGGGGGGGGGG", "GGDDDDGGGGDDDDGG", "GGDDDDGGGGDDDDGG", "GGWKKWGGGGWKKWGG", "GGWWGGGGGGWWGG"]
    private static let aside = ["GGGGGGGGGGGGGGGG", "GGDDDDGGGGDDDDGG", "GGDDDDGGGGDDDDGG", "GGWWKKGGGGWWKKGG", "GGWWGGGGGGWWGG"]
    private static let wide = ["GGGWWGGGGGGWWGGG", "GGWWWWGGGGWWWWGG", "GGWWKKGGGGWWKKGG", "GGWWKKGGGGWWKKGG", "GGWWGGGGGGWWGG"]
    private static let angry = ["GGDDGGGGGGGGDDGG", "GGDDDDGGGGDDDDGG", "GGWWDDGGGGDDWWGG", "GGWWKKGGGGWWKKGG", "GGWWGGGGGGWWGG"]
    private static let shut = ["GGGGGGGGGGGGGGGG", "GGWGGGGGGGGGGWGG", "GGGWWGGGGGGWWGGG", "GGWGGGGGGGGGGWGG", "GGGGGGGGGGGGGG"]

    private static let panting = ["KKKK", "KPPK", "GKKG"]
    private static let small = ["GGGG", "GKKG", "GKKG"]
    private static let teeth = ["GGGG", "WKWK", "KWKW"]

    /// Seen from the front, with hanging arms.
    private static func front(eyes: [String] = tired, mouth: [String] = panting) -> [String] {
        [
            "..................OOO.......",
            ".........DDDDD....OOOOO.....",
            "........DDDDDDD..DDDOOO.....",
            "........DD...DD.DDDD........",
            "........DD...DD.DDD.........",
            "........GGGGGGGGGGGG........",
            ".......GGGGGGGGGGGGGG.......",
            "......GGGGGGGGGGGGGGGG......",
            "......\(eyes[0])......",
            "......\(eyes[1])......",
            "......\(eyes[2])......",
            "......\(eyes[3])......",
            ".....DD\(eyes[4])DD.....",
            ".....DDPPGGG\(mouth[0])GGGPPDD.....",
            ".....DDGGGGG\(mouth[1])GGGGGDD.....",
            "....DDDGGGGG\(mouth[2])GGGGGDDD....",
            "....DDGGGGGGGGGGGGGGGGDD....",
            "....DD.GGGGGGGGGGGGGG.DD....",
            "....DD..GGGGGGGGGGGG..DD....",
        ]
    }

    /// Leaning into the walk.
    private static func side(eyes: [String], mouth: [String]) -> [String] {
        [
            ".....................OOO....",
            "............DDDDD....OOOOO..",
            "...........DDDDDDD..DDDOOO..",
            "...........DD...DD.DDDD.....",
            "...........DD...DD.DDD......",
            "..........GGGGGGGGGGGG......",
            ".........GGGGGGGGGGGGGG.....",
            "........GGGGGGGGGGGGGGGG....",
            "........G\(eyes[0].dropLast())....",
            "........G\(eyes[1].dropLast())....",
            ".......GG\(eyes[2].dropLast())....",
            ".......GG\(eyes[3].dropLast(2)).....",
            "......GGGG\(eyes[4].dropLast()).....",
            ".....DGGGGPPGGGGGGGGGGPDD...",
            "....DDGGGGGGG\(mouth[0])GGGGDDDD.",
            "...DDDGGGGGGG\(mouth[1])GGGG..DD.",
            "...DD.GGGGGGG\(mouth[2])GGGG.....",
            "...DD..GGGGGGGGGGGGGG.......",
            "........GGGGGGGGGGGG........",
        ]
    }

    /// Long, short.
    static let snail = [
        PixelGrid("""
            .........A..A
            ..aaaa...A.A.
            .aAAAAa..AAA.
            aAAaaAAa.AKA.
            aAaAaAAaAAAA.
            .aAAaAAaAAA..
            AAAAAAAAAA...
            """),
        PixelGrid("""
            ........A..A.
            ..aaaa..A.A..
            .aAAAAa.AAA..
            aAAaaAAaAKA..
            aAaAaAAaAAA..
            .aAAaAAaAA...
            .AAAAAAAAA...
            """),
    ]
}
