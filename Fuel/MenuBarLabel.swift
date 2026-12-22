import SwiftUI

/// What sits in the menu bar: the session percentage, or a winking Jerry
/// when the percentage is turned off in the settings.
struct MenuBarLabel: View {
    let session: UsageWindow?
    let showsPercentage: Bool

    var body: some View {
        Group {
            if showsPercentage {
                // No color is set, so macOS uses the standard menu bar color.
                Text(session.map { "\($0.percent)%" } ?? "–")
            } else {
                Image(nsImage: Self.winkingJerry)
            }
        }
        // All in the label: the menu bar does not pass on a separate value.
        .accessibilityLabel(session.map { "Fuel, session \($0.percent)% used" } ?? "Fuel, no session data")
    }

    /// The menu bar only accepts text and images, so Jerry is turned into a picture once.
    private static let winkingJerry: NSImage = {
        let renderer = ImageRenderer(content: MenuBarJerry())
        renderer.scale = 3
        return renderer.nsImage ?? NSImage()
    }()
}

private struct MenuBarJerry: View {
    var body: some View {
        Mascot(size: 18, wink: 1)
            .rotationEffect(.degrees(Mascot.winkTilt))
            .frame(width: 22, height: 21)
    }
}
