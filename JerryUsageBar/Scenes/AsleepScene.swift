import SwiftUI

/// No data yet, so nothing happens: Jerry sleeps under a big pine tree while it snows.
/// Once per loop some snow slips off the tree, branch by branch, and lands on his head.
/// He opens one eye, looks at you, and sleeps on with a snow hat that slowly melts.
struct AsleepScene: JerryScene {
    /// Five calm breaths, in seconds.
    private let cycle = 20.0
    private let breath = 4.0

    // The moments of the story, in seconds since the loop began.
    private let slip = 6.0, branchLanding = 6.33
    private let drop = 7.75, plop = 8.0
    private let peek = 8.75, peekEnd = 11.0

    private let trunk: CGFloat = 150, jerry: CGFloat = 192

    /// Asleep again, with the whole hat on.
    let stillTime = 15.5

    func draw(on stage: SceneStage) {
        // The tiny extra keeps rounding from showing a picture one step too long.
        let now = (stage.time + 0.001).truncatingRemainder(dividingBy: cycle)
        // Here the big tree hides a small pine that would stand in the way.
        stage.landscape(distance: 66)
        if !stage.isHoliday { drawSnowfall(on: stage) } // on holidays the landscape has its own
        drawTree(on: stage, now: now)

        let pose = pose(at: now)
        stage.jerry(pose.frame, x: jerry)
        drawSnowHat(on: stage, now: now, pose: pose)
        drawSnowOnTree(on: stage, now: now)
        drawSplash(on: stage, age: now - plop)
        drawSnore(on: stage, now: now)
    }

    // MARK: - Jerry

    /// The frame, and the row where his handle begins, which carries the snow.
    private func pose(at now: Double) -> (frame: PixelGrid, top: Int) {
        switch now {
        case plop..<plop + 0.25: (SleepyFrames.squash, 13)
        // A slow blink: the eye wants to close again.
        case peek + 1.25..<peek + 1.5: (JerryFrames.sleep[0], 11)
        case peek..<peekEnd: (SleepyFrames.peek, 11)
        // He holds his breath for a moment after the hit.
        case plop..<peekEnd + 1: (JerryFrames.sleep[0], 11)
        case _ where now.truncatingRemainder(dividingBy: breath) < breath / 2: (JerryFrames.sleep[0], 11)
        default: (JerryFrames.sleep[1], 10)
        }
    }

    private func drawSnowHat(on stage: SceneStage, now: Double, pose: (frame: PixelGrid, top: Int)) {
        let step: Int
        switch now {
        case ..<plop: return
        case ..<16: step = 0
        case ..<18: step = 1
        case ..<19.5: step = 2
        default: return
        }
        var snow = Snow.hats[step], left = 7, bottom = pose.top + 1
        if stage.isHoliday, let hat = pose.frame.hat {
            (snow, left, bottom) = (Snow.onSantaHat[step], hat.column + 2, hat.row + 2)
        }
        let corner = CGPoint(
            x: jerry + CGFloat(left - 14) * SceneStage.pixel,
            y: SceneStage.ground - CGFloat(28 - bottom + snow.lines.count) * SceneStage.pixel)
        snow.draw(in: stage.context, at: corner, pixel: SceneStage.pixel)
    }

    /// One "z" every two seconds, but none while he is awake.
    private func drawSnore(on stage: SceneStage, now: Double) {
        let life = 3.8
        for birth in [0.0, 2, 4, 13, 15, 17, 18.5] {
            let age = (now - birth + cycle).truncatingRemainder(dividingBy: cycle) / life
            guard age < 1 else { continue }
            let pixel: CGFloat = age < 0.45 ? 2 : 3
            let x = jerry + 36 + age * 38 + 3 * sin(age * 9) - pixel * 2.5, y = 52 - age * 38 - pixel * 2.5
            // The edge keeps the stars away from the letter.
            Self.z.draw(
                in: stage.context, at: CGPoint(x: x, y: y), pixel: pixel,
                opacity: min(1, age * 6) * min(1, (1 - age) * 3),
                outline: Landscape.sky(top: -y / pixel, height: SceneStage.height / pixel))
        }
    }

    private static let z = PixelGrid("""
        AAAAA
        ...A.
        ..A..
        .A...
        AAAAA
        """)

    // MARK: - Tree and snow

    private func drawTree(on stage: SceneStage, now: Double) {
        // The middle branch bends under the snow and springs back.
        let middle: CGFloat = switch now {
        case branchLanding..<branchLanding + 0.17: 3
        case branchLanding..<drop: 2
        case drop..<drop + 0.17: -1
        default: 0
        }
        let sky = Landscape.sky()
        for (part, bend) in zip(PineTree.parts, [0, 0, 0, middle, 0]) {
            var context = stage.context
            context.translateBy(x: trunk, y: bend)
            context.fill(part.cover, with: sky)
            for (step, path) in part.dots { context.fill(path, with: .color(.white.opacity(Double(step) / 10))) }
        }
    }

    /// The snow grows on the upper branch, slips to the middle one, and from there onto Jerry.
    /// All points are the middle of its lower edge.
    private func drawSnowOnTree(on stage: SceneStage, now: Double) {
        let upper = CGPoint(x: trunk + 7, y: 11), middle = CGPoint(x: trunk + 17, y: 26)
        let head = stage.isHoliday ? CGPoint(x: jerry - 9, y: 44) : CGPoint(x: jerry - 6, y: 50)
        switch now {
        case ..<slip:
            draw(Snow.piles[2], at: CGPoint(x: upper.x + wobble(before: slip, now: now), y: upper.y), on: stage)
        case ..<branchLanding:
            draw(Snow.piles[2], at: fall(from: upper, to: middle, part: (now - slip) / (branchLanding - slip)), on: stage)
        case ..<drop:
            draw(Snow.piles[3], at: CGPoint(x: middle.x + 2 * wobble(before: drop, now: now), y: middle.y + 2), on: stage)
        case ..<plop:
            draw(Snow.piles[3], at: fall(from: middle, to: head, part: (now - drop) / (plop - drop)), on: stage)
        case 13..<16: draw(Snow.piles[0], at: upper, on: stage)
        case 16..<18.5: draw(Snow.piles[1], at: upper, on: stage)
        case 18.5...: draw(Snow.piles[2], at: upper, on: stage)
        default: break
        }
    }

    /// For half a second the snow rocks right, left and right again: something is about to happen.
    private func wobble(before moment: Double, now: Double) -> CGFloat {
        let left = moment - now
        guard left < 0.5 else { return 0 }
        return Int(left * 6) % 2 == 0 ? 1 : -1
    }

    private func fall(from start: CGPoint, to end: CGPoint, part: Double) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part * part)
    }

    private func draw(_ snow: PixelGrid, at point: CGPoint, on stage: SceneStage) {
        let width = CGFloat(snow.columns) * SceneStage.pixel, height = CGFloat(snow.lines.count) * SceneStage.pixel
        snow.draw(in: stage.context, at: CGPoint(x: point.x - width / 2, y: point.y - height), pixel: SceneStage.pixel)
    }

    /// Only a few slow flakes, behind the tree, so the air stays quiet.
    private func drawSnowfall(on stage: SceneStage) {
        var flakes = Path()
        for index in 0..<22 {
            let number = Double(index), speed = 6 + number.truncatingRemainder(dividingBy: 5) * 1.5
            // Multiples of the golden ratio spread evenly without a visible pattern.
            let x = (number * 0.618).truncatingRemainder(dividingBy: 1) * stage.size.width + 4 * sin(stage.time * 0.7 + number)
            let y = (number * 37 + stage.time * speed).truncatingRemainder(dividingBy: SceneStage.ground)
            flakes.addRect(CGRect(x: x.rounded(), y: y.rounded(), width: 2, height: 2))
        }
        stage.context.fill(flakes, with: .color(.white.opacity(0.5)))
    }

    /// Crumbs that jump off his head when the snow lands. They start along the round edge of the snow.
    private func drawSplash(on stage: SceneStage, age: Double) {
        guard age >= 0, age < 0.5 else { return }
        let top = stage.isHoliday ? -6.0 : 0 // the Santa hat is higher than his handle
        for (speed, start) in [(-70.0, 48.0), (-52, 43), (-20, 38), (20, 40), (52, 44), (70, 50)] {
            let x = jerry - 9 + speed * (0.25 + age), y = top + start - (130 - abs(speed)) * age + 170 * age * age
            let crumb = CGRect(x: x.rounded(), y: y.rounded(), width: 3, height: 3)
            stage.context.fill(Path(crumb), with: .color(.white.opacity(0.8 * (1 - age))))
        }
    }
}

extension Scenes {
    static var asleep: any JerryScene { AsleepScene() }
}

/// The big pine, back to front. 0 is the middle of the trunk.
private enum PineTree {
    static let parts = [
        trunk,
        branches(top: 50, widths: [15, 18, 21, 24, 27]),
        branches(top: 30, widths: [9, 12, 15, 18, 21]),
        branches(top: 14, widths: [5, 7, 9, 11]),
        branches(top: 2, widths: [1, 3, 5]),
    ]

    private static let trunk: DotLayer = {
        var layer = DotLayer(width: 0, speed: 0)
        layer.addCover(CGRect(x: -7, y: 70, width: 15, height: Int(SceneStage.ground) - 70))
        for y in stride(from: 70, to: Int(SceneStage.ground), by: 4) {
            for (x, brightness) in [(-6, 0.5), (-2, 0.4), (2, 0.3)] {
                layer.addDot(x: x, y: y, size: 3, brightness: brightness)
            }
        }
        return layer
    }()

    /// Rows of dots that get wider. `widths` counts the dots in each row.
    private static func branches(top: Int, widths: [Int]) -> DotLayer {
        let spacing = 4
        var layer = DotLayer(width: 0, speed: 0)
        for (row, count) in widths.enumerated() {
            let y = top + row * spacing, left = -(count * spacing) / 2
            layer.addCover(CGRect(x: left - 1, y: y - 1, width: count * spacing + 1, height: spacing + 1))
            for column in 0..<count {
                // Lit from the left, like the small pines, and dark below the branch above.
                let light = column * 2 < count ? 0.55 : 0.35
                layer.addDot(x: left + column * spacing, y: y, size: 3, brightness: row == 0 ? light * 0.5 : light)
            }
        }
        return layer
    }
}

private enum Snow {
    /// On the branches, growing.
    static let piles = [
        PixelGrid("AA"),
        PixelGrid("""
            .A..
            AAAA
            """),
        PixelGrid("""
            .AA..
            AAAAA
            """),
        PixelGrid("""
            ..AAA..
            .AAAAA.
            AAAAAAA
            """),
    ]

    /// On his handle, melting.
    static let hats = [
        PixelGrid("""
            ...AAA...
            .AAAAAAA.
            AAAAAAAAA
            AA.AAA.AA
            """),
        PixelGrid("""
            ..AAAAA..
            .AAAAAAA.
            .A..AA...
            """),
        PixelGrid("""
            ...AAA...
            ..A......
            """),
    ]

    /// The same on top of the Santa hat. Thinner, so that he still wears a red one.
    static let onSantaHat = [
        PixelGrid("""
            ..AAAA..
            .AAAAAA.
            .A.AAA.A
            """),
        PixelGrid("""
            ..AAAA..
            AA..A...
            """),
        PixelGrid("""
            ...AA...
            .A......
            """),
    ]
}

private enum SleepyFrames {
    /// The snow has just landed: flat and wide, eyes pressed shut.
    static let squash = PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        ...................OOO......
        .........DDDDD.....OOOOO....
        ........DDDDDDD..DDDOOO.....
        ........DD...DD.DDDD........
        .......GGGGGGGGGGGGGG.......
        ......GGGGGGGGGGGGGGGG......
        .....GGGGGGGGGGGGGGGGGG.....
        .....GGGGGGGGGGGGGGGGGG.....
        .....GGWGGGGGGGGGGGGWGG.....
        .....GGGWWGGGGGGGGWWGGG.....
        .....GGWGGGGGGGGGGGGWGG.....
        ....DGPPGGGGGWWGGGGGPPGD....
        ...DDGGGGGGGWGGWGGGGGGGDD...
        ...DDGGDDDGGGGGGGGDDDGGDD...
        ......DDDDDGGGGGGDDDDD......
        ......DDDDDGGGGGGDDDDD......
        """)

    /// One eye half open. He is not amused.
    static let peek = PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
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
        ......GGGGGGGGGGGGGGGG......
        ......GGGGGGGGGGDDDDGG......
        ......GGGGGGGGGGDDDDGG......
        ......GGWGGWGGGGWKKWGG......
        ......GGGWWGGGGGWKKWGG......
        .....DGGGGGGGGGGGWWGGGD.....
        ....DDGPPGGGGGGGGGGPPGDD....
        ....DDGGGGGGWWWWGGGGGGDD....
        ....DDGGDDDGGGGGGDDDGGDD....
        .......DDDDDGGGGDDDDD.......
        .......DDDDDGGGGDDDDD.......
        """)
}
