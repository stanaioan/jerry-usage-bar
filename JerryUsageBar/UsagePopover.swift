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
            let race = SnailRace.both(usage, now: now)
            if let session = usage.session {
                UsageSection(title: "Current session", window: session, race: race.session, now: now)
            }
            if let week = usage.week {
                UsageSection(title: "Current week", window: week, race: race.week, now: now)
            }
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

/// One limit: a line of text with a full-width bar under it, and sometimes a warning.
private struct UsageSection: View {
    let title: String
    let window: UsageWindow
    let race: SnailRace?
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
                UsageBar(title: title, window: window, race: race)
                    .padding(.top, race == nil ? 0 : 9) // room for the snail
                if let emptyIn = race?.emptyIn {
                    Text(UsageText.outrunning(emptyIn: emptyIn))
                        .clearOfStars()
                        .font(.system(size: 12))
                        .lineLimit(1)
                        .allowsTightening(true) // "20h 40m" is a little too long
                }
            }
        }
    }
}

private struct UsageBar: View {
    let title: String
    let window: UsageWindow
    let race: SnailRace?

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
            if let race {
                // Its middle marks the time, but it never hangs over the ends.
                let left = race.position * area.size.width - BarSnail.size.width / 2
                BarSnail()
                    .offset(x: min(max(left, 0), area.size.width - BarSnail.size.width).rounded(), y: -BarSnail.size.height)
            }
        }
        .frame(height: height)
        // VoiceOver sees a standard progress bar with a name and a value.
        .accessibilityRepresentation {
            ProgressView(value: Double(window.percent), total: 100)
                .accessibilityLabel("\(title) usage")
                .accessibilityValue(spokenValue)
        }
    }

    /// The warning is a text of its own. Without one, the time stands in for the snail.
    private var spokenValue: String {
        var value = "\(window.percent)% used"
        if window.isAlmostOut { value += ", almost out" }
        if let race, race.emptyIn == nil { value += ", \(Int(race.position * 100))% of the time has passed" }
        return value
    }
}

/// The snail on the edge of a bar. It crawls on the spot while the popover is on screen.
private struct BarSnail: View {
    private static let pixel: CGFloat = 2
    static let size = CGSize(width: 13 * pixel, height: 7 * pixel)

    @State private var picture = 0
    @State private var isOnScreen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isMoving: Bool { isOnScreen && !reduceMotion }

    var body: some View {
        Canvas { context, _ in
            SnailFrames.crawl[picture % 2].draw(in: context, at: .zero, pixel: Self.pixel)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(WindowWatcher { isOnScreen = $0 })
        .task(id: isMoving) {
            guard isMoving else { return }
            while (try? await Task.sleep(for: .seconds(0.5))) != nil { picture += 1 }
        }
    }
}
