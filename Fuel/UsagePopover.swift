import SwiftUI

/// The panel that opens from the menu bar.
struct UsagePopover: View {
    let usage: UsageSnapshot
    let now: Date
    @State var showsSettings = false

    var body: some View {
        content
        .frame(width: 400)
        .contentShape(Rectangle())
        .onTapGesture { showSettings(false) } // a click next to the card closes it
        .overlay(alignment: .bottomTrailing) {
            if showsSettings {
                SettingsCard()
                    .padding(.trailing, 16)
                    .padding(.bottom, 45) // just above Jerry
                    .transition(.scale(scale: 0.6, anchor: .bottomTrailing).combined(with: .opacity))
            }
        }
        // The popover is only hidden when it closes, so put the card away for next time.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            showsSettings = false
        }
        .background(StarrySky())
        .foregroundStyle(Theme.text)
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
    }

    private func showSettings(_ show: Bool) {
        withAnimation(.snappy(duration: 0.25)) { showsSettings = show }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if usage.hasNoData {
                Text("Send a message in Claude Code to get started")
                    .clearOfStars()
                    .font(.system(size: 12))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                UsageSection(title: "Current session", window: usage.session, now: now)
                UsageSection(title: "Current week", window: usage.week, now: now)
            }

            Rectangle()
                .fill(Theme.track)
                .frame(height: 1)

            footer
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var footer: some View {
        HStack {
            if let updatedAt = usage.updatedAt {
                Text(UsageText.updated(at: updatedAt, now: now))
                    .clearOfStars()
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .buttonStyle(QuietButtonStyle())
                .keyboardShortcut("q")
            JerryButton { showSettings(!showsSettings) }
        }
    }
}

/// A small dark grey button that fits the popover's colors.
private struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Theme.track, in: RoundedRectangle(cornerRadius: 6))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// One limit: a single line of text with a full-width bar under it.
private struct UsageSection: View {
    let title: String
    let window: UsageWindow?
    let now: Date

    /// False after the reset time, until new data arrives.
    private var isKnown: Bool { window?.hasReset(at: now) == false }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .clearOfStars()
                    .font(.system(size: 13, weight: .semibold))

                if let window {
                    Text(UsageText.resets(at: window.resetsAt, now: now))
                        .clearOfStars()
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    if isKnown, window.isAlmostOut {
                        Text("Almost out")
                            .fontWeight(.semibold)
                            .clearOfStars()
                            .foregroundStyle(Theme.almostOut)
                    }
                    Text(isKnown ? "\(window.percent)% used" : "–")
                        .clearOfStars()
                } else {
                    Spacer()
                    Text("No data yet")
                        .clearOfStars()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .font(.system(size: 12))
            .monospacedDigit()

            // No bar without a known number: an empty one would look like 0%.
            if let window, isKnown {
                UsageBar(title: title, window: window)
            }
        }
    }
}

private struct UsageBar: View {
    let title: String
    let window: UsageWindow

    private let height: CGFloat = 14

    var body: some View {
        GeometryReader { area in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                if window.percent > 0 {
                    Capsule()
                        .fill(window.isAlmostOut ? Theme.almostOut : Theme.bar)
                        // Never narrower than a dot, so 1% is still visible.
                        .frame(width: max(height, area.size.width * Double(window.percent) / 100))
                }
            }
        }
        .frame(height: height)
        // VoiceOver sees a standard progress bar with a name and a value.
        .accessibilityRepresentation {
            ProgressView(value: Double(window.percent), total: 100)
                .accessibilityLabel("\(title) usage")
                .accessibilityValue("\(window.percent)% used" + (window.isAlmostOut ? ", almost out" : ""))
        }
    }
}
