import SwiftUI

/// Plenty of fuel left: Jerry skates through the night. Every few seconds he pushes off,
/// then he rolls and slowly gets slower. Now and then he blinks.
struct CalmScene: JerryScene {
    /// From one push to the next, in seconds.
    private let cycle = 6.0
    private let rollingSpeed = 34.0, pushSpeed = 40.0
    /// How quickly the extra speed of a push is gone, in seconds.
    private let fade = 1.6

    let stillTime = 2.0

    func draw(on stage: SceneStage) {
        let sincePush = stage.time.truncatingRemainder(dividingBy: cycle)
        stage.landscape(distance: distance(at: stage.time))
        // The push also carries him forward a little, and he drifts back.
        let ahead = 14 * min(1, sincePush / 0.5) * exp(-max(0, sincePush - 0.5) / fade)
        stage.jerry(frame(on: stage, sincePush: sincePush), x: 150 + ahead)
    }

    private func frame(on stage: SceneStage, sincePush: Double) -> PixelGrid {
        switch sincePush {
        case ..<0.17: return JerryFrames.push[0]
        case ..<0.5: return JerryFrames.push[1]
        case ..<0.67: return JerryFrames.push[0]
        default:
            // Not a multiple of the push, so he does not look like a machine.
            let isBlinking = (stage.time + 1.5).truncatingRemainder(dividingBy: 4.25) < 0.17
            return isBlinking ? JerryFrames.skateBlink : stage.frame(of: JerryFrames.skate, every: 0.75)
        }
    }

    /// The way traveled so far: steady rolling plus the extra part of every push.
    private func distance(at time: Double) -> Double {
        func extra(_ seconds: Double) -> Double { pushSpeed * fade * (1 - exp(-seconds / fade)) }
        let pushes = (time / cycle).rounded(.down)
        return rollingSpeed * time + pushes * extra(cycle) + extra(time - pushes * cycle)
    }
}

extension Scenes {
    static var calm: any JerryScene { CalmScene() }
}
