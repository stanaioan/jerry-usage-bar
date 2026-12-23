import SwiftUI

/// The strip at the top of the popover. It draws 12 pictures a second while the popover
/// is on screen, and does nothing at all while it is closed.
struct SceneStrip: View {
    let mood: Mood
    var isHoliday = false
    /// Every click in the strip. The view around it does not get them.
    var onClick: () -> Void = {}

    static let picturesPerSecond = 12.0

    @State private var picture = 0
    @State private var isOnScreen = false
    @State private var egg = EasterEgg()
    @State private var spot = JerrySpot()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isMoving: Bool { isOnScreen && !reduceMotion }

    var body: some View {
        SceneView(
            scene: scene,
            time: reduceMotion ? nil : Double(egg.scenePicture ?? picture) / Self.picturesPerSecond,
            isHoliday: isHoliday,
            hop: reduceMotion ? 0 : egg.hop,
            spot: spot)
        .background(WindowWatcher { isOnScreen = $0 })
        .onTapGesture { place in
            onClick()
            if spot.area.contains(place) { egg.click(at: ProcessInfo.processInfo.systemUptime) }
        }
        // The task ends as soon as `isMoving` changes, and only starts again when it is true.
        .task(id: isMoving) {
            guard isMoving else { return }
            while (try? await Task.sleep(for: .seconds(1 / Self.picturesPerSecond))) != nil {
                picture += 1
                egg.nextPicture(of: PumpScene.length)
            }
        }
        // Reduce Motion shows only the still picture of the pump scene, for a moment.
        .task(id: egg.isPlaying && reduceMotion) {
            guard egg.isPlaying, reduceMotion, (try? await Task.sleep(for: .seconds(2))) != nil else { return }
            egg = EasterEgg()
        }
        .onChange(of: isOnScreen) { if !isOnScreen { egg = EasterEgg() } }
        .onChange(of: mood) { picture = 0 }
    }

    private var scene: any JerryScene {
        let usual = Scenes.scene(for: mood)
        return egg.isPlaying ? PumpScene(usual: usual, usualTime: Double(picture) / Self.picturesPerSecond) : usual
    }
}

/// One picture of a scene.
struct SceneView: View {
    let scene: any JerryScene
    /// Nil shows the scene's still picture.
    let time: Double?
    var isHoliday = false
    var hop: CGFloat = 0
    var spot: JerrySpot?

    var body: some View {
        Canvas { context, size in
            scene.draw(on: SceneStage(
                context: context, size: size, time: time ?? scene.stillTime, isHoliday: isHoliday, hop: hop, spot: spot))
        }
        .frame(height: SceneStage.height)
        .clipped()
        .accessibilityHidden(true) // decoration only
    }
}

/// Reports whether the window around it can be seen. Closing the popover only hides its window,
/// so `onAppear` and `onDisappear` do not say enough.
private struct WindowWatcher: NSViewRepresentable {
    let onChange: (Bool) -> Void

    func makeNSView(context: Context) -> WatcherView { WatcherView() }
    func updateNSView(_ view: WatcherView, context: Context) { view.onChange = onChange }

    final class WatcherView: NSView {
        var onChange: (Bool) -> Void = { _ in }
        private var wasVisible = false

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            NotificationCenter.default.removeObserver(self)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                NotificationCenter.default.addObserver(
                    self, selector: #selector(check), name: NSWindow.didChangeOcclusionStateNotification, object: window)
            }
            check()
        }

        @objc private func check() {
            let isVisible = window?.occlusionState.contains(.visible) == true
            guard isVisible != wasVisible else { return }
            wasVisible = isVisible
            // Not in the middle of a view update.
            Task { onChange(isVisible) }
        }
    }
}
