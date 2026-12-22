import SwiftUI

/// Jerry in the popover. Every press makes him wink, tilt and hop a little.
struct JerryButton: View {
    let action: () -> Void

    @State private var presses = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            presses += 1
            action()
        } label: {
            Color.clear
                .frame(width: 25, height: 25) // as tall as the Quit button
                .keyframeAnimator(initialValue: Pose(), trigger: presses) { [reduceMotion] space, pose in
                    space.overlay {
                        Mascot(size: 25, wink: pose.wink)
                            .rotationEffect(.degrees(reduceMotion ? 0 : pose.tilt))
                            .scaleEffect(reduceMotion ? 1 : pose.scale)
                    }
                } keyframes: { _ in
                    KeyframeTrack(\.wink) {
                        CubicKeyframe(1, duration: 0.12)
                        LinearKeyframe(1, duration: 0.38)
                        CubicKeyframe(0, duration: 0.15)
                    }
                    KeyframeTrack(\.tilt) {
                        SpringKeyframe(Mascot.winkTilt, duration: 0.5, spring: .bouncy)
                        SpringKeyframe(0, duration: 0.35, spring: .bouncy)
                    }
                    KeyframeTrack(\.scale) {
                        CubicKeyframe(0.86, duration: 0.08)
                        SpringKeyframe(1.15, duration: 0.42, spring: .bouncy)
                        SpringKeyframe(1, duration: 0.35, spring: .bouncy)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Settings")
        .accessibilityLabel("Settings")
    }

    /// One moment of the animation.
    private nonisolated struct Pose {
        var wink = 0.0
        var tilt = 0.0
        var scale = 1.0
    }
}
