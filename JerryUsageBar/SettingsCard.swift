import SwiftUI

/// The mini settings menu that opens above Jerry.
struct SettingsCard: View {
    /// Nil when there is nothing of JerryUsageBar's to uninstall.
    var uninstall: (() -> Void)?

    // Saved by macOS, so the choice is still there after a restart.
    @AppStorage(MenuBarSetting.key) private var menuBar = MenuBarSetting.initial()

    var body: some View {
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
        .font(.system(size: 12))
        .fixedSize()
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.18)))
        .shadow(color: .black.opacity(0.6), radius: 8, y: 3)
    }
}
