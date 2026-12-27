import ServiceManagement
import SwiftUI

/// The mini settings menu that opens above Jerry.
struct SettingsCard: View {
    /// Nil for fake data.
    var loginItem: LoginItem?
    /// Nil when there is nothing of JerryUsageBar's to uninstall.
    var uninstall: (() -> Void)?

    // Saved by macOS, so the choice is still there after a restart.
    @AppStorage(MenuBarSetting.key) private var menuBar = MenuBarSetting.initial()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            menuBarRow
            if let loginItem { loginRow(loginItem) }
        }
        .font(.system(size: 12))
        .fixedSize()
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.18)))
        .shadow(color: .black.opacity(0.6), radius: 8, y: 3)
    }

    private var menuBarRow: some View {
        HStack(spacing: 12) {
            Picker("Menu bar", selection: $menuBar) {
                Text("Closest limit").tag(MenuBarSetting.closest)
                Text("Session").tag(MenuBarSetting.session)
                Text("Week").tag(MenuBarSetting.week)
                Text("Jerry only").tag(MenuBarSetting.jerryOnly)
            }
            .pickerStyle(.menu)
            .controlSize(.small)

            if let uninstall {
                Rectangle()
                    .fill(.white.opacity(0.18))
                    .frame(width: 1, height: 16)
                Button("Uninstall…", action: uninstall)
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.secondaryText)
                    .help("Remove JerryUsageBar's status line from Claude Code")
            }
        }
    }

    /// The switch, and under it what macOS still needs or what went wrong.
    @ViewBuilder private func loginRow(_ loginItem: LoginItem) -> some View {
        Toggle("Open at login", isOn: Binding { loginItem.isOn } set: { loginItem.turn(on: $0) })
            .toggleStyle(.switch)
            .controlSize(.mini)
        if loginItem.needsApproval {
            HStack(spacing: 8) {
                Text("Needs approval in")
                    .foregroundStyle(Theme.secondaryText)
                Button("System Settings") { SMAppService.openSystemSettingsLoginItems() }
                    .buttonStyle(PanelButtonStyle())
            }
        } else if let problem = loginItem.problem {
            Text(problem).foregroundStyle(Theme.almostOut)
        }
    }
}
