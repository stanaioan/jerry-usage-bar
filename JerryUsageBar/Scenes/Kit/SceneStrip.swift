import SwiftUI

/// The strip at the top of the popover. It draws 12 pictures a second while the popover
/// is on screen, and does nothing at all while it is closed.
struct SceneStrip: View {
    let mood: Mood

    static let picturesPerSecond = 12.0

    @State private var picture = 0
    @State private var isOnScreen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isMoving: Bool { isOnScreen && !reduceMotion }

    var body: some View {
        SceneView(
            scene: Scenes.scene(for: mood),
            time: reduceMotion ? nil : Double(picture) / Self.picturesPerSecond)
        .background(WindowWatcher { isOnScreen = $0 })
        // The task ends as soon as `isMoving` changes, and only starts again when it is true.
        .task(id: isMoving) {
            guard isMoving else { return }
            while (try? await Task.sleep(for: .seconds(1 / Self.picturesPerSecond))) != nil { picture += 1 }
        }
        .onChange(of: mood) { picture = 0 }
    }
}

/// One picture of a scene.
struct SceneView: View {
    let scene: any JerryScene
    /// Nil shows the scene's still picture.
    let time: Double?

    var body: some View {
        Canvas { context, size in
            scene.draw(on: SceneStage(context: context, size: size, time: time ?? scene.stillTime))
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
