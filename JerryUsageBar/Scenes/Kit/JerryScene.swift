import SwiftUI

/// One small animated world for the strip at the top of the popover.
///
/// How to add a scene, for example for `busy`. It takes one new file, and no other file changes:
///
///     struct BusyScene: JerryScene {
///         func draw(on stage: SceneStage) {
///             stage.landscape(distance: stage.time * 90)
///             stage.jerry(stage.frame(of: JerryFrames.run, every: 0.12), x: 150)
///         }
///     }
///
///     extension Scenes {
///         static var busy: any JerryScene { BusyScene() }
///     }
///
/// Everything a scene draws follows from `stage.time`. It keeps no state and uses no timers
/// or random numbers, so it can stop and go on at any moment. Only Jerry has colors.
/// On holidays the kit adds his Santa hat, and snow to every `landscape`.
protocol JerryScene {
    /// Draws one moment, back to front.
    func draw(on stage: SceneStage)

    /// The moment to show as a still picture with Reduce Motion.
    var stillTime: Double { get }
}

extension JerryScene {
    var stillTime: Double { 0 }
}

/// The scene for each mood.
enum Scenes: SceneChoices {
    static func scene(for mood: Mood) -> any JerryScene {
        switch mood {
        case .calm: calm
        case .busy: busy
        case .empty: empty
        case .refueled: refueled
        case .asleep: asleep
        }
    }
}

protocol SceneChoices {
    static var calm: any JerryScene { get }
    static var busy: any JerryScene { get }
    static var empty: any JerryScene { get }
    static var refueled: any JerryScene { get }
    static var asleep: any JerryScene { get }
}

/// A mood without its own scene shows the calm one. An `extension Scenes` in a scene's
/// file wins over these.
extension SceneChoices {
    static var busy: any JerryScene { calm }
    static var empty: any JerryScene { calm }
    static var refueled: any JerryScene { calm }
    static var asleep: any JerryScene { calm }
}
