import SwiftUI

/// What sits in the menu bar: the session percentage, or a winking Jerry
/// when the percentage is turned off in the settings.
struct MenuBarLabel: View {
    let session: UsageWindow?
    let now: Date
    let showsPercentage: Bool

    var body: some View {
        Group {
            if showsPercentage {
                // No color is set, so macOS uses the standard menu bar color.
                Text(UsageText.menuBar(session: session, now: now))
            } else {
                Image(nsImage: Self.winkingJerry)
            }
        }
        // All in the label: the menu bar does not pass on a separate value.
        .accessibilityLabel(spokenText)
    }

    private var spokenText: String {
        guard let session else { return "JerryUsageBar, no session data" }
        if session.hasReset(at: now) { return "JerryUsageBar, session reset, waiting for new data" }
        return "JerryUsageBar, session \(session.percent)% used"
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
