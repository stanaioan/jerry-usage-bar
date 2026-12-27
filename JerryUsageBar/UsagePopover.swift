import SwiftUI

/// The panel that opens from the menu bar.
struct UsagePopover: View {
    let usage: UsageSnapshot
    let now: Date
    /// Nil for fake data, where there is nothing to set up.
    var setup: SetupModel?
    /// Nil lets the usage decide. Debug builds can choose one.
    var mood: Mood?
    /// Nil lets the date decide.
    var isHoliday: Bool?
    /// Nil lets the settings decide.
    var fakeHooksAreOff: Bool?
    @State var showsSettings = false

    var body: some View {
        VStack(spacing: 0) {
            SceneStrip(mood: mood ?? Mood(usage: usage, now: now), isHoliday: isHoliday ?? Holiday.isOn(at: now)) {
                showSettings(false)
            }
            content
        }
        .frame(width: 400)
        .contentShape(Rectangle())
        .onTapGesture { showSettings(false) } // a click next to the card closes it
        .overlay(alignment: .bottomTrailing) {
            if showsSettings {
                SettingsCard(loginItem: setup?.loginItem, uninstall: setup?.canUninstall == true ? { askToUninstall() } : nil)
                    .padding(.trailing, 16)
                    .padding(.bottom, 45) // just above Jerry
                    .transition(.scale(scale: 0.6, anchor: .bottomTrailing).combined(with: .opacity))
            }
        }
        // The popover is only hidden when it closes, so put the card away for next time.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            guard NSApp.keyWindow == nil else { return } // only a menu in the popover has closed
            showsSettings = false
            if setup?.isWorking == false { setup?.cancel() }
        }
        .background(StarrySky())
        .foregroundStyle(Theme.text)
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
    }

    private var hooksAreOff: Bool { fakeHooksAreOff ?? setup?.hooksAreOff ?? false }

    private func showSettings(_ show: Bool) {
        if show { setup?.loginItem?.refresh() } // it can change in System Settings at any time
        withAnimation(.snappy(duration: 0.25)) { showsSettings = show }
    }

    private func askToUninstall() {
        showSettings(false)
        setup?.ask(.uninstall)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let setup, let action = setup.question {
                SetupConfirmation(setup: setup, action: action)
            } else {
                limits
                if let setup, setup.status == .updateAvailable { UpdatePrompt(setup: setup) }
                if let problem = setup?.problem ?? setup?.blocker { ProblemText(problem: problem) }
                if hooksAreOff { ProblemText(problem: .hooksAreOff) }
            }

            Rectangle()
                .fill(Theme.track)
                .frame(height: 1)

            footer
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    @ViewBuilder private var limits: some View {
        if let setup, setup.needsInstall {
            InstallPrompt(setup: setup)
        } else if usage.hasNoData, setup?.blocker != nil || hooksAreOff {
            EmptyView() // the explanation below says it all
        } else if usage.hasNoData {
            Text("Send a message in Claude Code to get started")
                .clearOfStars()
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
            Link("No numbers?", destination: URL(string: "https://github.com/stanaioan/jerry-usage-bar#no-numbers")!)
                .buttonStyle(PanelButtonStyle())
        } else {
            // Not every account has both limits.
            if let session = usage.session { UsageSection(title: "Current session", window: session, now: now) }
            if let week = usage.week { UsageSection(title: "Current week", window: week, now: now) }
        }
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
                .buttonStyle(PanelButtonStyle())
                .keyboardShortcut("q")
            JerryButton { showSettings(!showsSettings) }
        }
    }
}

/// One limit: a single line of text with a full-width bar under it.
private struct UsageSection: View {
    let title: String
    let window: UsageWindow
    let now: Date

    /// False after the reset time, until new data arrives.
    private var isKnown: Bool { !window.hasReset(at: now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .clearOfStars()
                    .font(.system(size: 13, weight: .semibold))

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
            }
            .font(.system(size: 12))
            .monospacedDigit()

            // No bar without a known number: an empty one would look like 0%.
            if isKnown {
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
