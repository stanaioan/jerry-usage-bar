import SwiftUI

/// The hidden scene, see `EasterEgg`: a friendly fuel hose fills Jerry up until he is as round as a
/// ball. He burps, throws his cap back on, dances a little and winks. It begins and ends like an old
/// cartoon: the picture closes to a circle around Jerry and opens again.
struct PumpScene: JerryScene {
    /// The scene for Jerry's mood, which goes on behind the closed circle.
    let usual: any JerryScene
    let usualTime: Double

    private let jerryX = 136.0

    // The story, in seconds. It is told from a little before zero, when the hose plugs in.
    private let capOff = -1.6, hoseComes = -1.25, pluggedIn = -0.55
    private let firstGulp = 0.5, gulpEvery = 0.6, gulps = 6
    private let unplugged = 4.5, burp = 4.83, relief = 5.67, capThrown = 6.0, capLands = 6.75
    private let danceBegins = 7.5, danceEnds = 9.5

    // How wide the circle is, picture by picture. At 0 one scene changes to the other.
    private static let opening = [36.0, 70, 120, 190]
    private static let closing = [190.0, 120, 70, 36, 0]
    /// At the end it waits for a moment around his face, while he winks.
    private static let goodbye = [190.0, 120, 80, 55, 45, 45, 45, 45, 45, 45, 22, 0]

    // The order of things, counted in pictures from the last click on.
    private static let storyZero = 30, goodbyeBegins = 146
    private static let story = closing.count..<(goodbyeBegins + goodbye.count)
    static let length = story.upperBound + opening.count

    /// In the middle of the burp.
    var stillTime: Double { Double(Self.storyZero) / SceneStrip.picturesPerSecond + burp + 0.25 }

    func draw(on stage: SceneStage) {
        let picture = Int((stage.time * SceneStrip.picturesPerSecond).rounded())
        if Self.story.contains(picture) {
            // The tiny extra keeps rounding from showing a pose one picture too long.
            drawStory(on: stage, now: Double(picture - Self.storyZero) / SceneStrip.picturesPerSecond + 0.001)
        } else {
            var usualStage = stage
            usualStage.time = usualTime
            usual.draw(on: usualStage)
        }
        drawCurtain(on: stage, circle: Self.circle(at: picture))
    }

    /// Nil while everything can be seen.
    private static func circle(at picture: Int) -> Double? {
        let begin = closing + opening, end = goodbye + opening
        if begin.indices.contains(picture) { return begin[picture] }
        return end.indices.contains(picture - goodbyeBegins) ? end[picture - goodbyeBegins] : nil
    }

    /// Hides everything outside a circle around Jerry's face, in steps like large pixels.
    private func drawCurtain(on stage: SceneStage, circle radius: Double?) {
        guard let radius, let jerry = stage.spot?.area else { return }
        let middle = CGPoint(x: jerry.midX.rounded(), y: jerry.minY + 48), step = 4.0
        var curtain = Path()
        for y in stride(from: 0, to: stage.size.height, by: step) {
            let away = y + step / 2 - middle.y
            let half = (max(0, radius * radius - away * away).squareRoot() / step).rounded() * step
            curtain.addRect(CGRect(x: 0, y: y, width: max(0, middle.x - half), height: step))
            curtain.addRect(CGRect(x: middle.x + half, y: y, width: max(0, stage.size.width - middle.x - half), height: step))
        }
        stage.context.fill(curtain, with: Landscape.sky())
    }

    private func drawStory(on stage: SceneStage, now: Double) {
        let pose = pose(at: now)
        // The corner of Jerry's frame, which the hose and the cap are measured from.
        let corner = CGPoint(x: jerryX + pose.shift - 42, y: SceneStage.ground - 84 - pose.lift)

        stage.landscape(distance: 212)
        drawPump(on: stage, level: Double(gulpCount(at: now)) / Double(gulps))
        let nozzle = nozzle(at: now, spout: pose.look.spout.point(from: corner))
        drawHose(on: stage, to: nozzle, now: now)
        stage.jerry(pose.look.grid, x: jerryX + pose.shift, lift: pose.lift)
        Props.nozzle.draw(in: stage.context, at: nozzle, pixel: SceneStage.pixel)
        // With the Santa hat he throws higher, so the cap flies over it.
        if let cap = cap(at: now, look: pose.look, extraHeight: stage.isHoliday ? 4 : 0) {
            Props.cap.draw(in: stage.context, at: cap.point(from: corner), pixel: SceneStage.pixel)
        }
        drawBurp(on: stage, age: (now - burp) / 1.1)
    }

    // MARK: Jerry

    private func pose(at now: Double) -> (look: Look, shift: Double, lift: Double) {
        switch now {
        case ..<firstGulp: return (isEven(now, every: 0.42) ? .tired : .tiredLow, 0, 0)
        case ..<unplugged: return filling(at: now)
        case ..<burp: return (.full, 0, 0) // a short, worrying silence
        case ..<relief: return (.burp, 0, 0)
        case ..<capThrown: return (.relieved, 0, 0)
        case ..<capLands: return (.throwing, 0, 0)
        case danceBegins..<danceEnds: return dancing(at: now)
        default: return (.wink, 0, 0)
        }
    }

    /// Every gulp makes him jump a little. He wakes up, gets happy, and then much too full.
    private func filling(at now: Double) -> (look: Look, shift: Double, lift: Double) {
        let count = gulpCount(at: now)
        let sinceGulp = now - firstGulp - Double(count - 1) * gulpEvery
        let lift = sinceGulp < 0.16 ? SceneStage.pixel : 0
        switch count {
        case 1: return (.tired, 0, lift)
        case 2: return (.awake, 0, lift)
        case 3, 4: return (.happy, 0, lift)
        default: return (.full, count == gulps ? (isEven(now, every: 1.0 / 6) ? 1 : -1) : 0, lift)
        }
    }

    /// Eight steps: left, right, left, and a jump out of the knees.
    private func dancing(at now: Double) -> (look: Look, shift: Double, lift: Double) {
        let step = danceStep(at: now), part = Int((now - danceBegins) * SceneStrip.picturesPerSecond) % 3
        return (Look.dance[[0, 1, 2, 1, 0, 1, 3, 1][step]], 0, step == 6 ? [6, 9, 6][part] : 0)
    }

    private func danceStep(at now: Double) -> Int { Int((now - danceBegins) / 0.25) }

    private func gulpCount(at now: Double) -> Int {
        min(gulps, max(0, Int((now - firstGulp) / gulpEvery + 1.001)))
    }

    private func isEven(_ now: Double, every seconds: Double) -> Bool {
        Int((now + 12) / seconds) % 2 == 0 // never below zero
    }

    /// The cap while it is not on his spout: in his hand or in the air.
    private func cap(at now: Double, look: Look, extraHeight: Double) -> Cell? {
        switch now {
        case ..<capOff: return look.cap
        case ..<(capOff + 0.5):
            return flight(from: Look.tired.cap, to: Look.tired.hand, height: 11 + extraHeight, progress: (now - capOff) / 0.5)
        case ..<capThrown: return look.hand
        case ..<capLands:
            let progress = (now - capThrown) / (capLands - capThrown)
            return flight(from: look.hand, to: Look.wink.cap, height: 7 + extraHeight, progress: progress)
        default: return nil
        }
    }

    private func flight(from start: Cell, to end: Cell, height: Double, progress: Double) -> Cell {
        Cell(
            column: start.column + (end.column - start.column) * progress,
            row: start.row + (end.row - start.row) * progress - height * 4 * progress * (1 - progress))
    }

    // MARK: Pump and hose

    private func drawPump(on stage: SceneStage, level: Double) {
        let pixel = SceneStage.pixel, corner = CGPoint(x: 288, y: SceneStage.ground - 23 * pixel)
        Props.pump.draw(in: stage.context, at: corner, pixel: pixel)
        // The bar in its window shows how much Jerry has got.
        let bar = CGRect(x: corner.x + 3 * pixel, y: corner.y + 7 * pixel, width: (level * 6).rounded(.up) * pixel, height: 2 * pixel)
        stage.context.fill(Path(bar), with: .color(.white.opacity(0.85)))
    }

    /// The top left corner of the nozzle: on Jerry's spout, or in the air beside him.
    private func nozzle(at now: Double, spout: CGPoint) -> CGPoint {
        let plugged = CGPoint(x: spout.x, y: spout.y - 5 * SceneStage.pixel)
        let away: Double // 0 is plugged in, 1 is beside him
        switch now {
        case ..<hoseComes: away = 1
        case ..<pluggedIn: away = 1 - eased((now - hoseComes) / (pluggedIn - hoseComes))
        case ..<unplugged: away = 0
        default: away = eased((now - unplugged) / 0.5)
        }
        // It nods to the beat, and hangs still while he is resting.
        let isDancing = (danceBegins..<danceEnds).contains(now), step = isDancing ? danceStep(at: now) : 0
        let sway = isDancing ? [-6.0, 0, 6, 0][step % 4] : 0, nod = isDancing && step % 2 == 0 ? 6.0 : 0
        let free = CGPoint(x: 214 + sway, y: 30 + nod)
        return CGPoint(
            x: plugged.x + (free.x - plugged.x) * away,
            y: plugged.y + (free.y - plugged.y) * away - 12 * sin(.pi * away))
    }

    private func eased(_ progress: Double) -> Double {
        let part = min(1, max(0, progress))
        return part * part * (3 - 2 * part)
    }

    private func drawHose(on stage: SceneStage, to nozzle: CGPoint, now: Double) {
        let curve = HoseCurve(start: CGPoint(x: 291, y: 62), end: CGPoint(x: nozzle.x + 17, y: nozzle.y + 1))
        var hose = Path(), shine = Path(), lumps = Path(), lumpShine = Path()
        for index in 0...70 {
            let corner = snapped(curve.point(at: Double(index) / 70))
            hose.addRect(CGRect(x: corner.x - 3, y: corner.y - 3, width: 6, height: 6))
            if index % 6 < 2 { shine.addRect(CGRect(x: corner.x - 3, y: corner.y - 3, width: 3, height: 3)) }
        }
        // Every gulp is a thick lump that runs through the hose and arrives right on time.
        for gulp in 0..<gulps {
            let progress = 1 - (firstGulp + Double(gulp) * gulpEvery - now) / 1.0
            guard progress > 0, progress < 1 else { continue }
            let middle = snapped(curve.point(at: progress))
            lumps.addRect(CGRect(x: middle.x - 9, y: middle.y - 6, width: 18, height: 12))
            lumps.addRect(CGRect(x: middle.x - 6, y: middle.y - 9, width: 12, height: 18))
            lumpShine.addRect(CGRect(x: middle.x - 6, y: middle.y - 6, width: 6, height: 3))
            lumpShine.addRect(CGRect(x: middle.x - 6, y: middle.y - 3, width: 3, height: 3))
        }
        stage.context.fill(hose, with: .color(Color(white: 0.48)))
        stage.context.fill(shine, with: .color(Color(white: 0.62)))
        stage.context.fill(lumps, with: .color(Color(white: 0.64)))
        stage.context.fill(lumpShine, with: .color(Color(white: 0.95)))
    }

    /// Onto the grid of chunky pixels.
    private func snapped(_ point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x / 3).rounded() * 3, y: (point.y / 3).rounded() * 3)
    }

    private func drawBurp(on stage: SceneStage, age: Double) {
        guard age > 0, age < 1 else { return }
        let corner = CGPoint(x: jerryX + 46 + age * 10, y: 72 - age * 12)
        Props.burp.draw(in: stage.context, at: corner, pixel: 2, opacity: min(1, (1 - age) * 3), outline: .color(Color(white: 0.03)))
    }
}

/// The line of the hose: out of the pump, up in a bow, and down into the nozzle.
private struct HoseCurve {
    let start: CGPoint, end: CGPoint

    func point(at part: Double) -> CGPoint {
        let rest = 1 - part
        let first = CGPoint(x: start.x - 40, y: 12), second = CGPoint(x: end.x + 24, y: end.y - 18)
        let weights = [rest * rest * rest, 3 * rest * rest * part, 3 * rest * part * part, part * part * part]
        let points = [start, first, second, end]
        return zip(weights, points).reduce(into: CGPoint.zero) { sum, pair in
            sum.x += pair.0 * pair.1.x
            sum.y += pair.0 * pair.1.y
        }
    }
}

/// A place in one of Jerry's frames, counted in his pixels.
private struct Cell {
    var column: Double, row: Double

    func point(from corner: CGPoint) -> CGPoint {
        CGPoint(x: corner.x + column * SceneStage.pixel, y: corner.y + row * SceneStage.pixel)
    }
}

/// A frame of Jerry, and where things touch him in it.
private struct Look {
    let grid: PixelGrid
    /// Where the tip of the nozzle goes in.
    var spout = Cell(column: 18, row: 7)
    /// The top left corner of the cap when he holds it.
    var hand = Cell(column: 1, row: 21)
    /// The same when it is on the spout.
    var cap = Cell(column: 18, row: 5)

    static let tired = Look(
        grid: withoutCap(JerryFrames.tired[0]), spout: Cell(column: 18, row: 8), hand: Cell(column: 1, row: 24), cap: Cell(column: 18, row: 6))
    static let tiredLow = Look(
        grid: withoutCap(JerryFrames.tired[1]), spout: Cell(column: 18, row: 9), hand: Cell(column: 1, row: 25), cap: Cell(column: 18, row: 7))
    static let relieved = Look(grid: withoutCap(JerryFrames.blink))
    static let throwing = Look(grid: withoutCap(JerryFrames.dance[0]), hand: Cell(column: 0, row: 8))
    static let wink = Look(grid: JerryFrames.wink, cap: Cell(column: 19, row: 5))
    static let dance = JerryFrames.dance.map { Look(grid: $0) }

    private static func withoutCap(_ frame: PixelGrid) -> PixelGrid {
        PixelGrid(frame.lines.joined(separator: "\n").replacingOccurrences(of: "O", with: "."))
    }

    /// The first fuel arrives: wide eyes.
    static let awake = Look(grid: PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        .........DDDDD..............
        ........DDDDDDD..DDD........
        ........DD...DD.DDDD........
        ........DD...DD.DDD.........
        ........GGGGGGGGGGGG........
        .......GGGGGGGGGGGGGG.......
        ......GGGWWGGGGGGWWGGG......
        ......GGWWWWGGGGWWWWGG......
        ......GGWKKWGGGGWKKWGG......
        ......GGWKKWGGGGWKKWGG......
        ......GGWWWWGGGGWWWWGG......
        .....DGGGWWGGGGGGWWGGGD.....
        .....DGPPGGGGGGGGGGPPGD.....
        ....DDGGGGGGKKKKGGGGGGDD....
        ....DDGGGGGGKPPKGGGGGGDD....
        ....DDGGGGGGGKKGGGGGGGDD....
        .......GGGGGGGGGGGGGG.......
        ........GGGGGGGGGGGG........
        .........DD......DD.........
        .........DD......DD.........
        .........DD......DD.........
        .........DDD.....DDD........
        """))

    /// A bit rounder already.
    static let happy = Look(grid: PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        .........DDDDD..............
        ........DDDDDDD..DDD........
        ........DD...DD.DDDD........
        ........DD...DD.DDD.........
        .......GGGGGGGGGGGGGG.......
        ......GGGGGGGGGGGGGGGG......
        .....GGGGGGGGGGGGGGGGGG.....
        .....GGGGGGGGGGGGGGGGGG.....
        .....GGGGWWGGGGGGWWGGGG.....
        .....GGGWGGWGGGGWGGWGGG.....
        .....GGGWGGWGGGGWGGWGGG.....
        ....DGGGGGGGGGGGGGGGGGGD....
        ...DDGPPGGGGGGGGGGGGPPGDD...
        ...DDGGGGGGWWWWWWGGGGGGDD...
        ...DDGGGGGGWWWWWWGGGGGGDD...
        ...DDGGGGGGGWWWWGGGGGGGDD...
        ......GGGGGGGGGGGGGGGG......
        .......GGGGGGGGGGGGGG.......
        .........DD......DD.........
        .........DD......DD.........
        .........DD......DD.........
        .........DDD.....DDD........
        """), hand: Cell(column: 0, row: 21))

    /// Not one drop more: a ball with full cheeks and a worried look at the hose.
    static let full = Look(grid: PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        .........DDDDD..............
        ........DDDDDDD..DDD........
        ........DD...DD.DDDD........
        ........DD...DD.DDD.........
        .......GGGGGGGGGGGGGG.......
        .....GGGGGGGGGGGGGGGGGG.....
        ....GGGGGGGGGGGGGGGGGGGG....
        ...GGGGGGGGGGGGGGGGGGGGGG...
        ...GGGGGWWGGGGGGGGWWGGGGG...
        ...GGGGWWKKGGGGGGWWKKGGGG...
        ...GGGGWWKKGGGGGGWWKKGGGG...
        ...GGGGWWWWGGGGGGWWWWGGGG...
        ...GGGGGWWGGGGGGGGWWGGGGG...
        DDDGPPPGGGGGGGGGGGGGGPPPGDDD
        DDDGPPPGGGGGWWWWGGGGGPPPGDDD
        ...GGGGGGGGGGGGGGGGGGGGGG...
        ...GGGGGGGGGGGGGGGGGGGGGG...
        ....GGGGGGGGGGGGGGGGGGGG....
        .....GGGGGGGGGGGGGGGGGG.....
        .......GGGGGGGGGGGGGG.......
        .........DD......DD.........
        .........DD......DD.........
        .........DDD.....DDD........
        """), spout: Cell(column: 18, row: 6), hand: Cell(column: -2, row: 20))

    static let burp = Look(grid: PixelGrid("""
        ............................
        ............................
        ............................
        ............................
        ............................
        ............................
        .........DDDDD..............
        ........DDDDDDD..DDD........
        ........DD...DD.DDDD........
        ........DD...DD.DDD.........
        ........GGGGGGGGGGGG........
        .......GGGGGGGGGGGGGG.......
        ......GGGGGGGGGGGGGGGG......
        ......GGWWGGGGGGGGWWGG......
        ......GGGGWWGGGGWWGGGG......
        ......GGWWGGGGGGGGWWGG......
        ......GGGGGGGGGGGGGGGG......
        .....DGGGGGKKKKKKGGGGGD.....
        .....DGPPGKKKKKKKKGPPGD.....
        ....DDGGGGKKPPPPKKGGGGDD....
        ....DDGGGGKKPPPPKKGGGGDD....
        ....DDGGGGGKKKKKKGGGGGDD....
        .......GGGGGGGGGGGGGG.......
        ........GGGGGGGGGGGG........
        .........DD......DD.........
        .........DD......DD.........
        .........DD......DD.........
        .........DDD.....DDD........
        """))
}

private enum Props {
    static let cap = PixelGrid("""
        OOO..
        OOOOO
        ..OOO
        """)

    /// Its tip is at the bottom left.
    static let nozzle = PixelGrid("""
        ....AA.
        ...AAAA
        .aAAAA.
        .aaAA..
        AAaa...
        AA.a...
        """)

    /// An old filling station pump with a round lamp and a window.
    static let pump = PixelGrid("""
        ...aaaaaa...
        ..aaAAAAaa..
        ..aaAAAAaa..
        ...aaaaaa...
        .aaaaaaaaaa.
        .aAAAAAAAAa.
        .aAKKKKKKAa.
        .aAKKKKKKAa.
        .aAKKKKKKAa.
        .aAKKKKKKAa.
        .aAAAAAAAAa.
        .aaaaaaaaaa.
        .aaaaAaaaaa.
        .aaaaAaaaaa.
        .aaaAAAaaaa.
        .aaAAAAAaaa.
        .aaAAAAAaaa.
        .aaaAAAaaaa.
        .aaaaaaaaaa.
        .KKKKKKKKKK.
        .aaaaaaaaaa.
        aaaaaaaaaaaa
        aaaaaaaaaaaa
        """)

    static let burp = PixelGrid("""
        AAA..A..A.AAA..AAA..A
        A..A.A..A.A..A.A..A.A
        AAA..A..A.AAA..AAA..A
        A..A.A..A.A.A..A.....
        AAA...AA..A..A.A....A
        """)
}
