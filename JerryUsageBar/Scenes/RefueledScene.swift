import SwiftUI

/// The tank is full again: a dance party. Jerry leads, and the pine trees are his backup dancers.
/// Then the music stops and everybody freezes, only the smallest tree jumps too late. Jerry turns
/// to look at it, and winks.
struct RefueledScene: JerryScene {
    /// The wink.
    let stillTime = 12.75

    /// The usual pine trees in `Landscape.layers`, which go from far to near: stars, two rows of
    /// mountains, pines, ground. They stay away, because today they are on the dance floor.
    /// If that order ever changes, only the background looks different.
    private let pineLayer = 3

    /// Where the big trees stand, and which part of the wave is theirs.
    private let bigTrees: [(x: CGFloat, size: TreeSize, wave: Int)] = [(62, .big, 0), (115, .medium, 1), (338, .big, 3)]
    private let smallTree: CGFloat = 286

    func draw(on stage: SceneStage) {
        let now = Beat(time: stage.time)
        background(on: stage, now: now)
        for tree in bigTrees {
            draw(Dance.tree(at: now, wave: tree.wave), x: tree.x, size: tree.size, on: stage)
        }
        draw(Dance.smallTree(at: now), x: smallTree, size: .small, on: stage)
        let jerry = Dance.jerry(at: now)
        stage.jerry(jerry.frame, x: 200 + jerry.x, lift: jerry.lift)
    }

    private func draw(_ step: TreeStep, x: CGFloat, size: TreeSize, on stage: SceneStage) {
        guard let picture = Props.trees[size]?[step.pose] else { return }
        stage.prop(picture, x: x, y: -step.lift)
    }

    private func background(on stage: SceneStage, now: Beat) {
        stage.context.fill(Path(CGRect(origin: .zero, size: stage.size)), with: Landscape.sky())
        for (index, layer) in Landscape.layers.enumerated() where index != pineLayer { stage.prop(layer, x: 0) }

        // Far enough to the left that Jerry's cap never covers the sign when he dances over.
        stage.prop(Props.resetSign, x: 20, y: 12)
        // When the music stops, the ball stops too.
        stage.prop(Props.ball[min(now.beat, Beat.freeze - 1) % 4], x: 256, y: 8)
        // The speakers take turns, so each one moves only once a second.
        for (side, x) in [CGFloat(3), 364].enumerated() {
            let isLoud = !now.isFrozen && now.beat % 2 == side && now.part < 3
            stage.prop(isLoud ? Props.loudSpeaker : Props.speaker, x: x, y: 56)
        }
    }
}

extension Scenes {
    static var refueled: any JerryScene { RefueledScene() }
}

// MARK: - The beat

/// Two beats a second. Everything counts in whole pictures, so nothing drifts, not even after days.
private struct Beat {
    /// Pictures in one beat.
    static let ticks = 6
    /// Beats in one round. From `freeze` on there is no music.
    static let round = 27, freeze = 20

    /// Pictures since the round began.
    let tick: Int

    init(time: Double) { self.init(tick: Int((time * 12).rounded())) }

    init(tick: Int) {
        let loop = Self.round * Self.ticks
        self.tick = (tick % loop + loop) % loop
    }

    var beat: Int { tick / Self.ticks }
    /// The picture within the beat, 0 to 5.
    var part: Int { tick % Self.ticks }
    var isFrozen: Bool { beat >= Self.freeze }
}

// MARK: - The routine

private struct TreeStep {
    var pose: TreePose
    var lift: CGFloat = 0
}

private enum TreePose: CaseIterable { case rest, left, right, up }
private enum TreeSize: CaseIterable { case small, medium, big }

/// Who does what on which beat.
private enum Dance {
    /// How high a hop is in each picture of a beat. It starts and ends on the ground.
    private static let hop: [CGFloat] = [0, 6, 9, 9, 6, 0]
    private static let bigJump: [CGFloat] = [-6, 6, 13, 16, 12, 5]

    static func jerry(at now: Beat) -> (frame: PixelGrid, x: CGFloat, lift: CGFloat) {
        // He gives in a little on every beat.
        let dip: CGFloat = now.part < 2 ? -3 : 0
        let isEven = now.beat % 2 == 0

        switch now.beat {
        case 6..<12:
            return moonwalk(at: now)
        case 0..<16 where now.part == 0:
            // Through the middle, so he swings from side to side instead of jumping.
            return (JerryFrames.dance[1], 0, dip)
        case 0..<6:
            return (JerryFrames.dance[isEven ? 0 : 2], isEven ? -6 : 6, dip)
        case 12..<16:
            return (isEven ? Moves.pointUp : Moves.pointDown, 0, dip)
        case 16..<19:
            let tick = (now.beat - 16) * Beat.ticks + now.part
            // Down to gain speed, then twice around.
            return tick < 2 ? (JerryFrames.dance[1], 0, -6) : (Moves.spin[(tick - 2) / 2 % 4], 0, 0)
        case 19:
            return (JerryFrames.dance[now.part == 0 ? 1 : 3], 0, bigJump[now.part])
        default:
            return (freeze(at: now), 0, now.beat == Beat.freeze ? dip : 0)
        }
    }

    /// Three beats backwards to the left, then turned around and back again.
    private static func moonwalk(at now: Beat) -> (frame: PixelGrid, x: CGFloat, lift: CGFloat) {
        let tick = (now.beat - 6) * Beat.ticks + now.part
        let isGoingLeft = tick < 18
        let frames = isGoingLeft ? Moves.moonwalkLeft : Moves.moonwalkRight
        return (frames[tick / 3 % frames.count], -2 * CGFloat(isGoingLeft ? tick : 36 - tick), 0)
    }

    private static func freeze(at now: Beat) -> PixelGrid {
        switch now.tick - Beat.freeze * Beat.ticks {
        case ..<9: Moves.freeze
        case ..<27: Moves.freezeLook // from the top of the late jump on
        case ..<30: Moves.freeze
        default: Moves.freezeWink
        }
    }

    static func tree(at now: Beat, wave: Int) -> TreeStep {
        let isEven = now.beat % 2 == 0
        switch now.beat {
        case 6..<12:
            // A wave goes through the row while Jerry glides past.
            return now.beat % 4 == wave ? TreeStep(pose: .up, lift: hop[now.part]) : TreeStep(pose: .rest)
        case 0..<19 where now.part == 0:
            return TreeStep(pose: .rest) // on the way to the other side
        case 12..<16:
            return TreeStep(pose: isEven ? .right : .left)
        case 19:
            return TreeStep(pose: .up, lift: max(0, bigJump[now.part]))
        case Beat.freeze...:
            return TreeStep(pose: .right)
        default:
            return TreeStep(pose: isEven ? .left : .right)
        }
    }

    static func smallTree(at now: Beat) -> TreeStep {
        switch now.beat {
        case 0..<19: tree(at: Beat(tick: now.tick - 3), wave: 2) // half a beat late
        case 21: TreeStep(pose: .up, lift: max(0, bigJump[now.part])) // the big jump, two beats late
        case 22: TreeStep(pose: .up) // still proud
        case 24...: TreeStep(pose: .right)
        default: TreeStep(pose: .rest)
        }
    }
}

// MARK: - Props

private enum Props {
    /// The dancers by size and pose, worked out once.
    static let trees: [TreeSize: [TreePose: DotLayer]] = {
        var trees: [TreeSize: [TreePose: DotLayer]] = [:]
        for size in TreeSize.allCases {
            for pose in TreePose.allCases { trees[size, default: [:]][pose] = tree(size, pose: pose) }
        }
        return trees
    }()

    /// The number of dots in each row, from the top down to the trunk. Always odd, so the dots
    /// line up. Every tier starts narrow again.
    private static func rows(of size: TreeSize) -> [Int] {
        switch size {
        case .small: [1, 3, 3, 5, 3, 5, 7, 1, 1]
        case .medium: [1, 3, 3, 5, 3, 5, 7, 5, 7, 9, 3, 3]
        case .big: [1, 3, 5, 3, 5, 7, 5, 7, 9, 5, 7, 9, 3, 3]
        }
    }

    /// A pine that can raise two short branches like arms. It bends in steps of whole dots, so its shape stays clean.
    private static func tree(_ size: TreeSize, pose: TreePose) -> DotLayer {
        var layer = DotLayer(width: 0, speed: 0)
        let rows = rows(of: size), ground = Int(SceneStage.ground)
        let lean = pose == .left ? -1 : pose == .right ? 1 : 0

        /// `column` 0 is the middle, `height` 1 the row on the ground.
        func add(column: Int, height: Int, brightness: Double) {
            let x = (column + lean * (height * 5 / 2 / rows.count)) * 3 - 1, y = ground - height * 3
            layer.addCover(CGRect(x: x - 2, y: y - 2, width: 6, height: 5))
            layer.addDot(x: x, y: y, size: 2, brightness: brightness)
        }

        for (index, count) in rows.enumerated() {
            let isTrunk = index >= rows.count - 2
            for column in -(count / 2)...(count / 2) {
                // Lit from the left, like the mountains.
                add(column: column, height: rows.count - index, brightness: isTrunk ? 0.3 : column <= 0 ? 0.6 : 0.4)
            }
        }
        // Only raised arms are drawn. Hanging ones would spoil the shape of the pine.
        let shoulder = rows.count / 2, edge = rows[rows.count - shoulder] / 2
        for side in [-1, 1] where pose == .up || side == lean {
            for step in 1...3 {
                for row in [step, step + 1] { add(column: side * (edge + step), height: shoulder + row, brightness: 0.6) }
            }
        }
        return layer
    }

    /// The sign of the club, with a drop of fuel. It says what happened to the limit.
    static let resetSign = picture("""
        ...5.....555..5555..555.5555.55555..5
        ...5.....5..5.5....5....5......5....5
        ..555....5..5.5....5....5......5....5
        .55555...555..555...55..555....5....5
        .55555...5.5..5.......5.5......5....5
        .55555...5..5.5.......5.5......5.....
        ..555....5..5.5555.555..5555...5....5
        """)

    /// The disco ball on its string, in four steps of turning.
    static let ball = (0..<4).map { turn in
        var layer = DotLayer(width: 0, speed: 0)
        for y in stride(from: -8, to: 0, by: 3) { layer.addDot(x: 12, y: y, size: 2, brightness: 0.4) }
        for row in 0..<9 {
            for column in 0..<9 where (row - 4) * (row - 4) + (column - 4) * (column - 4) <= 18 {
                let isShiny = (column + row / 2 * 3 + 4 - turn) % 4 == 0
                layer.addCover(CGRect(x: column * 3 - 1, y: row * 3 - 1, width: 4, height: 4))
                layer.addDot(x: column * 3, y: row * 3, size: 2, brightness: isShiny ? 1 : 0.4)
            }
        }
        return layer
    }

    static let speaker = picture("""
        44444444444
        4.........4
        4...444...4
        4...454...4
        4...444...4
        4.........4
        4..44444..4
        4.4.....4.4
        4.4..5..4.4
        4.4.555.4.4
        4.4..5..4.4
        4.4.....4.4
        4..44444..4
        44444444444
        """)

    static let loudSpeaker = picture("""
        44444444444
        4..44444..4
        4..4...4..4
        4..4.6.4..4
        4..4...4..4
        4..44444..4
        4.4444444.4
        444.....444
        44..666..44
        44.66666.44
        44..666..44
        444.....444
        4.4444444.4
        44444444444
        """)

    /// One letter is one dot, and the number is its brightness.
    private static func picture(_ text: String) -> DotLayer {
        var layer = DotLayer(width: 0, speed: 0)
        for (y, line) in text.split(separator: "\n").enumerated() {
            layer.addCover(CGRect(x: 0, y: y * 3, width: line.count * 3, height: 3))
            for (x, letter) in line.enumerated() {
                guard let brightness = letter.wholeNumberValue else { continue }
                layer.addDot(x: x * 3, y: y * 3, size: 2, brightness: Double(brightness) / 10)
            }
        }
        return layer
    }
}

private extension SceneStage {
    /// Dots that stand still or move as one piece.
    func prop(_ layer: DotLayer, x: CGFloat, y: CGFloat = 0) {
        var part = context
        part.translateBy(x: x, y: y)
        part.fill(layer.cover, with: Landscape.sky(top: -y))
        for (step, path) in layer.dots { part.fill(path, with: .color(.white.opacity(Double(step) / 10))) }
    }
}

// MARK: - Jerry's moves

private enum Moves {
    /// The signature move: one arm to the stars, the other hand on the hip.
    static let pointUp = PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ..................OOO.......
        .........DDDDD....OOOOO...DD
        ........DDDDDDD..DDDOOO...DD
        ........DD...DD.DDDD.....DDD
        ........DD...DD.DDD......DD.
        ........GGGGGGGGGGGG....DDD.
        .......GGGGGGGGGGGGGG...DD..
        ......GGGGGGGGGGGGGGGG.DDD..
        ......GGGGGGGGGGGGGGGG.DD...
        ......GGGWWGGGGGGWWGGGDDD...
        ......GGWGGWGGGGWGGWGGDD....
        ....DDGGWGGWGGGGWGGWGGD.....
        ...DDDGGGGGGGGGGGGGGGG......
        ..DDD.GPPGGGGGGGGGGPPG......
        ..DD..GGGGGWWWWWWGGGGG......
        ..DDD.GGGGGWWWWWWGGGGG......
        ...DDDGGGGGGWWWWGGGGGG......
        ....DD.GGGGGGGGGGGGGG.......
        ........GGGGGGGGGGGG........
        .........DD......DDD........
        .........DD.......DDD.......
        .........DD........DD.......
        .........DDD.......DDD......
        """)

    static let pointDown = PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ................OOO.........
        .......DDDDD....OOOOO.......
        ......DDDDDDD..DDDOOO.......
        ......DD...DD.DDDD..........
        ......DD...DD.DDD...........
        ......GGGGGGGGGGGG..........
        .....GGGGGGGGGGGGGG.........
        ....GGGGGGGGGGGGGGGG........
        ....GGGGGGGGGGGGGGGG........
        ....GGGWWGGGGGGWWGGG........
        ....GGWGGWGGGGWGGWGGDD......
        ...DGGWGGWGGGGWGGWGGDDD.....
        ..DDGGGGGGGGGGGGGGGG.DDD....
        ..DDGPPGGGGGGGGGGPPG..DD....
        .DDDGGGGGWWWWWWGGGGG.DDD....
        .DD.GGGGGWWWWWWGGGGGDDD.....
        DDD.GGGGGGWWWWGGGGGGDD......
        DD...GGGGGGGGGGGGGG.........
        ......GGGGGGGGGGGG..........
        .......DDD.......DD.........
        ......DDD........DD.........
        ......DDDD.......DDD........
        """)

    static let freeze = face(on: pointUp, """
        GGGWWGGGGGGWWGGG
        GGWWWWGGGGWWWWGG
        GGWKKWGGGGWKKWGG
        GGWKKWGGGGWKKWGG
        GGGWWGGGGGGWWGGG
        """)

    /// Only his face turns, to the small tree.
    static let freezeLook = face(on: pointUp, """
        GGGGGGWWGGGGWWGG
        GGGGGWWWWGGWWWWG
        GGGGGWWKKGGWWKKG
        GGGGGWWKKGGWWKKG
        GGGGGGWWGGGGWWGG
        GGGGPPGGGGGGGGGP
        GGGGGGGGGWWGGGGG
        GGGGGGGGGWWGGGGG
        GGGGGGGGGGGGGGGG
        """)

    static let freezeWink = face(on: pointUp, """
        GGGWWGGGGGGGGGGG
        GGWWWWGGGGGWWGGG
        GGWKKWGGGGWGGWGG
        GGWKKWGGGGWGGWGG
        GGGWWGGGGGGGGGGG
        """)

    /// The same picture with another face. It replaces what is on the can from row 13 on.
    private static func face(on frame: PixelGrid, _ face: String) -> PixelGrid {
        var lines = frame.lines
        for (index, row) in face.split(separator: "\n").enumerated() {
            let line = lines[13 + index]
            lines[13 + index] = String(line.prefix(6) + row + line.dropFirst(22))
        }
        return PixelGrid(lines.joined(separator: "\n"))
    }

    private static func mirrored(_ frame: PixelGrid) -> PixelGrid {
        PixelGrid(frame.lines.map { String($0.reversed()) }.joined(separator: "\n"))
    }

    /// From the side: one foot flat, the other on its toes, and then the feet change.
    static let moonwalkLeft = [
        PixelGrid("""
            ............................
            ............................
            ............................
            ............................
            ............................
            ..................OOO.......
            .........DDDDD....OOOOO.....
            ........DDDDDDD..DDDOOO.....
            ........DD...DD.DDDD........
            ........DD...DD.DDD.........
            ........GGGGGGGGGGGG........
            .......GGGGGGGGGGGGGG.......
            .......GGGGGGGGGGGGGG.......
            .......GGGGGGGGGGWWGG.......
            .......GGGGGGGGGWWWWG.......
            .......GGGGGGGGGWWKKG.......
            .......GGGGGGGGGWWKKG.......
            .......GGGDDGGGGGWWGG.......
            .......GGGDDGGGPPGGGG.......
            .......GGDDDGGGGGGWWW.......
            .......GDDDGGGGGGGGWW.......
            ......DDDGGGGGGGGGGGG.......
            ......DDGGGGGGGGGGGG........
            ........GGGGGGGGGGGG........
            .........DD.....DDD.........
            ........DDD......DDD........
            .........DD.......DD........
            .........DD.......DDDD......
            """),
        PixelGrid("""
            ............................
            ............................
            ............................
            ............................
            ............................
            ..................OOO.......
            .........DDDDD....OOOOO.....
            ........DDDDDDD..DDDOOO.....
            ........DD...DD.DDDD........
            ........DD...DD.DDD.........
            ........GGGGGGGGGGGG........
            .......GGGGGGGGGGGGGG.......
            .......GGGGGGGGGGGGGG.......
            .......GGGGGGGGGGWWGG.......
            .......GGGGGGGGGWWWWG.......
            .......GGGGGGGGGWWKKG.......
            .......GGGGGGGGGWWKKG.......
            .......GGGDDGGGGGWWGG.......
            .......GGGDDGGGPPGGGG.......
            .......GGGDDDGGGGGWWW.......
            .......GGGGDDDGGGGGWW.......
            .......GGGGGDDGGGGGGG.......
            ........GGGGGGGGGGGG........
            ........GGGGGGGGGGGG........
            ...........DDDDD............
            ...........DD.DDD...........
            ...........DD..DD...........
            ...........DDDDDD...........
            """),
    ]
    static let moonwalkRight = moonwalkLeft.map { mirrored($0) }

    /// Once around: right, back, left, front.
    static let spin = [moonwalkLeft[1], back, moonwalkRight[1], JerryFrames.dance[1]]

    private static let back = PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        .......OOO..................
        .....OOOOO....DDDDD.........
        .....OOODDD..DDDDDDD........
        ........DDDD.DD...DD........
        .........DDD.DD...DD........
        ........GGGGGGGGGGGG........
        .......GGGGGGGGGGGGGG.......
        ......GGGGGGGGGGGGGGGG......
        ......GGGDDGGGGGGDDGGG......
        ......GGGDDDGGGGDDDGGG......
        ......GGGGDDDGGDDDGGGG......
        ......GGGGGDDDDDDGGGGG......
        ......GGGGGGDDDDGGGGGG......
        ..DDDDGGGGGDDDDDDGGGGGDDDD..
        ..DDDDGGGGDDDGGDDDGGGGDDDD..
        ......GGGDDDGGGGDDDGGG......
        ......GGGDDGGGGGGDDGGG......
        .......GGGGGGGGGGGGGG.......
        ........GGGGGGGGGGGG........
        .........DD......DD.........
        .........DD......DD.........
        .........DD......DD.........
        ........DDD......DDD........
        """)
}
