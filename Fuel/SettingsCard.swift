import SwiftUI

enum SettingsKey {
    static let showsPercentage = "showsPercentageInMenuBar"
}

/// The mini settings menu that opens above Jerry.
struct SettingsCard: View {
    // Saved by macOS, so the choice is still there after a restart.
    @AppStorage(SettingsKey.showsPercentage) private var showsPercentage = true

    var body: some View {
        Toggle("Show percentage in menu bar", isOn: $showsPercentage)
            .toggleStyle(.switch)
            .controlSize(.mini)
            .tint(Theme.bar)
            .font(.system(size: 12))
            .fixedSize()
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.18)))
            .shadow(color: .black.opacity(0.6), radius: 8, y: 3)
    }
}
