import SwiftUI

/// The night landscape: stars, mountains, pine trees and ground, all made of small gray dots.
/// Everything is worked out once and then only moved sideways.
enum Landscape {
    /// Near-black, and at the bottom the popover's own black, so there is no visible edge.
    static func sky(top: CGFloat = 0, height: CGFloat = SceneStage.height) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [Color(white: 0.045), Theme.background]),
            startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: top + height))
    }

    /// Far to near. Far layers move slower, which gives the feeling of depth.
    static let layers = [stars, farMountains, nearMountains, pines, ground]

    private static let stars: DotLayer = {
        var layer = DotLayer(width: 520, speed: 0.02), random = SeededRandom(state: 11)
        for index in 0..<58 {
            let x = Int.random(in: 1..<519, using: &random), y = Int.random(in: 3..<74, using: &random)
            let brightness = Double.random(in: 0.3...0.85, using: &random)
            layer.addDot(x: x, y: y, size: index % 5 == 0 ? 2 : 1, brightness: brightness)
            if index % 15 == 0 { // a few bigger ones: a plus sign
                for (dx, dy) in [(-2, 0), (2, 0), (0, -2), (0, 2)] {
                    layer.addDot(x: x + dx, y: y + dy, size: 2, brightness: brightness * 0.5)
                }
            }
        }
        return layer
    }()

    private static let farMountains = mountains(
        width: 640, speed: 0.08, spacing: 4, dot: 1, brightness: 0.62, slope: 0.75,
        peaks: [(40, 44), (118, 30), (196, 56), (262, 36), (352, 48), (430, 32), (508, 60), (590, 38)])

    private static let nearMountains = mountains(
        width: 760, speed: 0.2, spacing: 4, dot: 2, brightness: 0.34, slope: 0.4,
        peaks: [(80, 20), (190, 32), (330, 17), (450, 36), (580, 22), (690, 29)])

    private static let pines: DotLayer = {
        var layer = DotLayer(width: 700, speed: 0.55), random = SeededRandom(state: 21)
        var x = 24
        while x < 676 {
            layer.addPine(x: x, tiers: Int.random(in: 2...4, using: &random), brightness: 0.55)
            // Small groups with open land in between.
            x += Bool.random(using: &random) ? Int.random(in: 16...26, using: &random) : Int.random(in: 60...110, using: &random)
        }
        return layer
    }()

    private static let ground: DotLayer = {
        var layer = DotLayer(width: 640, speed: 1), random = SeededRandom(state: 31)
        let top = Int(SceneStage.ground)
        // A dotted line to stand on, then loose dots that fade out.
        for x in stride(from: 0, to: 640, by: 4) {
            layer.addDot(x: x, y: top, size: 2, brightness: Double.random(in: 0.4...0.75, using: &random))
        }
        for (row, density) in [0.35, 0.2, 0.1].enumerated() {
            for x in stride(from: row % 2 * 2, to: 640, by: 4) where Double.random(in: 0..<1, using: &random) < density {
                layer.addDot(x: x, y: top + 4 + row * 3, size: row == 0 ? 2 : 1, brightness: 0.42 - Double(row) * 0.1)
            }
        }
        return layer
    }()

    /// Peaks are (position, height). The slopes to the left catch the light. Dots get rarer
    /// and darker further down.
    private static func mountains(
        width: Int, speed: Double, spacing: Int, dot: Int, brightness: Double, slope: Double, peaks: [(x: Int, height: Int)]
    ) -> DotLayer {
        var layer = DotLayer(width: width, speed: speed)
        let ground = Int(SceneStage.ground)

        for column in 0..<width / spacing {
            let x = column * spacing
            var height = 0.0, isLit = true
            for peak in peaks {
                var distance = x - peak.x
                if distance > width / 2 { distance -= width } // the layer is a ring
                if distance < -width / 2 { distance += width }
                let here = Double(peak.height) - abs(Double(distance)) * slope
                if here > height { (height, isLit) = (here, distance <= 0) }
            }
            let rows = Int(height) / spacing
            layer.addCover(CGRect(x: x, y: ground - rows * spacing, width: spacing, height: rows * spacing))

            for row in 0..<rows {
                let depth = Double(row * spacing) / 44, isEdge = row == 0
                let density = isEdge ? 1 : (isLit ? 0.95 : 0.45) - depth * 0.7
                guard density > threshold(column, rows - row) else { continue }
                let shade = isEdge ? 1 : (isLit ? 0.75 : 0.5) * (1 - min(depth, 0.6))
                layer.addDot(x: x + 1, y: ground - (rows - row) * spacing, size: dot, brightness: brightness * shade)
            }
        }
        return layer
    }

    /// Classic ordered dithering: an even pattern instead of random gaps.
    private static func threshold(_ column: Int, _ row: Int) -> Double {
        let pattern = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
        return (Double(pattern[row % 4][column % 4]) + 0.5) / 16
    }
}

/// Dots that repeat sideways without a visible seam.
struct DotLayer {
    let width: Int
    /// Compared to the ground, which has 1.
    let speed: Double
    /// Hides the layers behind this one.
    private(set) var cover = Path()
    /// One path per brightness, in steps of a tenth, so drawing takes only a few steps.
    private(set) var dots: [Int: Path] = [:]

    init(width: Int, speed: Double) {
        self.width = width
        self.speed = speed
    }

    mutating func addDot(x: Int, y: Int, size: Int, brightness: Double) {
        let step = max(1, Int((brightness * 10).rounded()))
        dots[step, default: Path()].addRect(CGRect(x: x, y: y, width: size, height: size))
    }

    mutating func addCover(_ area: CGRect) { cover.addRect(area) }

    /// A tree of dots: every tier starts narrow again and gets wider than the one above.
    mutating func addPine(x: Int, tiers: Int, brightness: Double) {
        let spacing = 3
        var rows: [Int] = []
        for tier in 0..<tiers { rows += [tier + 1, tier + 2, tier + 3].dropFirst(tier == 0 ? 0 : 1) }
        rows.append(1) // trunk

        for (index, count) in rows.enumerated() {
            let y = Int(SceneStage.ground) - (rows.count - index) * spacing
            let left = x - (count * spacing) / 2
            addCover(CGRect(x: left - 1, y: y - 1, width: count * spacing + 1, height: spacing + 1))
            for column in 0..<count {
                // Lit from the left, like the mountains.
                let light = column * 2 < count ? 1 : 0.6
                addDot(x: left + column * spacing, y: y, size: 2, brightness: brightness * light)
            }
        }
    }
}

extension SceneStage {
    /// The whole background, with snow on holidays. `distance` is how far Jerry has traveled, in points.
    func landscape(distance: Double) {
        let sky = Landscape.sky()
        context.fill(Path(CGRect(origin: .zero, size: size)), with: sky)
        for layer in Landscape.layers {
            let width = CGFloat(layer.width)
            // Whole points only, so the dots do not blur or flicker.
            var x = -(distance * layer.speed).rounded().truncatingRemainder(dividingBy: width)
            while x < size.width {
                var part = context
                part.translateBy(x: x, y: 0)
                part.fill(layer.cover, with: sky)
                for (step, path) in layer.dots { part.fill(path, with: .color(.white.opacity(Double(step) / 10))) }
                x += width
            }
        }
        if isHoliday { snow(distance: distance) }
    }
}
