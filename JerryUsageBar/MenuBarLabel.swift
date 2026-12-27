import SwiftUI

/// What sits in the menu bar: one percentage, or a winking Jerry. The setting decides.
struct MenuBarLabel: View {
    let usage: UsageSnapshot
    let now: Date
    let setting: MenuBarSetting

    var body: some View {
        Group {
            if setting == .jerryOnly {
                Image(nsImage: Self.winkingJerry)
            } else {
                // No color is set, so macOS uses the standard menu bar color.
                Text(UsageText.menuBar(usage, setting: setting, now: now))
            }
        }
        // All in the label: the menu bar does not pass on a separate value.
        .accessibilityLabel(UsageText.spokenMenuBar(usage, setting: setting, now: now))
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
