import SwiftUI

/// Small moving things. Like everything in a scene they follow from the time alone.
extension SceneStage {
    /// Drops that jump off Jerry's head to both sides and fall. `point` is the middle of his head.
    func sweat(from point: CGPoint) {
        for (index, side) in [-1.0, 1, -1, 1].enumerated() {
            let age = age(of: index, count: 4, life: 1)
            let x = point.x + side * (30 + age * 22)
            let y = point.y - 34 * age + 60 * age * age
            pixel(x: x, y: y, width: 3, height: 3, opacity: 0.6 * (1 - age))
            pixel(x: x, y: y + 3, width: 3, height: 3, opacity: 1 - age * age)
        }
    }

    /// Short bright streaks that fly back from a point on the ground, for example from a wheel.
    func sparks(from point: CGPoint) {
        for index in 0..<9 {
            let age = age(of: index, count: 9, life: 0.5)
            let x = point.x - age * (26 + 34 * spread(index))
            let y = point.y - 44 * spread(index + 20) * age + 30 * age * age
            pixel(x: x, y: min(y, Self.ground - 2), width: age < 0.5 ? 4 : 2, height: 2, opacity: 1 - age * age)
        }
    }

    /// Slow snow over the whole strip.
    func snow() {
        for index in 0..<60 {
            let speed = 9 + 13 * spread(index), size: CGFloat = index % 5 < 2 ? 2 : 1
            let fall = spread(index + 50) * Self.ground + time * speed
            let y = fall.truncatingRemainder(dividingBy: Self.ground)
            let sway = 5 * sin(time * 0.9 + Double(index))
            let x = (spread(index + 100) * self.size.width + sway + self.size.width).truncatingRemainder(dividingBy: self.size.width)
            pixel(x: x, y: y, width: size, height: size, opacity: 0.4 + 0.4 * spread(index + 7))
        }
    }

    /// Letters "z" that rise from a sleeping head and get bigger.
    func snore(from point: CGPoint) {
        for index in 0..<3 {
            let age = age(of: index, count: 3, life: 3.6)
            let x = point.x + age * 26 + 3 * sin(age * 9)
            let fade = min(1, age * 6) * min(1, (1 - age) * 3)
            Self.z.draw(in: context, at: CGPoint(x: x, y: point.y - age * 34), pixel: age < 0.4 ? 1 : 2, opacity: fade)
        }
    }

    private static let z = PixelGrid("""
        AAAAA
        ...A.
        ..A..
        .A...
        AAAAA
        """)

    /// 0 when a particle is new, 1 when it is gone. The particles start one after the other.
    private func age(of index: Int, count: Int, life: Double) -> Double {
        (time / life + Double(index) / Double(count)).truncatingRemainder(dividingBy: 1)
    }

    /// A fixed number between 0 and 1 for each particle that looks random.
    private func spread(_ index: Int) -> Double {
        abs(sin(Double(index) * 12.9898 + 4) * 43_758.5453).truncatingRemainder(dividingBy: 1)
    }

    private func pixel(x: Double, y: Double, width: CGFloat, height: CGFloat, opacity: Double) {
        let area = CGRect(x: x.rounded(), y: y.rounded(), width: width, height: height)
        context.fill(Path(area), with: .color(.white.opacity(opacity)))
    }
}
