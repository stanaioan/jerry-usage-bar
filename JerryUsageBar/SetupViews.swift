import SwiftUI

/// Shown instead of the limits until JerryUsageBar is connected to Claude Code.
struct InstallPrompt: View {
    let setup: SetupModel

    var body: some View {
        HStack(spacing: 12) {
            Text("Connect JerryUsageBar to Claude Code to see your limits here")
                .clearOfStars()
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Install") { setup.ask(.install) }
                .buttonStyle(PanelButtonStyle(isMain: true))
        }
    }
}

/// Shown under the limits when an install made by hand can get a newer script.
struct UpdatePrompt: View {
    let setup: SetupModel

    var body: some View {
        HStack(spacing: 12) {
            Text("A newer status line script is ready")
                .clearOfStars()
                .font(.system(size: 12))
            Spacer(minLength: 0)
            Button("Update") { setup.ask(.update) }
                .buttonStyle(PanelButtonStyle(isMain: true))
        }
    }
}

struct ProblemText: View {
    let problem: SetupProblem

    var body: some View {
        Text(problem.message)
            .clearOfStars()
            .font(.system(size: 12))
            .foregroundStyle(Theme.almostOut)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Says exactly what will change, before anything does.
struct SetupConfirmation: View {
    let setup: SetupModel
    let action: SetupAction

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .clearOfStars()
                .font(.system(size: 13, weight: .semibold))

            ForEach(changes, id: \.self) { change in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("•").accessibilityHidden(true)
                    Text(change).fixedSize(horizontal: false, vertical: true)
                }
                .clearOfStars()
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondaryText)
            }

            HStack(spacing: 8) {
                Spacer()
                Button("Cancel") { setup.cancel() }
                    .buttonStyle(PanelButtonStyle())
                Button(buttonTitle) { Task { await setup.confirm() } }
                    .buttonStyle(PanelButtonStyle(isMain: true))
            }
            .disabled(setup.isWorking)
            .padding(.top, 2)
        }
    }

    private var title: String {
        switch action {
        case .install: "Install JerryUsageBar's status line?"
        case .update: "Update JerryUsageBar's status line?"
        case .uninstall: "Uninstall JerryUsageBar's status line?"
        }
    }

    private var buttonTitle: String {
        switch action {
        case .install: "Install"
        case .update: "Update"
        case .uninstall: "Uninstall"
        }
    }

    private var changes: [String] {
        let backup = "Saves a private backup of that file in ~/Library/Application Support/JerryUsageBar."
        switch action {
        case .install:
            switch setup.status {
            case .notInstalled(.noFile):
                return ["Creates ~/.claude/settings.json with one entry: statusLine.", script]
            case .notInstalled(.otherStatusLine):
                return [
                    "Changes the statusLine entry in ~/.claude/settings.json. Nothing else in that file changes.",
                    "Your current status line keeps working: JerryUsageBar passes it the same data and shows its output.",
                    script, backup,
                ]
            default:
                return ["Adds a statusLine entry to ~/.claude/settings.json. Nothing else in that file changes.", script, backup]
            }
        case .update:
            return [
                "Replaces JerryUsageBar's script in ~/Library/Application Support/JerryUsageBar with the newer one.",
                "Changes JerryUsageBar's statusLine entry in ~/.claude/settings.json, so that macOS lets the new script run. Nothing else in that file changes.",
                backup,
            ]
        case .uninstall:
            let opensAtLogin = setup.loginItem.map { $0.isOn || $0.needsApproval } ?? false
            return [
                setup.hasEarlierStatusLine
                    ? "Puts your earlier statusLine entry back in ~/.claude/settings.json."
                    : "Removes JerryUsageBar's statusLine entry from ~/.claude/settings.json.",
                "Keeps all other settings as they are now.",
                "JerryUsageBar stops getting new numbers. Its script and the backup stay in ~/Library/Application Support/JerryUsageBar.",
            ] + (opensAtLogin ? ["Removes JerryUsageBar from the apps that open at login."] : [])
        }
    }

    private var script: String { "Puts a small script in ~/Library/Application Support/JerryUsageBar. Claude Code runs it to pass on your limits." }
}

/// A small button that fits the popover's colors: grey, or orange for the main one.
struct PanelButtonStyle: ButtonStyle {
    var isMain = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: isMain ? .semibold : .medium))
            .foregroundStyle(isMain ? Color.black : Theme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(isMain ? Theme.bar : Theme.track, in: RoundedRectangle(cornerRadius: 6))
            .opacity(configuration.isPressed || !isEnabled ? 0.6 : 1)
    }
}
